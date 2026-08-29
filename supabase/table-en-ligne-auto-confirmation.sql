-- ============================================================
-- Guesto — LA TABLE « EN LIGNE » SE CONFIRME TOUTE SEULE
-- ------------------------------------------------------------
-- La table « En ligne » est la table VIRTUELLE des liens partagés : QR d'une
-- vitrine, lien Instagram, étiquette d'un plat sur un flyer. Le convive qui
-- commande par là n'est attablé nulle part.
--
-- Or l'étape « confirmation du serveur » suppose quelqu'un en salle, devant la
-- table, qui vérifie ce qui vient d'être demandé. Personne n'est assigné à une
-- table qui n'existe pas physiquement : la commande restait donc indéfiniment
-- en `pending_confirmation`, jamais vue, jamais préparée.
--
-- Cette commande passe désormais DIRECTEMENT en `confirmed`, quel que soit le
-- réglage `skip_server_confirmation` du restaurant — qui, lui, continue de
-- gouverner les vraies tables.
--
-- ⚠️ CE FICHIER REDÉFINIT `auto_confirm_if_configured`, posée par
-- supabase/parcours-commande.sql. C'est désormais LA définition qui fait
-- autorité : jouez celui-ci APRÈS parcours-commande.sql, et ne rejouez plus
-- l'ancienne version par-dessus (cf. CLAUDE.md, « dette SQL » — c'est
-- exactement le mécanisme par lequel huit fonctions de ce dossier se sont
-- retrouvées en trois versions).
--
-- Rien d'autre ne change : `pending_confirmation → confirmed` reste une
-- transition légale, `enforce_order_transition` la laisse passer, et
-- `confirmed_at` est horodaté par le trigger habituel. Le cycle en base est
-- intact.
--
-- IDEMPOTENT : relançable sans risque.
-- ============================================================

create or replace function auto_confirm_if_configured(p_order uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_skip     boolean;
  v_label    text;
  v_en_ligne boolean;
begin
  -- Garde n° 1 : l'appelant fait bien partie de cette commande. Sans elle,
  -- n'importe qui pourrait confirmer la commande de n'importe qui.
  if not is_order_member(p_order) then
    return false;
  end if;

  -- Garde n° 2 : la commande est bien en attente de confirmation. Le `where`
  -- porte le statut, donc une commande déjà confirmée ne ramène aucune ligne.
  select r.skip_server_confirmation, coalesce(t.label, '')
    into v_skip, v_label
    from orders o
    join restaurants r on r.id = o.restaurant_id
    left join tables t on t.id = o.table_id
   where o.id = p_order
     and o.status = 'pending_confirmation';

  if not found then
    return false;
  end if;

  -- Comparaison tolérante : le libellé est saisi par l'équipe Guesto depuis le
  -- superadmin, une majuscule ou une espace de trop ne doit pas laisser une
  -- commande en plan.
  v_en_ligne := lower(btrim(v_label)) = 'en ligne';

  -- Garde n° 3 : le restaurant a retiré l'étape, OU la commande vient de la
  -- table « En ligne » — où il n'y a, par construction, personne pour confirmer.
  if coalesce(v_skip, false) is not true and not v_en_ligne then
    return false;
  end if;

  update orders set status = 'confirmed' where id = p_order;
  return true;
end $$;

revoke all on function auto_confirm_if_configured(uuid) from public;
grant execute on function auto_confirm_if_configured(uuid) to anon, authenticated;

-- ============================================================
-- Vérification
-- ============================================================
--   -- 1. La fonction est-elle en place, et en security definer ?
--   select proname, prosecdef
--     from pg_proc where proname = 'auto_confirm_if_configured';
--
--   -- 2. La nouvelle règle est-elle DANS le corps déployé ? (doit renvoyer 1)
--   select count(*) from pg_proc
--    where proname = 'auto_confirm_if_configured'
--      and prosrc like '%en ligne%';
--
--   -- 3. Quels restaurants ont une table « En ligne » ?
--   select r.name, t.label, t.qr_token
--     from tables t join restaurants r on r.id = t.restaurant_id
--    where lower(btrim(t.label)) = 'en ligne'
--    order by r.name;
--
--   -- 4. Reste-t-il des commandes « En ligne » bloquées en attente ?
--   --    (celles passées AVANT ce patch — à débloquer à la main si besoin)
--   select o.id, o.created_at, r.name
--     from orders o
--     join tables t on t.id = o.table_id
--     join restaurants r on r.id = o.restaurant_id
--    where o.status = 'pending_confirmation'
--      and lower(btrim(t.label)) = 'en ligne'
--    order by o.created_at;
--
--   --   update orders set status = 'confirmed'
--   --    where id in ( ... les ids ci-dessus ... );
-- ============================================================
