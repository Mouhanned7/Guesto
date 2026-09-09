-- ===========================================================================
-- Transfert et regroupement de tables
-- ===========================================================================
-- À jouer dans le SQL Editor de Supabase. Idempotent.
--
-- Deux gestes que tout restaurant fait, et qui n'existaient pas :
--   · DÉPLACER une commande de la table 4 vers la 9 (le groupe change de
--     place, la terrasse se libère, une erreur de saisie) ;
--   · RÉUNIR deux tables qui se rejoignent en une seule note.
--
-- ── ⚠️ LE PIÈGE, déjà rencontré sur ce projet ──────────────────────────────
-- Une première version de la fusion avait été écrite puis RETIRÉE, à cause de
-- ceci : la commande vidée était passée en `cancelled`. Or
-- `notify_order_lifecycle` pousse « votre commande a été annulée » à tous les
-- convives de cette commande — et leurs plats étaient en train de cuire, sur
-- la note d'à côté. Des clients recevaient une annulation pour une commande
-- bien vivante.
--
-- La commande source est donc **SUPPRIMÉE**, pas annulée. Aucune notification
-- n'est émise sur un DELETE, et `cascade-deletes.sql` a déjà rendu l'opération
-- sûre (les participants suivent, l'historique se délie).
--
-- ── Ce qu'on refuse de fusionner ───────────────────────────────────────────
-- Une commande qui porte des PAIEMENTS. La supprimer emporterait les
-- règlements en cascade : de l'argent encaissé disparaîtrait du rapport Z
-- sans laisser de trace. Mieux vaut refuser et le dire.
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- 1. DÉPLACER une commande vers une autre table
-- ---------------------------------------------------------------------------
create or replace function transferer_commande(
  p_order  uuid,
  p_table  uuid,
  p_server uuid default null,
  p_nom    text default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto     uuid;
  v_statut    text;
  v_ancienne  text;
  v_nouvelle  text;
begin
  select o.restaurant_id, o.status::text, t.label
    into v_resto, v_statut, v_ancienne
    from orders o
    left join tables t on t.id = o.table_id
   where o.id = p_order;

  if v_resto is null then
    raise exception 'Commande introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit de déplacer cette commande.';
  end if;
  if v_statut in ('paid', 'cancelled') then
    raise exception 'Cette commande est close : elle ne se déplace plus.';
  end if;

  -- La table de destination doit appartenir AU MÊME restaurant. Sans ce
  -- contrôle, un identifiant copié d'un autre établissement enverrait la
  -- commande chez le voisin — et elle y serait visible.
  select label into v_nouvelle
    from tables
   where id = p_table and restaurant_id = v_resto;

  if v_nouvelle is null then
    raise exception 'Table de destination introuvable dans cet établissement.';
  end if;

  update orders set table_id = p_table where id = p_order;

  perform _journaliser(
    v_resto, 'transfert', p_order, null,
    format('déplacée de %s vers %s', coalesce(v_ancienne, '?'), v_nouvelle),
    p_server, p_nom);
  return true;
end $$;

-- ---------------------------------------------------------------------------
-- 2. RÉUNIR plusieurs commandes en une seule
-- ---------------------------------------------------------------------------
-- Les articles ET les convives passent sur la commande cible, puis les sources
-- disparaissent. Les convives suivent volontairement : `order_items` pointe sur
-- `order_participants`, et laisser les participants derrière eux transformerait
-- « Sonia » en `client_anonyme` sur la note finale (`on delete set null`).
create or replace function regrouper_commandes(
  p_cible   uuid,
  p_sources uuid[],
  p_server  uuid default null,
  p_nom     text default null
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto    uuid;
  v_statut   text;
  v_src      uuid;
  v_deplaces integer := 0;
  v_n        integer;
  v_labels   text := '';
begin
  select restaurant_id, status::text into v_resto, v_statut
    from orders where id = p_cible;

  if v_resto is null then
    raise exception 'Commande de destination introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit de regrouper ces commandes.';
  end if;
  if v_statut in ('paid', 'cancelled') then
    raise exception 'La commande de destination est close.';
  end if;

  foreach v_src in array coalesce(p_sources, '{}'::uuid[]) loop
    if v_src = p_cible then
      continue; -- fusionner une commande avec elle-même : sans effet, sans erreur
    end if;

    -- Même établissement, et vivante.
    if not exists (
      select 1 from orders
       where id = v_src
         and restaurant_id = v_resto
         and status::text not in ('paid', 'cancelled')
    ) then
      raise exception 'Une des commandes à regrouper est introuvable ou déjà close.';
    end if;

    -- ⚠️ Des règlements déjà enregistrés. La suppression les emporterait en
    -- cascade : de l'argent encaissé sortirait du rapport Z sans trace.
    if exists (select 1 from payments where order_id = v_src) then
      raise exception
        'Une des commandes porte déjà un règlement : encaissez-la séparément plutôt que de la regrouper.';
    end if;

    select coalesce(t.label, '?') into v_n from orders o
      left join tables t on t.id = o.table_id where o.id = v_src;
    v_labels := v_labels || case when v_labels = '' then '' else ', ' end || v_n;

    -- Les convives d'abord : les articles doivent continuer de pointer sur
    -- une ligne vivante quand la source disparaîtra.
    update order_participants set order_id = p_cible where order_id = v_src;

    update order_items set order_id = p_cible where order_id = v_src;
    get diagnostics v_n = row_count;
    v_deplaces := v_deplaces + v_n;

    -- SUPPRESSION, jamais `cancelled` : voir l'en-tête de ce fichier.
    delete from orders where id = v_src;
  end loop;

  perform recalculer_total_commande(p_cible);
  perform _journaliser(
    v_resto, 'regroupement', p_cible, null,
    format('%s article(s) repris de : %s', v_deplaces, coalesce(nullif(v_labels, ''), '—')),
    p_server, p_nom);
  return v_deplaces;
end $$;

revoke all on function transferer_commande(uuid, uuid, uuid, text) from public;
grant execute on function transferer_commande(uuid, uuid, uuid, text) to authenticated;

revoke all on function regrouper_commandes(uuid, uuid[], uuid, text) from public;
grant execute on function regrouper_commandes(uuid, uuid[], uuid, text) to authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'transferer_commande' as objet,
       case when exists (select 1 from pg_proc where proname='transferer_commande')
            then 'présente' else 'ABSENTE' end as etat
union all
select 'regrouper_commandes',
       case when exists (select 1 from pg_proc where proname='regrouper_commandes')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE, en conditions réelles :
--   1. deux tables avec des commandes en cours, chacune avec un convive nommé ;
--   2. regrouper la seconde dans la première ;
--   3. vérifier que les NOMS des convives sont toujours là — c'est ce que la
--      reprise des participants protège :
--      select i.product_name, p.display_name
--        from order_items i
--        left join order_participants p on p.id = i.participant_id
--       where i.order_id = '<cible>';
--   4. vérifier qu'AUCUNE notification « commande annulée » n'est partie :
--      select created_at, title from notifications order by created_at desc limit 5;
