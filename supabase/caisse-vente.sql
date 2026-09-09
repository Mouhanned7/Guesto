-- ===========================================================================
-- OUVRIR UNE VENTE DEPUIS LA CAISSE
-- ===========================================================================
-- À jouer APRÈS remises-et-annulations.sql (`_peut_geste_caisse`,
-- `_journaliser`). Idempotent.
--
-- ── Le trou central de la caisse ──────────────────────────────────────────
-- Guesto sait tout faire SUR une commande existante : ajouter, remiser,
-- encaisser, imprimer. Mais il ne sait pas en OUVRIR une depuis la caisse.
-- Un client qui prend un café au comptoir n'a pas scanné de QR et n'a pas de
-- serveur en salle : personne ne peut créer sa vente.
--
-- C'est ce qui distingue un système de prise de commande d'une caisse.
--
-- ── Pourquoi la vente naît directement « confirmée » ──────────────────────
-- Le cycle impose `selection → pending_confirmation → confirmed`, et rien
-- n'atteint la cuisine sans la validation d'un membre du personnel. Ici, le
-- caissier EST ce membre : il a le client devant lui, il tape la commande, il
-- la valide par le fait même de la saisir. Lui demander de confirmer ensuite
-- serait un clic de cérémonie.
--
-- C'est légal en base : `enforce_order_transition` ne se déclenche qu'à
-- l'UPDATE (il compare `old` et `new`), et `assign_order_number` attribue bien
-- un numéro dès l'INSERT dès lors que le statut n'est pas `selection`. Une
-- vente de comptoir est donc numérotée comme les autres, et part en cuisine
-- immédiatement.
-- ===========================================================================

create or replace function caisse_ouvrir_vente(
  p_table    uuid,
  p_couverts int  default 1,
  p_canal    text default 'sur_place',
  p_server   uuid default null,
  p_nom      text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto uuid;
  v_id    uuid;
begin
  select restaurant_id into v_resto from tables where id = p_table;

  if v_resto is null then
    raise exception 'Table introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''ouvrir une vente ici.';
  end if;

  insert into orders (
    restaurant_id, table_id, server_id, created_by,
    status, guest_count, submitted_at, confirmed_at
  )
  values (
    v_resto, p_table, p_server, auth.uid(),
    'confirmed', greatest(coalesce(p_couverts, 1), 1), now(), now()
  )
  returning id into v_id;

  -- Le canal ne se pose que s'il sort de l'ordinaire, et seulement si
  -- canaux-de-vente.sql est joué. Un `update` sur une colonne absente ferait
  -- échouer l'ouverture de vente pour un réglage facultatif.
  if p_canal is not null and p_canal <> 'sur_place' then
    begin
      update orders set canal = p_canal where id = v_id;
    exception when others then
      null;
    end;
  end if;

  perform _journaliser(
    v_resto, 'vente', v_id, null,
    'vente ouverte depuis la caisse', p_server, p_nom);

  return v_id;
end $$;

revoke all on function caisse_ouvrir_vente(uuid, int, text, uuid, text) from public;
grant execute on function caisse_ouvrir_vente(uuid, int, text, uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- La dernière vente — pour le duplicata
-- ---------------------------------------------------------------------------
-- « Réimprimer le dernier ticket » est le bouton le plus utilisé d'une caisse :
-- le client revient trois minutes plus tard parce qu'il lui faut la facture.
-- Sans lui, il faut retrouver la commande dans une liste.
create or replace function caisse_derniere_vente(p_restaurant uuid)
returns table (
  order_id     uuid,
  order_number int,
  total        numeric(12,3),
  paid_at      timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select o.id, o.order_number, o.total_amount, o.paid_at
    from orders o
   where o.restaurant_id = p_restaurant
     and o.status = 'paid'
     and (is_owner_of(p_restaurant) or is_active_server_of(p_restaurant) or is_admin())
   order by o.paid_at desc nulls last
   limit 1;
$$;

revoke all on function caisse_derniere_vente(uuid) from public;
grant execute on function caisse_derniere_vente(uuid) to authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'caisse_ouvrir_vente' as objet,
       case when exists (select 1 from pg_proc where proname='caisse_ouvrir_vente')
            then 'présente' else 'ABSENTE' end as etat
union all
select 'caisse_derniere_vente',
       case when exists (select 1 from pg_proc where proname='caisse_derniere_vente')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE — la vente doit être NUMÉROTÉE et partir en cuisine.
--   select caisse_ouvrir_vente('<table>', 1);
--   select order_number, status, confirmed_at from orders
--    order by created_at desc limit 1;
--   `order_number` ne doit PAS être null, et `status` doit valoir 'confirmed'.
--   Ajoutez-y un plat : il doit apparaître sur l'écran de cuisine du poste
--   qui couvre sa catégorie.
