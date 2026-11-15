-- ===========================================================================
-- CAISSE HORS LIGNE — synchronisation avec le cloud
-- ===========================================================================
-- À jouer dans le SQL Editor de Supabase. IDEMPOTENT : relançable sans risque.
--
-- ⚠️ ÉCRIT SANS ÊTRE EXÉCUTÉ. Aucun Postgres n'était disponible lors de la
-- rédaction : ce fichier n'a été ni parsé ni joué. Jouez-le d'abord sur un
-- projet Supabase de TEST, lancez la section « Vérification » en bas, puis
-- seulement ensuite en production.
--
-- ── Ce que ce patch apporte ────────────────────────────────────────────────
--   1. caisse_push()           — la caisse envoie ses ventes, règlements,
--                                sessions, mouvements et journal.
--   2. caisse_pull_config()    — la caisse reçoit la carte, les tables, le
--                                personnel, les happy hours, les postes.
--   3. caisse_pull_commandes() — la caisse reçoit les commandes des convives
--                                (QR, 4G), nées dans le cloud.
--   4. de quoi les rendre sûrs : suivi d'appareil, horodatage `updated_at`,
--      suppression des notifications pendant un rejeu.
--
-- ── Principes ──────────────────────────────────────────────────────────────
--   · La caisse fait autorité pour ce qui se passe en salle (commandes qu'elle
--     a créées, règlements, sessions, journal). Le cloud fait autorité pour la
--     configuration (carte, tables, personnel).
--   · Tout est IDEMPOTENT par identifiant : rejouer un lot ne duplique rien
--     (identifiants UUID générés sur place).
--   · Le statut d'une commande n'AVANCE que (jamais de retour en arrière) et
--     seulement par transitions légales : le trigger `enforce_order_transition`
--     est laissé INTACT (il existe en plusieurs versions, voir l'inventaire).
--   · Un lot ne s'arrête pas sur une erreur : chaque élément réussit ou échoue
--     SEUL, la réponse dit lequel. La caisse réessaie les échecs.
--
-- ── Pourquoi on ne touche pas à enforce_order_transition ───────────────────
-- Ce trigger pose confirmed_at, served_at, paid_at… avec now(). Plutôt que de
-- le redéfinir (et d'écraser sans le savoir une version plus récente), on
-- AVANCE le statut par les transitions légales — ce qui déclenche aussi, comme
-- il se doit, les points de fidélité et la commission — puis on RÉÉCRIT les
-- horodatages réels par un second UPDATE qui ne change pas le statut (le
-- trigger rend alors la main sans rien modifier).
--
-- ── Prérequis (à avoir joués AVANT) ────────────────────────────────────────
--   remises-et-annulations.sql · tva.sql · canaux-de-vente.sql ·
--   paiements-multiples.sql · pourboires.sql · ajouts-a-valider.sql ·
--   caisse-sessions.sql · caisse-pin.sql · stations.sql · happy-hour.sql
-- La section 0 vérifie leur présence et s'arrête avec la liste de ce qui manque.
-- ===========================================================================


-- ---------------------------------------------------------------------------
-- 0. PRÉREQUIS
-- ---------------------------------------------------------------------------
do $$
declare
  v_manque text[] := '{}';
  r record;
begin
  for r in
    select * from (values
      ('order_items', 'remise_montant',  'remises-et-annulations.sql'),
      ('order_items', 'offert',          'remises-et-annulations.sql'),
      ('order_items', 'annule_motif',    'remises-et-annulations.sql'),
      ('order_items', 'tva_taux',        'tva.sql'),
      ('order_items', 'item_status',     'ajouts-a-valider.sql'),
      ('orders',      'remise_montant',  'remises-et-annulations.sql'),
      ('orders',      'remise_motif',    'remises-et-annulations.sql'),
      ('orders',      'canal',           'canaux-de-vente.sql'),
      ('orders',      'frais_livraison', 'canaux-de-vente.sql'),
      ('orders',      'adresse_livraison', 'canaux-de-vente.sql'),
      ('payments',    'pourboire',       'pourboires.sql'),
      ('payments',    'encaisse_par',    'paiements-multiples.sql'),
      ('payments',    'nom_encaisseur',  'paiements-multiples.sql'),
      ('payments',    'note',            'paiements-multiples.sql'),
      ('caisse_sessions', 'numero_z',    'caisse-sessions.sql'),
      ('servers',     'pin_hash',        'caisse-pin.sql'),
      ('stations',    'category_ids',    'stations.sql'),
      ('happy_hours', 'remise_pourcent', 'happy-hour.sql')
    ) as t(tbl, col, patch)
  loop
    if not exists (
      select 1 from information_schema.columns
       where table_schema = 'public' and table_name = r.tbl and column_name = r.col
    ) then
      v_manque := v_manque || format('%s.%s (%s)', r.tbl, r.col, r.patch);
    end if;
  end loop;

  if not exists (select 1 from pg_proc where proname = 'recalculer_total_commande') then
    v_manque := v_manque || 'fonction recalculer_total_commande (remises-et-annulations.sql)';
  end if;
  if not exists (select 1 from pg_proc where proname = 'touch_updated_at') then
    v_manque := v_manque || 'fonction touch_updated_at (schema.sql)';
  end if;

  if cardinality(v_manque) > 0 then
    raise exception 'caisse-hors-ligne.sql : prérequis manquants -> %', array_to_string(v_manque, ' ; ');
  end if;
end $$;


-- ---------------------------------------------------------------------------
-- 1. APPAREILS (les caisses qui synchronisent)
-- ---------------------------------------------------------------------------
create table if not exists caisse_devices (
  id             uuid primary key,                       -- généré sur la caisse
  restaurant_id  uuid not null references restaurants (id) on delete cascade,
  nom            text,
  created_at     timestamptz not null default now(),
  last_seen      timestamptz,
  last_push_ok   timestamptz
);

comment on table caisse_devices is
  'Caisses hors ligne rattachées au restaurant. Sert à savoir qui a créé une commande et quand la caisse a donné signe de vie pour la dernière fois.';

alter table caisse_devices enable row level security;

drop policy if exists "caisse_devices : owner" on caisse_devices;
create policy "caisse_devices : owner" on caisse_devices
  for all using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id));

drop policy if exists "caisse_devices : admin" on caisse_devices;
create policy "caisse_devices : admin" on caisse_devices
  for all using (is_admin()) with check (is_admin());


-- ---------------------------------------------------------------------------
-- 2. COLONNES DE SUIVI
-- ---------------------------------------------------------------------------
-- D'où vient une commande : du cloud (convive sur son téléphone) ou de la caisse.
alter table orders
  add column if not exists origine        text not null default 'cloud',
  add column if not exists device_id      uuid,
  add column if not exists numero_caisse  integer,
  add column if not exists updated_at     timestamptz not null default now();

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'orders_origine_connue') then
    alter table orders
      add constraint orders_origine_connue check (origine in ('cloud', 'caisse'));
  end if;
end $$;

comment on column orders.origine is
  'cloud = passée par le convive depuis son téléphone ; caisse = saisie sur la caisse locale.';
comment on column orders.numero_caisse is
  'Numéro de ticket de la caisse locale (série distincte de order_number, que le cloud attribue).';
comment on column orders.updated_at is
  'Dernier changement de la commande OU de ses lignes / règlements. Curseur de caisse_pull_commandes.';

create index if not exists orders_resto_maj_idx on orders (restaurant_id, updated_at);

-- Le Z figé complet (JSON), en plus des colonnes de totaux existantes.
alter table caisse_sessions
  add column if not exists rapport_fige jsonb;

-- PIN du responsable : `servers.pin_hash` ne couvre que les serveurs, or la
-- clôture Z est réservée au responsable (qui n'a pas de ligne `servers`).
alter table restaurants
  add column if not exists caisse_pin_hash text;

comment on column restaurants.caisse_pin_hash is
  'PIN à 4 chiffres du responsable pour la caisse locale (bcrypt). Attribue les actes, n''ouvre aucun accès.';

-- updated_at de orders : déjà géré par touch_updated_at() pour d'autres tables.
drop trigger if exists orders_touch on orders;
create trigger orders_touch
  before update on orders
  for each row execute function touch_updated_at();

-- Un changement de ligne ou de règlement fait « bouger » la commande, pour que
-- la caisse la retrouve au prochain tirage. On n'écrit PAS la colonne `status` :
-- les triggers « after update of status » (notifications, points) ne se
-- déclenchent donc pas.
create or replace function _toucher_commande()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update orders
     set updated_at = now()
   where id = coalesce(new.order_id, old.order_id);
  return null;
end $$;

drop trigger if exists order_items_touch_commande on order_items;
create trigger order_items_touch_commande
  after insert or update or delete on order_items
  for each row execute function _toucher_commande();

drop trigger if exists payments_touch_commande on payments;
create trigger payments_touch_commande
  after insert or update or delete on payments
  for each row execute function _toucher_commande();


-- ---------------------------------------------------------------------------
-- 3. PAS DE NOTIFICATIONS PENDANT UN REJEU
-- ---------------------------------------------------------------------------
-- Rejouer une vente d'il y a trois heures ne doit réveiller personne. Plutôt
-- que de modifier chaque fonction de notification (il y en a une dizaine, en
-- plusieurs versions), on filtre à la source : tant que `caisse_push` travaille,
-- aucune ligne n'entre dans `notifications` (donc aucun webhook, aucun push).
create or replace function _notifications_pas_pendant_rejeu()
returns trigger
language plpgsql
as $$
begin
  if coalesce(current_setting('guesto.rejeu', true), '') = 'on' then
    return null;  -- la ligne n'est pas insérée
  end if;
  return new;
end $$;

drop trigger if exists notifications_pas_pendant_rejeu on notifications;
create trigger notifications_pas_pendant_rejeu
  before insert on notifications
  for each row execute function _notifications_pas_pendant_rejeu();


-- ---------------------------------------------------------------------------
-- 4. OUTILS INTERNES
-- ---------------------------------------------------------------------------
create or replace function _caisse_rang_statut(p text)
returns integer
language sql
immutable
as $$
  select case p
           when 'selection'            then 0
           when 'pending_confirmation' then 1
           when 'confirmed'            then 2
           when 'preparing'            then 3
           when 'served'               then 4
           when 'paid'                 then 5
           else null                         -- cancelled : hors échelle
         end;
$$;

create or replace function _caisse_ts(j jsonb, k text)
returns timestamptz
language sql
immutable
as $$
  select nullif(j ->> k, '')::timestamptz;
$$;

create or replace function _caisse_num(j jsonb, k text, defaut numeric default 0)
returns numeric
language sql
immutable
as $$
  select coalesce(nullif(j ->> k, '')::numeric, defaut);
$$;


-- ---------------------------------------------------------------------------
-- 5. ENVOI : UNE COMMANDE COMPLÈTE (commande + lignes + règlements)
-- ---------------------------------------------------------------------------
-- Ordre des opérations — il compte :
--   1. la commande est créée au statut `confirmed` (comme caisse_ouvrir_vente) ;
--   2. les lignes, puis les règlements ;
--   3. le total est recalculé AVANT d'avancer le statut, car le passage à `paid`
--      distribue points et commission d'après `total_amount` ;
--   4. le statut avance, étape par étape ;
--   5. les horodatages réels sont réécrits (voir l'en-tête).
create or replace function _caisse_appliquer_commande(
  p_resto  uuid,
  p_device uuid,
  p        jsonb
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  o          jsonb := p -> 'order';
  v_id       uuid  := (o ->> 'id')::uuid;
  v_cur      text;
  v_resto    uuid;
  v_cible    text  := o ->> 'status';
  v_rang_cur integer;
  v_avance   boolean := false;
  v_table    uuid  := (o ->> 'table_id')::uuid;
  it         jsonb;
  pay        jsonb;
  s          text;
  v_chaine   text[] := array['pending_confirmation', 'confirmed', 'preparing', 'served', 'paid'];
begin
  select status::text, restaurant_id into v_cur, v_resto from orders where id = v_id;

  if found and v_resto <> p_resto then
    raise exception 'Commande % : appartient à un autre restaurant.', v_id;
  end if;

  if not found then
    if not exists (select 1 from tables where id = v_table and restaurant_id = p_resto) then
      raise exception 'Table % inconnue de ce restaurant (la carte est-elle synchronisée ?).', v_table;
    end if;

    insert into orders (
      id, restaurant_id, table_id, server_id, status, guest_count,
      canal, remise_montant, remise_motif, frais_livraison, adresse_livraison,
      origine, device_id, numero_caisse, created_at, submitted_at, confirmed_at
    ) values (
      v_id, p_resto, v_table, nullif(o ->> 'server_id', '')::uuid, 'confirmed',
      greatest(coalesce(nullif(o ->> 'guest_count', '')::int, 1), 1),
      coalesce(nullif(o ->> 'canal', ''), 'sur_place'),
      _caisse_num(o, 'remise_montant'),
      nullif(o ->> 'remise_motif', ''),
      _caisse_num(o, 'frais_livraison'),
      nullif(o ->> 'adresse_livraison', ''),
      'caisse', p_device, nullif(o ->> 'numero_caisse', '')::int,
      coalesce(_caisse_ts(o, 'created_at'), now()),
      _caisse_ts(o, 'submitted_at'),
      _caisse_ts(o, 'confirmed_at')
    );
    v_cur := 'confirmed';
  elsif v_cur not in ('paid', 'cancelled') then
    update orders
       set canal             = coalesce(nullif(o ->> 'canal', ''), canal),
           remise_montant    = _caisse_num(o, 'remise_montant', remise_montant),
           remise_motif      = nullif(o ->> 'remise_motif', ''),
           frais_livraison   = _caisse_num(o, 'frais_livraison', frais_livraison),
           adresse_livraison = nullif(o ->> 'adresse_livraison', '')
     where id = v_id;
  end if;

  -- Lignes. Le trigger `flag_late_client_addition` marquerait `pending` toute
  -- ligne insérée par quelqu'un qui n'est pas serveur actif sur une commande
  -- déjà confirmée : on réécrit donc l'état voulu juste après l'insertion.
  for it in select * from jsonb_array_elements(coalesce(p -> 'items', '[]'::jsonb)) loop
    insert into order_items (
      id, order_id, product_id, product_name, unit_price, qty, note,
      remise_montant, offert, item_status, annule_motif, tva_taux, created_at
    ) values (
      (it ->> 'id')::uuid, v_id, nullif(it ->> 'product_id', '')::uuid,
      it ->> 'product_name', _caisse_num(it, 'unit_price'),
      greatest(coalesce(nullif(it ->> 'qty', '')::int, 1), 1),
      nullif(it ->> 'note', ''),
      _caisse_num(it, 'remise_montant'),
      coalesce((it ->> 'offert')::boolean, false),
      coalesce(nullif(it ->> 'item_status', ''), 'accepted'),
      nullif(it ->> 'annule_motif', ''),
      nullif(it ->> 'tva_taux', '')::numeric,
      coalesce(_caisse_ts(it, 'created_at'), now())
    )
    on conflict (id) do update
      set qty            = excluded.qty,
          note           = excluded.note,
          remise_montant = excluded.remise_montant,
          offert         = excluded.offert,
          annule_motif   = excluded.annule_motif;

    update order_items
       set item_status = coalesce(nullif(it ->> 'item_status', ''), 'accepted')
     where id = (it ->> 'id')::uuid;
  end loop;

  -- Règlements : jamais supprimés, seulement passés à `refunded`.
  for pay in select * from jsonb_array_elements(coalesce(p -> 'payments', '[]'::jsonb)) loop
    insert into payments (
      id, order_id, restaurant_id, provider, state, amount, pourboire,
      encaisse_par, nom_encaisseur, note, created_at, settled_at
    ) values (
      (pay ->> 'id')::uuid, v_id, p_resto,
      (pay ->> 'provider')::payment_provider,
      (pay ->> 'state')::payment_state,
      _caisse_num(pay, 'amount'),
      _caisse_num(pay, 'pourboire'),
      nullif(pay ->> 'encaisse_par', '')::uuid,
      nullif(pay ->> 'nom_encaisseur', ''),
      nullif(pay ->> 'note', ''),
      coalesce(_caisse_ts(pay, 'created_at'), now()),
      coalesce(_caisse_ts(pay, 'created_at'), now())
    )
    on conflict (id) do update
      set state = excluded.state,
          note  = excluded.note;
  end loop;

  perform recalculer_total_commande(v_id);

  -- Le statut n'avance que : jamais de retour en arrière, jamais de saut.
  v_rang_cur := _caisse_rang_statut(v_cur);
  if v_cible = 'cancelled' then
    if v_cur not in ('paid', 'cancelled') then
      update orders set status = 'cancelled' where id = v_id;
      v_avance := true;
    end if;
  elsif v_rang_cur is not null and _caisse_rang_statut(v_cible) > v_rang_cur then
    foreach s in array v_chaine loop
      if _caisse_rang_statut(s) > v_rang_cur
         and _caisse_rang_statut(s) <= _caisse_rang_statut(v_cible) then
        update orders set status = s::order_status where id = v_id;
        v_avance := true;
      end if;
    end loop;
  end if;

  -- Heures réelles : même statut, donc le trigger de transition ne fait rien.
  if v_avance then
    update orders
       set submitted_at  = coalesce(_caisse_ts(o, 'submitted_at'),  submitted_at),
           confirmed_at  = coalesce(_caisse_ts(o, 'confirmed_at'),  confirmed_at),
           preparing_at  = coalesce(_caisse_ts(o, 'preparing_at'),  preparing_at),
           served_at     = coalesce(_caisse_ts(o, 'served_at'),     served_at),
           paid_at       = coalesce(_caisse_ts(o, 'paid_at'),       paid_at),
           cancelled_at  = coalesce(_caisse_ts(o, 'cancelled_at'),  cancelled_at)
     where id = v_id;
  end if;

  -- État du paiement : `paid` est posé par le trigger ; sinon on reprend celui
  -- de la caisse (partial / unpaid), sauf si la commande est déjà payée.
  update orders
     set payment_status = case
           when status::text = 'paid' then 'paid'::payment_status
           else coalesce(nullif(o ->> 'payment_status', '')::payment_status, payment_status)
         end
   where id = v_id;
end $$;


-- ---------------------------------------------------------------------------
-- 5 bis. ENVOI : UNE LIGNE DE STOCK
-- ---------------------------------------------------------------------------
-- d = { "table": "ingredients", "row": { ...colonnes locales... }, "supprime"?: true }
-- Liste BLANCHE de tables : rien d'autre n'est écrit par cette porte.
create or replace function _caisse_appliquer_stock(p_resto uuid, d jsonb)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  t   text  := d ->> 'table';
  r   jsonb := d -> 'row';
  v_id uuid := (r ->> 'id')::uuid;
begin
  if coalesce((d ->> 'supprime')::boolean, false) then
    if t = 'recettes' then
      delete from stock_recettes where id = v_id and restaurant_id = p_resto;
      return;
    end if;
    raise exception 'Suppression non permise sur %', t;
  end if;

  if t = 'fournisseurs' then
    insert into stock_fournisseurs (id, restaurant_id, nom, telephone, actif)
    values (v_id, p_resto, r ->> 'nom', nullif(r ->> 'telephone', ''), coalesce((r ->> 'actif')::int, 1) <> 0)
    on conflict (id) do update set nom = excluded.nom, telephone = excluded.telephone, actif = excluded.actif
      where stock_fournisseurs.restaurant_id = p_resto;

  elsif t = 'ingredients' then
    insert into stock_ingredients (id, restaurant_id, nom, unite, stock, seuil, cout_moyen, fournisseur_id, actif)
    values (v_id, p_resto, r ->> 'nom', coalesce(r ->> 'unite', 'pièce'),
            coalesce((r ->> 'stock')::bigint, 0), coalesce((r ->> 'seuil')::bigint, 0),
            coalesce((r ->> 'cout_moyen')::bigint, 0), nullif(r ->> 'fournisseur_id', '')::uuid,
            coalesce((r ->> 'actif')::int, 1) <> 0)
    on conflict (id) do update
      set nom = excluded.nom, unite = excluded.unite, stock = excluded.stock, seuil = excluded.seuil,
          cout_moyen = excluded.cout_moyen, fournisseur_id = excluded.fournisseur_id, actif = excluded.actif
      where stock_ingredients.restaurant_id = p_resto;

  elsif t = 'recettes' then
    insert into stock_recettes (id, restaurant_id, produit_id, ingredient_id, quantite)
    values (v_id, p_resto, (r ->> 'produit_id')::uuid, (r ->> 'ingredient_id')::uuid, (r ->> 'quantite')::bigint)
    on conflict (id) do update set quantite = excluded.quantite
      where stock_recettes.restaurant_id = p_resto;

  elsif t = 'mouvements_stock' then
    insert into stock_mouvements (id, restaurant_id, ingredient_id, type, quantite, cout_unitaire,
                                  reference, note, acteur_nom, created_at)
    values (v_id, p_resto, (r ->> 'ingredient_id')::uuid, r ->> 'type', (r ->> 'quantite')::bigint,
            nullif(r ->> 'cout_unitaire', '')::bigint, nullif(r ->> 'reference', ''),
            nullif(r ->> 'note', ''), nullif(r ->> 'acteur_nom', ''),
            coalesce(nullif(r ->> 'cree_le', '')::timestamptz, now()))
    on conflict (id) do nothing;   -- un mouvement ne se réécrit jamais

  elsif t = 'achats' then
    insert into stock_achats (id, restaurant_id, fournisseur_id, reference, total, acteur_nom, created_at)
    values (v_id, p_resto, nullif(r ->> 'fournisseur_id', '')::uuid, nullif(r ->> 'reference', ''),
            coalesce((r ->> 'total')::bigint, 0), nullif(r ->> 'acteur_nom', ''),
            coalesce(nullif(r ->> 'cree_le', '')::timestamptz, now()))
    on conflict (id) do update set total = excluded.total
      where stock_achats.restaurant_id = p_resto;

  elsif t = 'achat_lignes' then
    insert into stock_achat_lignes (id, restaurant_id, achat_id, ingredient_id, quantite, cout_unitaire)
    values (v_id, p_resto, (r ->> 'achat_id')::uuid, (r ->> 'ingredient_id')::uuid,
            (r ->> 'quantite')::bigint, (r ->> 'cout_unitaire')::bigint)
    on conflict (id) do nothing;

  else
    raise exception 'Table de stock inconnue : %', t;
  end if;
end $$;

revoke all on function _caisse_appliquer_stock(uuid, jsonb) from public;


-- ---------------------------------------------------------------------------
-- 6. ENVOI : LE LOT
-- ---------------------------------------------------------------------------
-- p_items : [{ "type": "session"|"commande"|"mouvement"|"operation",
--              "id": "<uuid>", "data": { ... } }, ...]
-- Renvoie [{ "id", "type", "ok", "message"? }, ...] dans le MÊME ordre.
create or replace function caisse_push(
  p_device     uuid,
  p_restaurant uuid,
  p_items      jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_item   jsonb;
  v_type   text;
  d        jsonb;
  v_res    jsonb := '[]'::jsonb;
  v_ok     boolean;
  v_nom    text;
begin
  if not (is_owner_of(p_restaurant) or is_admin()) then
    raise exception 'Caisse non autorisée pour ce restaurant.';
  end if;

  -- L'appareil appartient à CE restaurant, et à lui seul.
  insert into caisse_devices (id, restaurant_id, last_seen)
  values (p_device, p_restaurant, now())
  on conflict (id) do update set last_seen = now()
    where caisse_devices.restaurant_id = p_restaurant;
  if not exists (select 1 from caisse_devices where id = p_device and restaurant_id = p_restaurant) then
    raise exception 'Cet appareil est rattaché à un autre restaurant.';
  end if;

  -- Rejeu : aucune notification, aucun push (voir section 3). `true` = local à
  -- la transaction.
  perform set_config('guesto.rejeu', 'on', true);

  for v_item in select * from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) loop
    v_type := v_item ->> 'type';
    d      := v_item -> 'data';
    v_ok   := true;
    v_nom  := null;

    begin
      if v_type = 'session' then
        insert into caisse_sessions (
          id, restaurant_id, numero_z, ouverte_le, ouverte_par, fond_initial,
          fermee_le, fermee_par, especes_comptees, total_ventes, total_especes,
          total_autres, nb_commandes, ventilation_tva, note, rapport_fige
        ) values (
          (v_item ->> 'id')::uuid, p_restaurant,
          nullif(d ->> 'numero_z', '')::int,
          _caisse_ts(d, 'ouverte_le'),
          nullif(d ->> 'ouverte_par', '')::uuid,
          _caisse_num(d, 'fond_initial'),
          _caisse_ts(d, 'fermee_le'),
          nullif(d ->> 'fermee_par', '')::uuid,
          nullif(d ->> 'especes_comptees', '')::numeric,
          nullif(d #>> '{rapport,total_ventes}', '')::numeric,
          nullif(d #>> '{rapport,total_especes}', '')::numeric,
          nullif(d #>> '{rapport,total_autres}', '')::numeric,
          nullif(d #>> '{rapport,nb_commandes}', '')::int,
          d #> '{rapport,ventilation_tva}',
          nullif(d ->> 'note', ''),
          d -> 'rapport'
        )
        on conflict (id) do update
          set numero_z         = excluded.numero_z,
              fermee_le        = excluded.fermee_le,
              fermee_par       = excluded.fermee_par,
              especes_comptees = excluded.especes_comptees,
              total_ventes     = excluded.total_ventes,
              total_especes    = excluded.total_especes,
              total_autres     = excluded.total_autres,
              nb_commandes     = excluded.nb_commandes,
              ventilation_tva  = excluded.ventilation_tva,
              note             = excluded.note,
              rapport_fige     = excluded.rapport_fige
          -- Un Z déjà clôturé dans le cloud ne se réécrit jamais.
          where caisse_sessions.fermee_le is null
            and caisse_sessions.restaurant_id = p_restaurant;

      elsif v_type = 'commande' then
        perform _caisse_appliquer_commande(p_restaurant, p_device, d);

      elsif v_type = 'mouvement' then
        insert into caisse_mouvements (id, session_id, sens, montant, motif, created_at)
        values (
          (v_item ->> 'id')::uuid, (d ->> 'session_id')::uuid, d ->> 'sens',
          _caisse_num(d, 'montant'), d ->> 'motif',
          coalesce(_caisse_ts(d, 'created_at'), now())
        )
        on conflict (id) do nothing;

      elsif v_type = 'operation' then
        insert into caisse_operations (
          id, restaurant_id, session_id, type, server_id, nom_affiche,
          order_id, montant, motif, created_at
        ) values (
          (v_item ->> 'id')::uuid, p_restaurant,
          nullif(d ->> 'session_id', '')::uuid, d ->> 'type',
          nullif(d ->> 'server_id', '')::uuid, d ->> 'nom_affiche',
          nullif(d ->> 'order_id', '')::uuid,
          nullif(d ->> 'montant', '')::numeric, nullif(d ->> 'motif', ''),
          coalesce(_caisse_ts(d, 'created_at'), now())
        )
        on conflict (id) do nothing;

      elsif v_type = 'remboursement' then
        insert into caisse_remboursements (
          id, restaurant_id, order_id, montant, moyen, motif,
          acteur_id, nom_acteur, session_id, created_at
        ) values (
          (v_item ->> 'id')::uuid, p_restaurant, (d ->> 'commande_id')::uuid,
          _caisse_num(d, 'montant'), d ->> 'moyen', d ->> 'motif',
          nullif(d ->> 'acteur_id', '')::uuid, nullif(d ->> 'nom_acteur', ''),
          nullif(d ->> 'session_id', '')::uuid,
          coalesce(_caisse_ts(d, 'created_at'), now())
        )
        on conflict (id) do nothing;
        -- Première réception seulement : on ne reprend les points qu'une fois.
        if found then
          perform _caisse_reprendre_points((d ->> 'commande_id')::uuid, _caisse_num(d, 'montant'), (v_item ->> 'id')::uuid);
        end if;

      elsif v_type = 'produit' then
        -- Disponibilité d'un produit (rupture à la main ou par le stock).
        update products
           set is_available = coalesce((d ->> 'disponible')::boolean, is_available)
         where id = (v_item ->> 'id')::uuid
           and restaurant_id = p_restaurant;

      elsif v_type = 'stock' then
        perform _caisse_appliquer_stock(p_restaurant, d);

      else
        raise exception 'Type d''élément inconnu : %', v_type;
      end if;

    exception when others then
      v_ok  := false;
      v_nom := sqlerrm;
    end;

    v_res := v_res || jsonb_build_object(
      'id', v_item ->> 'id',
      'type', v_type,
      'ok', v_ok,
      'message', v_nom
    );
  end loop;

  update caisse_devices set last_push_ok = now() where id = p_device;
  return v_res;
end $$;


-- ---------------------------------------------------------------------------
-- 7. RÉCEPTION : LA CONFIGURATION (instantané complet)
-- ---------------------------------------------------------------------------
-- La carte d'un restaurant tient en quelques centaines de lignes : on envoie un
-- INSTANTANÉ COMPLET plutôt qu'un flux incrémental. Pas de curseur à tenir, pas
-- de suppressions à rattraper (une ligne absente de l'instantané n'existe plus).
-- `version` est une empreinte : la caisse ne réécrit rien si elle n'a pas changé.
--
-- Montants et pourcentages en TEXTE ('12.500') : aucun double en route.
create or replace function caisse_pull_config(p_restaurant uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v jsonb;
begin
  if not (is_owner_of(p_restaurant) or is_admin()) then
    raise exception 'Réservé au responsable du restaurant.';
  end if;

  v := jsonb_build_object(
    'restaurant', (
      select jsonb_build_object(
        'id', r.id,
        'nom', r.name,
        'tva_taux_defaut', coalesce(to_jsonb(r) ->> 'tva_taux_defaut', '19'),
        'frais_livraison_defaut', coalesce(to_jsonb(r) ->> 'frais_livraison_defaut', '0'),
        'fuseau', coalesce(to_jsonb(r) ->> 'fuseau', 'Africa/Tunis'),
        'sans_confirmation_serveur', coalesce((to_jsonb(r) ->> 'skip_server_confirmation')::boolean, false),
        'sans_preparation', coalesce((to_jsonb(r) ->> 'skip_preparing_step')::boolean, false),
        'sans_prete', coalesce((to_jsonb(r) ->> 'skip_ready_step')::boolean, false)
      )
      from restaurants r where r.id = p_restaurant
    ),

    'tables', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', x.id, 'label', x.label, 'places', x.seats,
               'actif', x.is_active, 'ordre', x.n) order by x.n), '[]'::jsonb)
        from (select t.*, row_number() over (order by t.label) as n
                from tables t where t.restaurant_id = p_restaurant) x
    ),

    'categories', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', c.id, 'nom', c.name, 'ordre', c.sort_order, 'actif', c.is_active)
               order by c.sort_order, c.name), '[]'::jsonb)
        from categories c where c.restaurant_id = p_restaurant
    ),

    'products', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', p.id,
               'categorie_id', p.category_id,
               'nom', p.name,
               'prix', p.price::text,
               'prix_promo', to_jsonb(p) ->> 'promo_price',
               'taux_tva', to_jsonb(p) ->> 'tva_taux',
               'disponible', p.is_available,
               'ordre', p.sort_order) order by p.sort_order, p.name), '[]'::jsonb)
        from products p where p.restaurant_id = p_restaurant
    ),

    'happy_hours', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', h.id, 'nom', h.nom,
               'jours', array_to_string(h.jours, ','),
               'debut', h.debut::text, 'fin', h.fin::text,
               'pourcent', h.remise_pourcent::text,
               'categories', array_to_string(h.category_ids, ','),
               'actif', h.actif)), '[]'::jsonb)
        from happy_hours h where h.restaurant_id = p_restaurant
    ),

    'stations', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', s.id, 'nom', s.name, 'genre', s.kind,
               'categories', array_to_string(s.category_ids, ','),
               'actif', s.is_active, 'ordre', s.sort_order) order by s.sort_order), '[]'::jsonb)
        from stations s where s.restaurant_id = p_restaurant
    ),

    -- Le personnel qui se connecte par PIN : le responsable + les serveurs
    -- actifs. Le hash est un bcrypt, comparé SUR la caisse.
    'personnel', (
      select coalesce(jsonb_agg(x.j), '[]'::jsonb)
        from (
          select jsonb_build_object(
                   'id', r.owner_id,
                   'nom', coalesce(pr.full_name, 'Responsable'),
                   'role', 'owner',
                   'pin_hash', r.caisse_pin_hash,
                   'actif', true) as j
            from restaurants r
            left join profiles pr on pr.id = r.owner_id
           where r.id = p_restaurant
          union all
          select jsonb_build_object(
                   'id', sv.id,
                   'nom', coalesce(pr.full_name, 'Serveur'),
                   'role', 'serveur',
                   'pin_hash', sv.pin_hash,
                   'actif', true)
            from servers sv
            join server_restaurant_links l on l.server_id = sv.id and l.status = 'active'
            left join profiles pr on pr.id = sv.id
           where l.restaurant_id = p_restaurant
        ) x
    )
  );

  return v || jsonb_build_object('version', md5(v::text));
end $$;


-- ---------------------------------------------------------------------------
-- 8. RÉCEPTION : LES COMMANDES DES CONVIVES (nées dans le cloud)
-- ---------------------------------------------------------------------------
-- Curseur = `orders.updated_at`, tenu par la caisse. Comparaison INCLUSIVE
-- (>=) : sur une page pleine, des lignes de même horodatage ne sont pas
-- perdues ; la caisse applique chaque commande de façon idempotente.
-- Les commandes encore en `selection` (le convive n'a pas envoyé) ne sortent pas.
create or replace function caisse_pull_commandes(
  p_restaurant uuid,
  p_depuis     timestamptz default null,
  p_limite     integer     default 200
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v jsonb;
begin
  if not (is_owner_of(p_restaurant) or is_admin()) then
    raise exception 'Réservé au responsable du restaurant.';
  end if;

  with sel as (
    select o.*
      from orders o
     where o.restaurant_id = p_restaurant
       and o.origine = 'cloud'
       and o.status::text <> 'selection'
       and (p_depuis is null or o.updated_at >= p_depuis)
     order by o.updated_at, o.id
     limit greatest(least(coalesce(p_limite, 200), 500), 1)
  )
  select jsonb_build_object(
           'commandes', coalesce(jsonb_agg(jsonb_build_object(
             'order', jsonb_build_object(
               'id', sel.id, 'table_id', sel.table_id, 'server_id', sel.server_id,
               'status', sel.status::text, 'payment_status', sel.payment_status::text,
               'guest_count', sel.guest_count, 'canal', sel.canal,
               'remise_montant', sel.remise_montant::text, 'remise_motif', sel.remise_motif,
               'frais_livraison', sel.frais_livraison::text,
               'adresse_livraison', sel.adresse_livraison,
               'order_number', sel.order_number,
               'created_at', sel.created_at, 'submitted_at', sel.submitted_at,
               'confirmed_at', sel.confirmed_at, 'preparing_at', sel.preparing_at,
               'served_at', sel.served_at, 'paid_at', sel.paid_at,
               'cancelled_at', sel.cancelled_at,
               'maj', sel.updated_at),
             'items', (
               select coalesce(jsonb_agg(jsonb_build_object(
                        'id', i.id, 'product_id', i.product_id, 'product_name', i.product_name,
                        'unit_price', i.unit_price::text, 'qty', i.qty, 'note', i.note,
                        'remise_montant', i.remise_montant::text, 'offert', i.offert,
                        'item_status', i.item_status, 'annule_motif', i.annule_motif,
                        'tva_taux', i.tva_taux::text, 'created_at', i.created_at,
                        'convive', op.display_name) order by i.created_at, i.id), '[]'::jsonb)
                 from order_items i
                 left join order_participants op on op.id = i.participant_id
                where i.order_id = sel.id),
             'payments', (
               select coalesce(jsonb_agg(jsonb_build_object(
                        'id', pm.id, 'provider', pm.provider::text, 'state', pm.state::text,
                        'amount', pm.amount::text, 'pourboire', pm.pourboire::text,
                        'encaisse_par', pm.encaisse_par, 'nom_encaisseur', pm.nom_encaisseur,
                        'note', pm.note, 'created_at', pm.created_at) order by pm.created_at, pm.id), '[]'::jsonb)
                 from payments pm where pm.order_id = sel.id)
           ) order by sel.updated_at, sel.id), '[]'::jsonb),
           'curseur', (select max(updated_at) from sel)
         )
    into v
    from sel;

  return v;
end $$;


-- ---------------------------------------------------------------------------
-- 9. PIN DU RESPONSABLE
-- ---------------------------------------------------------------------------
create or replace function definir_pin_proprietaire(p_restaurant uuid, p_pin text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if not is_owner_of(p_restaurant) then
    raise exception 'Réservé au responsable du restaurant.';
  end if;
  if p_pin !~ '^[0-9]{4}$' then
    raise exception 'Le code doit contenir exactement quatre chiffres.';
  end if;
  if exists (
    select 1
      from servers s
      join server_restaurant_links l on l.server_id = s.id and l.status = 'active'
     where l.restaurant_id = p_restaurant
       and s.pin_hash is not null
       and s.pin_hash = crypt(p_pin, s.pin_hash)
  ) then
    raise exception 'Ce code est déjà utilisé par un autre membre de l''équipe.';
  end if;

  update restaurants
     set caisse_pin_hash = crypt(p_pin, gen_salt('bf'))
   where id = p_restaurant;
  return true;
end $$;


-- ---------------------------------------------------------------------------
-- 9 bis. REMBOURSEMENTS ET STOCK (copie de ce que la caisse tient localement)
-- ---------------------------------------------------------------------------
-- Une note PAYÉE ne se modifie jamais : on la rembourse. La caisse envoie le
-- remboursement, le cloud le garde et reprend les points de fidélité au prorata.
create table if not exists caisse_remboursements (
  id             uuid primary key,                      -- généré sur la caisse
  restaurant_id  uuid not null references restaurants (id) on delete cascade,
  order_id       uuid not null references orders (id),
  montant        numeric(10,3) not null check (montant > 0),
  moyen          text not null,
  motif          text not null,
  acteur_id      uuid,
  nom_acteur     text,
  session_id     uuid,
  created_at     timestamptz not null default now()
);

create index if not exists caisse_remboursements_order_idx on caisse_remboursements (order_id);

alter table caisse_remboursements enable row level security;
drop policy if exists "remboursements : owner" on caisse_remboursements;
create policy "remboursements : owner" on caisse_remboursements
  for all using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id));
drop policy if exists "remboursements : admin" on caisse_remboursements;
create policy "remboursements : admin" on caisse_remboursements
  for all using (is_admin()) with check (is_admin());

-- Stock : quantités en MILLIÈMES d'unité (1,250 kg = 1250), coûts en MILLIMES
-- par unité entière. Entiers partout : aucun arrondi entre la caisse et le cloud.
-- Pas de clés étrangères entre ces tables : la caisse les envoie dans un ordre
-- qui respecte les dépendances, mais un rejeu ne doit jamais bloquer.
create table if not exists stock_fournisseurs (
  id uuid primary key, restaurant_id uuid not null references restaurants (id) on delete cascade,
  nom text not null, telephone text, actif boolean not null default true
);
create table if not exists stock_ingredients (
  id uuid primary key, restaurant_id uuid not null references restaurants (id) on delete cascade,
  nom text not null, unite text not null default 'pièce',
  stock bigint not null default 0, seuil bigint not null default 0,
  cout_moyen bigint not null default 0, fournisseur_id uuid, actif boolean not null default true
);
create table if not exists stock_recettes (
  id uuid primary key, restaurant_id uuid not null references restaurants (id) on delete cascade,
  produit_id uuid not null, ingredient_id uuid not null, quantite bigint not null check (quantite > 0)
);
create table if not exists stock_mouvements (
  id uuid primary key, restaurant_id uuid not null references restaurants (id) on delete cascade,
  ingredient_id uuid not null, type text not null, quantite bigint not null,
  cout_unitaire bigint, reference text, note text, acteur_nom text, created_at timestamptz not null default now()
);
create table if not exists stock_achats (
  id uuid primary key, restaurant_id uuid not null references restaurants (id) on delete cascade,
  fournisseur_id uuid, reference text, total bigint not null default 0, acteur_nom text,
  created_at timestamptz not null default now()
);
create table if not exists stock_achat_lignes (
  id uuid primary key, restaurant_id uuid not null references restaurants (id) on delete cascade,
  achat_id uuid not null, ingredient_id uuid not null, quantite bigint not null, cout_unitaire bigint not null
);

do $$
declare t text;
begin
  foreach t in array array['stock_fournisseurs','stock_ingredients','stock_recettes',
                           'stock_mouvements','stock_achats','stock_achat_lignes']
  loop
    execute format('alter table %I enable row level security', t);
    execute format('drop policy if exists "%s : owner" on %I', t, t);
    execute format('create policy "%s : owner" on %I for all using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id))', t, t);
    execute format('drop policy if exists "%s : admin" on %I', t, t);
    execute format('create policy "%s : admin" on %I for all using (is_admin()) with check (is_admin())', t, t);
  end loop;
end $$;

-- Reprise des points de fidélité sur un remboursement : chaque crédit de points
-- de la commande est repris au PRORATA de ce qui est remboursé, et la
-- commission de la plateforme est corrigée de la même façon. Ce sont des lignes
-- NÉGATIVES dans le registre (jamais une suppression) : l'historique reste lisible.
create or replace function _caisse_reprendre_points(p_order uuid, p_montant numeric, p_ref uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_total numeric;
  r record;
begin
  select total_amount into v_total from orders where id = p_order;
  if v_total is null or v_total <= 0 then
    return;
  end if;

  for r in
    select profile_id, restaurant_id, sum(points) as pts
      from points_transactions
     where order_id = p_order and type = 'earned' and label not like 'Reprise%'
     group by profile_id, restaurant_id
  loop
    if round(r.pts * least(p_montant / v_total, 1)) <> 0 then
      insert into points_transactions (profile_id, restaurant_id, order_id, type, points, label)
      values (r.profile_id, r.restaurant_id, p_order, 'earned',
              -round(r.pts * least(p_montant / v_total, 1))::int,
              'Reprise — remboursement ' || left(p_ref::text, 8));
    end if;
  end loop;

  insert into platform_revenues (restaurant_id, order_id, kind, amount)
  select restaurant_id, order_id, 'commission', -round(sum(amount) * least(p_montant / v_total, 1), 3)
    from platform_revenues
   where order_id = p_order and kind = 'commission' and amount > 0
   group by restaurant_id, order_id
  having sum(amount) > 0;
end $$;

revoke all on function _caisse_reprendre_points(uuid, numeric, uuid) from public;


-- ---------------------------------------------------------------------------
-- 10. DROITS
-- ---------------------------------------------------------------------------
revoke all on function caisse_push(uuid, uuid, jsonb)                  from public;
revoke all on function caisse_pull_config(uuid)                        from public;
revoke all on function caisse_pull_commandes(uuid, timestamptz, integer) from public;
revoke all on function definir_pin_proprietaire(uuid, text)            from public;
revoke all on function _caisse_appliquer_commande(uuid, uuid, jsonb)   from public;

grant execute on function caisse_push(uuid, uuid, jsonb)                  to authenticated;
grant execute on function caisse_pull_config(uuid)                        to authenticated;
grant execute on function caisse_pull_commandes(uuid, timestamptz, integer) to authenticated;
grant execute on function definir_pin_proprietaire(uuid, text)            to authenticated;

notify pgrst, 'reload schema';


-- ===========================================================================
-- VÉRIFICATION — à lancer après le patch. Tout doit afficher `true`.
-- ===========================================================================
select 'caisse_push'                  as objet, exists (select 1 from pg_proc where proname = 'caisse_push') as present
union all select 'caisse_pull_config',          exists (select 1 from pg_proc where proname = 'caisse_pull_config')
union all select 'caisse_pull_commandes',       exists (select 1 from pg_proc where proname = 'caisse_pull_commandes')
union all select 'definir_pin_proprietaire',    exists (select 1 from pg_proc where proname = 'definir_pin_proprietaire')
union all select 'table caisse_devices',        to_regclass('public.caisse_devices') is not null
union all select 'orders.origine',              exists (select 1 from information_schema.columns where table_name = 'orders' and column_name = 'origine')
union all select 'orders.updated_at',           exists (select 1 from information_schema.columns where table_name = 'orders' and column_name = 'updated_at')
union all select 'trigger notifications (rejeu)', exists (select 1 from pg_trigger where tgname = 'notifications_pas_pendant_rejeu')
union all select 'trigger orders_touch',        exists (select 1 from pg_trigger where tgname = 'orders_touch')
union all select 'table caisse_remboursements', to_regclass('public.caisse_remboursements') is not null
union all select 'tables de stock (6)', (select count(*) from information_schema.tables where table_schema = 'public' and table_name like 'stock\_%') = 6
union all select 'restaurants.caisse_pin_hash', exists (select 1 from information_schema.columns where table_name = 'restaurants' and column_name = 'caisse_pin_hash');

-- Contrôles de cohérence avec l'état de PRODUCTION (à lire, pas à corriger ici) :
-- 1. La version de enforce_order_transition autorise-t-elle served -> cancelled ?
select 'enforce_order_transition : served -> cancelled autorisé' as controle,
       prosrc ilike '%''served''%then new.status in (''paid'', ''cancelled'')%' as resultat
  from pg_proc where proname = 'enforce_order_transition';

-- 2. refresh_order_total passe-t-il par recalculer_total_commande (remises, frais) ?
select 'refresh_order_total : version avec remises' as controle,
       prosrc ilike '%recalculer_total_commande%' as resultat
  from pg_proc where proname = 'refresh_order_total';
