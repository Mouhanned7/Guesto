-- ============================================================================
-- GUESTO — Schéma Supabase complet (App Client + App Serveur + Back-office)
-- Une seule base partagée par les 3 applications.
--
-- Ordre d'exécution : ce fichier est autonome — collez-le tel quel dans
-- SQL Editor de Supabase (ou `supabase db push` via migration).
--
-- Conventions :
--  * Montants en TND → numeric(10,3) (le dinar tunisien a 3 décimales).
--  * 1 point de fidélité = 0,01 TND.
--  * Enums en anglais (alignés sur les modèles Dart/TS), UI en français.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 0. EXTENSIONS
-- ---------------------------------------------------------------------------
create extension if not exists "pgcrypto"; -- gen_random_uuid()

-- ---------------------------------------------------------------------------
-- 1. ENUMS
-- ---------------------------------------------------------------------------

-- Rôle global d'un utilisateur authentifié.
create type user_role as enum ('client', 'server', 'owner', 'admin');

-- Cycle de vie d'une commande (6 statuts + annulée) — models/order.dart
create type order_status as enum (
  'selection',             -- panier en cours (client)
  'pending_confirmation',  -- envoyée au serveur (Realtime)
  'confirmed',             -- validée en salle par le serveur
  'preparing',             -- visible cuisine / back-office
  'served',                -- livrée à table
  'paid',                  -- encaissée
  'cancelled'
);

create type payment_status as enum ('unpaid', 'partial', 'paid');

create type payment_provider as enum ('flouci', 'konnect', 'click_to_pay', 'cash');
create type payment_state    as enum ('pending', 'succeeded', 'failed', 'refunded');

-- Vérification d'identité du serveur — models/server.dart
create type verification_status as enum ('pending', 'verified', 'rejected');

-- Lien serveur ↔ restaurant (invitation d'équipe) — models/restaurant.dart
create type link_status as enum ('pending', 'active', 'declined', 'removed');

-- Ledger de points — models/engagement.dart (PointsTxType)
create type points_tx_type as enum (
  'earned',      -- crédités après paiement d'une commande
  'tip',         -- pourboire reçu (serveur)
  'transfer',    -- transfert entre comptes
  'conversion',  -- conversion points → TND (commission 10 %)
  'redeem',      -- points dépensés contre une récompense
  'purchase'     -- pack de points acheté
);

create type rating_target as enum ('restaurant', 'server');

create type subscription_plan   as enum ('starter', 'pro', 'premium');
create type subscription_status as enum ('trialing', 'active', 'past_due', 'canceled');

-- Notifications — models/engagement.dart (NotifKind)
create type notif_kind as enum ('order', 'invitation', 'tip', 'rating', 'system');

-- ---------------------------------------------------------------------------
-- 2. PROFILS (tous les utilisateurs auth : clients, serveurs, owners)
-- ---------------------------------------------------------------------------
create table profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  role        user_role   not null default 'client',
  full_name   text,
  avatar_url  text,
  email       text,
  phone       text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- Auto-création du profil à l'inscription (OAuth Google en 1 clic → aucune saisie).
create or replace function handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, role, full_name, avatar_url, email)
  values (
    new.id,
    coalesce((new.raw_user_meta_data ->> 'role')::user_role, 'client'),
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name'),
    new.raw_user_meta_data ->> 'avatar_url',
    new.email
  )
  on conflict (id) do nothing;
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_user();

-- ---------------------------------------------------------------------------
-- 3. RESTAURANTS, TABLES, MENU
-- ---------------------------------------------------------------------------
create table restaurants (
  id            uuid primary key default gen_random_uuid(),
  owner_id      uuid not null references profiles (id),
  slug          text not null unique,
  name          text not null,
  cuisine       text,
  city          text,
  address       text,
  phone         text,
  cover_url     text,
  logo_url      text,
  accent_color  text,                          -- hex, chip de l'app serveur
  theme         jsonb not null default '{}',   -- personnalisation back-office
  order_seq     integer not null default 0,    -- compteur de numéros de commande
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create table tables (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references restaurants (id) on delete cascade,
  label          text not null,                                -- "T4"
  seats          integer not null default 2 check (seats > 0),
  qr_token       uuid not null unique default gen_random_uuid(), -- encodé dans le QR
  is_active      boolean not null default true,
  created_at     timestamptz not null default now(),
  unique (restaurant_id, label)
);

create table categories (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references restaurants (id) on delete cascade,
  slug           text not null,
  name           text not null,
  emoji          text,
  image_url      text,
  sort_order     integer not null default 0,
  is_active      boolean not null default true,
  unique (restaurant_id, slug)
);

create table products (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references restaurants (id) on delete cascade,
  category_id    uuid references categories (id) on delete set null,
  slug           text not null,
  name           text not null,
  tagline        text,
  description    text,
  price          numeric(10,3) not null check (price >= 0),
  image_url      text not null,               -- règle métier : photo de couverture obligatoire
  gallery        text[] not null default '{}', -- photos additionnelles
  video_url      text,                        -- vidéo principale (legacy, = videos[0])
  videos         text[] not null default '{}', -- vidéos additionnelles (multi-vidéos)
  ingredients    text[] not null default '{}',
  allergens      text[] not null default '{}',
  kcal           integer,
  time_min       integer,
  badge          text,
  popular        boolean not null default false,
  is_available   boolean not null default true,
  sort_order     integer not null default 0,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  unique (restaurant_id, slug)
);

-- ---------------------------------------------------------------------------
-- 4. SERVEURS & LIENS D'ÉQUIPE
-- ---------------------------------------------------------------------------
create table servers (
  id                   uuid primary key references profiles (id) on delete cascade,
  unique_server_id     text not null unique,        -- "SRV-4827", communiqué aux owners
  id_number_hash       text not null unique,        -- hash de la carte d'identité (anti-doublon)
  id_card_url          text,                        -- Storage privé (bucket id-cards)
  verification_status  verification_status not null default 'pending',
  bio                  text,
  years_experience     integer not null default 0,
  created_at           timestamptz not null default now()
);

-- Génération de l'ID unique SRV-XXXX à l'insertion.
create or replace function generate_server_code()
returns trigger language plpgsql as $$
begin
  if new.unique_server_id is null or new.unique_server_id = '' then
    loop
      new.unique_server_id := 'SRV-' || lpad((floor(random() * 10000))::int::text, 4, '0');
      exit when not exists (select 1 from servers where unique_server_id = new.unique_server_id);
    end loop;
  end if;
  return new;
end $$;

create trigger servers_generate_code
  before insert on servers
  for each row execute function generate_server_code();

create table server_restaurant_links (
  id               uuid primary key default gen_random_uuid(),
  server_id        uuid not null references servers (id) on delete cascade,
  restaurant_id    uuid not null references restaurants (id) on delete cascade,
  status           link_status not null default 'pending',
  invited_by       uuid references profiles (id),      -- owner
  assigned_tables  uuid[] not null default '{}',       -- ids de `tables`
  created_at       timestamptz not null default now(),
  responded_at     timestamptz,
  started_at       date,                               -- pour le "CV" (période)
  ended_at         date,
  unique (server_id, restaurant_id)
);

-- ---------------------------------------------------------------------------
-- 5. COMMANDES
-- ---------------------------------------------------------------------------
create table orders (
  id              uuid primary key default gen_random_uuid(),
  restaurant_id   uuid not null references restaurants (id),
  table_id        uuid not null references tables (id),
  server_id       uuid references servers (id),          -- assigné à la confirmation
  created_by      uuid references profiles (id),         -- client initiateur (auth anonyme ou Google)
  order_number    integer,                               -- séquentiel par restaurant (trigger)
  status          order_status   not null default 'selection',
  payment_status  payment_status not null default 'unpaid',
  guest_count     integer not null default 1 check (guest_count > 0),
  total_amount    numeric(10,3) not null default 0,      -- maintenu par trigger
  note            text,
  created_at      timestamptz not null default now(),
  submitted_at    timestamptz,   -- → pending_confirmation
  confirmed_at    timestamptz,   -- → confirmed
  preparing_at    timestamptz,   -- → preparing
  served_at       timestamptz,   -- → served
  paid_at         timestamptz,   -- → paid
  cancelled_at    timestamptz
);

-- Convives à la table (un client connecté OU un invité anonyme) — Participant (Dart) / Diner (TS)
create table order_participants (
  id            uuid primary key default gen_random_uuid(),
  order_id      uuid not null references orders (id) on delete cascade,
  client_id     uuid references profiles (id),   -- null = invité sans compte
  display_name  text not null,
  is_guest      boolean not null default false,
  created_at    timestamptz not null default now()
);

create table order_items (
  id              uuid primary key default gen_random_uuid(),
  order_id        uuid not null references orders (id) on delete cascade,
  product_id      uuid references products (id),
  participant_id  uuid references order_participants (id) on delete set null,
  -- Snapshots : le menu peut changer, la commande reste fidèle.
  product_name    text not null,
  unit_price      numeric(10,3) not null check (unit_price >= 0),
  image_url       text,
  qty             integer not null default 1 check (qty > 0),
  note            text,
  created_at      timestamptz not null default now()
);

-- Numéro séquentiel par restaurant, attribué quand la sélection est envoyée.
-- SECURITY DEFINER : le trigger doit incrémenter restaurants.order_seq même
-- quand c'est un client qui envoie sa sélection (RLS restaurants = owner only).
create or replace function assign_order_number()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.order_number is null and new.status <> 'selection' then
    update restaurants set order_seq = order_seq + 1
      where id = new.restaurant_id
      returning order_seq into new.order_number;
  end if;
  return new;
end $$;

create trigger orders_assign_number
  before insert or update of status on orders
  for each row execute function assign_order_number();

-- RÈGLE MÉTIER CENTRALE : aucune commande n'atteint la cuisine sans passer
-- par 'confirmed' (validation manuelle du serveur en salle). Les transitions
-- sont verrouillées au niveau base — impossible de court-circuiter.
create or replace function enforce_order_transition()
returns trigger language plpgsql as $$
declare ok boolean;
begin
  if new.status = old.status then return new; end if;
  ok := case old.status
    when 'selection'            then new.status in ('pending_confirmation', 'cancelled')
    when 'pending_confirmation' then new.status in ('confirmed', 'cancelled')
    when 'confirmed'            then new.status in ('preparing', 'cancelled')
    when 'preparing'            then new.status in ('served', 'cancelled')
    when 'served'               then new.status in ('paid')
    else false -- paid / cancelled sont terminaux
  end;
  if not ok then
    raise exception 'Transition de statut invalide : % -> %', old.status, new.status;
  end if;
  -- Horodatage automatique
  case new.status
    when 'pending_confirmation' then new.submitted_at := now();
    when 'confirmed'            then new.confirmed_at := now();
    when 'preparing'            then new.preparing_at := now();
    when 'served'               then new.served_at    := now();
    when 'paid'                 then new.paid_at      := now();
                                     new.payment_status := 'paid';
    when 'cancelled'            then new.cancelled_at := now();
    else null;
  end case;
  return new;
end $$;

create trigger orders_enforce_transition
  before update of status on orders
  for each row execute function enforce_order_transition();

-- total_amount maintenu automatiquement depuis order_items.
-- SECURITY DEFINER : la mise à jour du total ne doit pas dépendre des droits
-- RLS de celui qui modifie les items (client, serveur ou owner).
create or replace function refresh_order_total()
returns trigger language plpgsql security definer set search_path = public as $$
declare oid uuid := coalesce(new.order_id, old.order_id);
begin
  update orders set total_amount = coalesce(
    (select sum(unit_price * qty) from order_items where order_id = oid), 0)
  where id = oid;
  return null;
end $$;

create trigger order_items_refresh_total
  after insert or update or delete on order_items
  for each row execute function refresh_order_total();

-- ---------------------------------------------------------------------------
-- 6. PAIEMENTS
-- ---------------------------------------------------------------------------
create table payments (
  id             uuid primary key default gen_random_uuid(),
  order_id       uuid not null references orders (id),
  restaurant_id  uuid not null references restaurants (id),
  client_id      uuid references profiles (id),
  provider       payment_provider not null,
  state          payment_state not null default 'pending',
  amount         numeric(10,3) not null check (amount > 0),
  provider_ref   text,               -- id transaction Flouci/Konnect/CTP
  created_at     timestamptz not null default now(),
  settled_at     timestamptz
);

-- ---------------------------------------------------------------------------
-- 7. FIDÉLITÉ (ledger de points) & REVENUS PLATEFORME
--    Commission 8 % : 50 % points client, 25 % serveur, 25 % Guesto.
--    1 point = 0,01 TND → points = montant_TND * 100.
-- ---------------------------------------------------------------------------
create table points_transactions (
  id             uuid primary key default gen_random_uuid(),
  profile_id     uuid not null references profiles (id),
  restaurant_id  uuid references restaurants (id),
  order_id       uuid references orders (id),
  type           points_tx_type not null,
  points         integer not null,            -- signé : + crédit / - débit
  label          text,
  created_at     timestamptz not null default now()
);

-- Part Guesto (commissions, abonnements, conversions de tips, packs).
create table platform_revenues (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid references restaurants (id),
  order_id       uuid references orders (id),
  kind           text not null,                -- 'commission' | 'subscription' | 'tip_conversion' | 'points_pack'
  amount         numeric(10,3) not null,
  created_at     timestamptz not null default now()
);

-- Solde de points d'un profil.
create or replace function points_balance(p_profile uuid)
returns integer language sql stable as $$
  select coalesce(sum(points), 0)::int from points_transactions where profile_id = p_profile;
$$;

-- Distribution automatique au passage à 'paid' :
--  * clients : 4 % du total en TND → points (part au prorata de leurs articles ;
--    les invités sans compte ne cumulent pas) ;
--  * serveur : 2 % du total ;
--  * Guesto  : 2 % du total en revenu plateforme.
create or replace function distribute_loyalty_points()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  p record;
  order_total numeric := new.total_amount;
begin
  if new.status <> 'paid' or old.status = 'paid' or order_total <= 0 then
    return new;
  end if;

  -- Part client (4 %) au prorata des articles de chaque convive connecté.
  for p in
    select op.client_id,
           sum(oi.unit_price * oi.qty) as diner_total
      from order_participants op
      join order_items oi on oi.participant_id = op.id
     where op.order_id = new.id and op.client_id is not null
     group by op.client_id
  loop
    insert into points_transactions (profile_id, restaurant_id, order_id, type, points, label)
    values (p.client_id, new.restaurant_id, new.id, 'earned',
            round(p.diner_total * 0.04 * 100)::int,
            'Points fidélité — commande #' || new.order_number);
  end loop;

  -- Part serveur (2 %).
  if new.server_id is not null then
    insert into points_transactions (profile_id, restaurant_id, order_id, type, points, label)
    values (new.server_id, new.restaurant_id, new.id, 'earned',
            round(order_total * 0.02 * 100)::int,
            'Commission service — commande #' || new.order_number);
  end if;

  -- Part Guesto (2 %).
  insert into platform_revenues (restaurant_id, order_id, kind, amount)
  values (new.restaurant_id, new.id, 'commission', round(order_total * 0.02, 3));

  return new;
end $$;

create trigger orders_distribute_points
  after update of status on orders
  for each row execute function distribute_loyalty_points();

-- Récompenses échangeables contre des points.
create table rewards (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid references restaurants (id) on delete cascade, -- null = récompense globale Guesto
  name           text not null,
  cost           integer not null check (cost > 0),
  image_url      text,
  is_active      boolean not null default true
);

-- ---------------------------------------------------------------------------
-- 8. NOTATIONS (restaurant & serveur)
-- ---------------------------------------------------------------------------
create table ratings (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references restaurants (id) on delete cascade,
  order_id       uuid references orders (id),
  client_id      uuid not null references profiles (id),
  server_id      uuid references servers (id),
  target         rating_target not null,
  rating         numeric(2,1) not null check (rating between 1 and 5),
  comment        text,
  created_at     timestamptz not null default now(),
  unique (order_id, client_id, target)          -- une note par cible et par commande
);

-- ---------------------------------------------------------------------------
-- 9. ABONNEMENTS OWNER (Starter 79 / Pro 149 / Premium 299 TND/mois)
-- ---------------------------------------------------------------------------
create table subscriptions (
  id                    uuid primary key default gen_random_uuid(),
  restaurant_id         uuid not null references restaurants (id) on delete cascade,
  plan                  subscription_plan not null default 'starter',
  status                subscription_status not null default 'trialing',
  price_tnd             numeric(10,3) not null,
  current_period_start  date not null default current_date,
  current_period_end    date not null,
  created_at            timestamptz not null default now(),
  unique (restaurant_id)
);

-- ---------------------------------------------------------------------------
-- 10. CHAT (réservation / client ↔ serveur) & NOTIFICATIONS
-- ---------------------------------------------------------------------------
create table chat_threads (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references restaurants (id) on delete cascade,
  table_id       uuid references tables (id),
  client_id      uuid references profiles (id),
  server_id      uuid references servers (id),
  created_at     timestamptz not null default now()
);

create table chat_messages (
  id          uuid primary key default gen_random_uuid(),
  thread_id   uuid not null references chat_threads (id) on delete cascade,
  sender_id   uuid not null references profiles (id),
  body        text not null,
  created_at  timestamptz not null default now(),
  read_at     timestamptz
);

create table notifications (
  id          uuid primary key default gen_random_uuid(),
  profile_id  uuid not null references profiles (id) on delete cascade,
  kind        notif_kind not null,
  title       text not null,
  body        text,
  meta        jsonb not null default '{}',   -- ex. { "order_id": "...", "link_id": "..." }
  is_read     boolean not null default false,
  created_at  timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- 11. INDEX
-- ---------------------------------------------------------------------------
create index idx_tables_restaurant        on tables (restaurant_id);
create index idx_categories_restaurant    on categories (restaurant_id);
create index idx_products_restaurant      on products (restaurant_id);
create index idx_products_category        on products (category_id);
create index idx_links_server             on server_restaurant_links (server_id);
create index idx_links_restaurant         on server_restaurant_links (restaurant_id);
create index idx_orders_restaurant_status on orders (restaurant_id, status);
create index idx_orders_table             on orders (table_id);
create index idx_orders_server            on orders (server_id);
create index idx_orders_created_by        on orders (created_by);
create index idx_order_items_order        on order_items (order_id);
create index idx_participants_order       on order_participants (order_id);
create index idx_payments_order           on payments (order_id);
create index idx_points_profile           on points_transactions (profile_id);
create index idx_ratings_restaurant       on ratings (restaurant_id);
create index idx_ratings_server           on ratings (server_id);
create index idx_chat_messages_thread     on chat_messages (thread_id);
create index idx_notifications_profile    on notifications (profile_id, is_read);

-- ---------------------------------------------------------------------------
-- 12. HELPERS RLS
-- ---------------------------------------------------------------------------
create or replace function is_owner_of(rid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from restaurants where id = rid and owner_id = auth.uid());
$$;

create or replace function is_active_server_of(rid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from server_restaurant_links
    where restaurant_id = rid and server_id = auth.uid() and status = 'active');
$$;

-- Le client est-il créateur ou participant de la commande ?
create or replace function is_order_member(oid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from orders where id = oid and created_by = auth.uid())
      or exists (select 1 from order_participants where order_id = oid and client_id = auth.uid());
$$;

-- ---------------------------------------------------------------------------
-- 13. ROW LEVEL SECURITY
--     App Client : auth anonyme Supabase (signInAnonymously) au scan du QR,
--     upgradée en compte Google avant paiement → auth.uid() existe toujours.
-- ---------------------------------------------------------------------------
alter table profiles                enable row level security;
alter table restaurants             enable row level security;
alter table tables                  enable row level security;
alter table categories              enable row level security;
alter table products                enable row level security;
alter table servers                 enable row level security;
alter table server_restaurant_links enable row level security;
alter table orders                  enable row level security;
alter table order_participants      enable row level security;
alter table order_items             enable row level security;
alter table payments                enable row level security;
alter table points_transactions     enable row level security;
alter table platform_revenues       enable row level security;
alter table rewards                 enable row level security;
alter table ratings                 enable row level security;
alter table subscriptions           enable row level security;
alter table chat_threads            enable row level security;
alter table chat_messages           enable row level security;
alter table notifications           enable row level security;

-- PROFILES ------------------------------------------------------------------
create policy "profil : lecture de soi"      on profiles for select using (id = auth.uid());
create policy "profil : mise à jour de soi"  on profiles for update using (id = auth.uid());

-- RESTAURANTS / MENU : lecture publique (le menu est accessible sans compte) -
create policy "restaurants : lecture publique" on restaurants for select using (true);
create policy "restaurants : owner gère"       on restaurants for all
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());

create policy "tables : lecture publique" on tables for select using (true);
create policy "tables : owner gère"       on tables for all
  using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id));

create policy "categories : lecture publique" on categories for select using (true);
create policy "categories : owner gère"       on categories for all
  using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id));

create policy "products : lecture publique" on products for select using (true);
create policy "products : owner gère"       on products for all
  using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id));

-- SERVERS ---------------------------------------------------------------------
create policy "servers : lecture publique (profil CV)" on servers for select using (true);
create policy "servers : inscription"  on servers for insert with check (id = auth.uid());
create policy "servers : maj de soi"   on servers for update using (id = auth.uid());

-- LIENS D'ÉQUIPE ---------------------------------------------------------------
create policy "links : serveur voit les siens" on server_restaurant_links for select
  using (server_id = auth.uid());
create policy "links : owner voit son équipe"  on server_restaurant_links for select
  using (is_owner_of(restaurant_id));
create policy "links : owner invite"           on server_restaurant_links for insert
  with check (is_owner_of(restaurant_id));
create policy "links : owner gère"             on server_restaurant_links for update
  using (is_owner_of(restaurant_id));
create policy "links : serveur répond"         on server_restaurant_links for update
  using (server_id = auth.uid());
create policy "links : owner retire"           on server_restaurant_links for delete
  using (is_owner_of(restaurant_id));

-- ORDERS ------------------------------------------------------------------------
create policy "orders : client crée sa sélection" on orders for insert
  with check (created_by = auth.uid() and status = 'selection');
create policy "orders : membres lisent"           on orders for select
  using (is_order_member(id));
-- WITH CHECK explicite : sans lui, Postgres réutilise USING sur la ligne
-- modifiée et refuse le passage à 'cancelled' (annulation impossible).
create policy "orders : client maj (envoi/annulation)" on orders for update
  using (is_order_member(id) and status in ('selection', 'pending_confirmation'))
  with check (is_order_member(id) and status in ('selection', 'pending_confirmation', 'cancelled'));
create policy "orders : serveur du resto lit"     on orders for select
  using (is_active_server_of(restaurant_id));
create policy "orders : serveur fait avancer"     on orders for update
  using (is_active_server_of(restaurant_id));
create policy "orders : owner lit"                on orders for select
  using (is_owner_of(restaurant_id));
-- NB : l'écran cuisine du back-office filtre status in ('confirmed','preparing',…) ;
-- le trigger enforce_order_transition garantit qu'aucun statut n'est sauté.

-- ORDER PARTICIPANTS / ITEMS -----------------------------------------------------
create policy "participants : membres gèrent" on order_participants for all
  using (is_order_member(order_id)) with check (is_order_member(order_id));
create policy "participants : staff lit" on order_participants for select
  using (exists (select 1 from orders o where o.id = order_id
                 and (is_active_server_of(o.restaurant_id) or is_owner_of(o.restaurant_id))));

create policy "items : membres gèrent tant que sélection" on order_items for all
  using (exists (select 1 from orders o where o.id = order_id
                 and is_order_member(o.id) and o.status in ('selection', 'pending_confirmation')))
  with check (exists (select 1 from orders o where o.id = order_id
                 and is_order_member(o.id) and o.status in ('selection', 'pending_confirmation')));
create policy "items : membres lisent" on order_items for select
  using (is_order_member(order_id));
create policy "items : staff lit" on order_items for select
  using (exists (select 1 from orders o where o.id = order_id
                 and (is_active_server_of(o.restaurant_id) or is_owner_of(o.restaurant_id))));

-- PAYMENTS ------------------------------------------------------------------------
create policy "payments : client crée"  on payments for insert
  with check (client_id = auth.uid() and is_order_member(order_id));
create policy "payments : client lit"   on payments for select using (client_id = auth.uid());
create policy "payments : staff lit"    on payments for select
  using (is_owner_of(restaurant_id) or is_active_server_of(restaurant_id));
-- La confirmation (state='succeeded') est faite côté service_role (webhook Flouci/Konnect).

-- POINTS -----------------------------------------------------------------------------
create policy "points : chacun lit son ledger" on points_transactions for select
  using (profile_id = auth.uid());
-- Écritures uniquement via triggers/service_role (security definer) — pas de policy insert.

create policy "revenus : owner lit les siens" on platform_revenues for select
  using (restaurant_id is not null and is_owner_of(restaurant_id));

create policy "rewards : lecture publique" on rewards for select using (true);
create policy "rewards : owner gère" on rewards for all
  using (restaurant_id is not null and is_owner_of(restaurant_id))
  with check (restaurant_id is not null and is_owner_of(restaurant_id));

-- RATINGS ----------------------------------------------------------------------------
create policy "ratings : lecture publique" on ratings for select using (true);
create policy "ratings : client note ses commandes" on ratings for insert
  with check (client_id = auth.uid() and (order_id is null or is_order_member(order_id)));

-- SUBSCRIPTIONS -------------------------------------------------------------------------
create policy "subscriptions : owner lit" on subscriptions for select
  using (is_owner_of(restaurant_id));
-- Création/màj gérées côté service_role (webhooks de facturation).

-- CHAT ------------------------------------------------------------------------------------
create policy "threads : participants lisent" on chat_threads for select
  using (client_id = auth.uid() or server_id = auth.uid() or is_owner_of(restaurant_id));
create policy "threads : client ouvre" on chat_threads for insert
  with check (client_id = auth.uid());
create policy "messages : participants lisent" on chat_messages for select
  using (exists (select 1 from chat_threads t where t.id = thread_id
                 and (t.client_id = auth.uid() or t.server_id = auth.uid() or is_owner_of(t.restaurant_id))));
create policy "messages : participants écrivent" on chat_messages for insert
  with check (sender_id = auth.uid()
              and exists (select 1 from chat_threads t where t.id = thread_id
                          and (t.client_id = auth.uid() or t.server_id = auth.uid() or is_owner_of(t.restaurant_id))));

-- NOTIFICATIONS ------------------------------------------------------------------------------
create policy "notifs : chacun lit les siennes"  on notifications for select using (profile_id = auth.uid());
create policy "notifs : marquer comme lu"        on notifications for update using (profile_id = auth.uid());

-- ---------------------------------------------------------------------------
-- 14. REALTIME (websockets) — orders vers l'App Serveur & le back-office,
--     chat et notifications vers toutes les apps.
-- ---------------------------------------------------------------------------
do $$ begin
  alter publication supabase_realtime add table orders;
  alter publication supabase_realtime add table order_items;
  alter publication supabase_realtime add table server_restaurant_links;
  alter publication supabase_realtime add table chat_messages;
  alter publication supabase_realtime add table notifications;
exception when duplicate_object then
  raise notice 'Tables déjà dans la publication Realtime — ignoré.';
end $$;

-- ---------------------------------------------------------------------------
-- 15. STORAGE — buckets
-- ---------------------------------------------------------------------------
-- NB : les projets Supabase récents interdisent le SQL direct sur le Storage.
-- Si ce bloc affiche un avertissement, créez les 4 buckets via
-- Dashboard → Storage → New bucket ('id-cards' en PRIVÉ, les 3 autres publics).
do $$ begin
  insert into storage.buckets (id, name, public) values
    ('product-media',    'product-media',    true),   -- photos/vidéos produits
    ('restaurant-media', 'restaurant-media', true),   -- logos, covers, thème
    ('avatars',          'avatars',          true),
    ('id-cards',         'id-cards',         false)   -- cartes d'identité serveurs (PRIVÉ)
  on conflict (id) do nothing;
exception when others then
  raise notice 'Storage non modifiable en SQL (%) — créez les buckets via Dashboard → Storage.', sqlerrm;
end $$;

-- NB : sur les projets Supabase récents, le SQL Editor n'a pas le droit de
-- créer des policies sur storage.objects ("must be owner of table objects").
-- Ce bloc essaie, et vous indique quoi faire à la main si c'est refusé.
do $$ begin
  create policy "media produits : lecture publique" on storage.objects for select
    using (bucket_id in ('product-media', 'restaurant-media', 'avatars'));
  create policy "media produits : upload authentifié" on storage.objects for insert
    with check (bucket_id in ('product-media', 'restaurant-media', 'avatars') and auth.uid() is not null);
  create policy "id-cards : serveur upload dans son dossier" on storage.objects for insert
    with check (bucket_id = 'id-cards' and (storage.foldername(name))[1] = auth.uid()::text);
  create policy "id-cards : serveur lit son dossier" on storage.objects for select
    using (bucket_id = 'id-cards' and (storage.foldername(name))[1] = auth.uid()::text);
exception when insufficient_privilege then
  raise notice 'Impossible de créer les policies storage ici — créez-les via Dashboard → Storage → Policies.';
end $$;
-- La vérification des cartes d'identité se fait via service_role (équipe Guesto).

-- ---------------------------------------------------------------------------
-- 16. AVIS PAR PLAT (page produit de l'App Client)
-- ---------------------------------------------------------------------------
create table product_reviews (
  id          uuid primary key default gen_random_uuid(),
  product_id  uuid not null references products (id) on delete cascade,
  client_id   uuid references profiles (id),
  author_name text not null,                 -- snapshot (l'avis survit au compte)
  avatar_url  text,
  rating      numeric(2,1) not null check (rating between 1 and 5),
  comment     text,
  created_at  timestamptz not null default now()
);

create index idx_product_reviews_product on product_reviews (product_id);

alter table product_reviews enable row level security;
create policy "avis plats : lecture publique" on product_reviews for select using (true);
create policy "avis plats : client authentifié écrit" on product_reviews for insert
  with check (client_id = auth.uid());

-- ---------------------------------------------------------------------------
-- 17. VUES pour l'App Client & le back-office (agrégats prêts à consommer)
-- ---------------------------------------------------------------------------

-- Produits avec slug de catégorie + note moyenne + nb d'avis.
create or replace view menu_products
  with (security_invoker = on) as
select p.*,
       c.slug as category_slug,
       round(coalesce(avg(pr.rating), 0), 1) as avg_rating,
       count(pr.id) as review_count
  from products p
  left join categories c on c.id = p.category_id
  left join product_reviews pr on pr.product_id = p.id
 group by p.id, c.slug;

-- Catégories avec nombre de produits disponibles.
create or replace view menu_categories
  with (security_invoker = on) as
select c.*,
       (select count(*) from products p
         where p.category_id = c.id and p.is_available) as product_count
  from categories c;

-- Restaurant avec note moyenne + nb d'avis clients.
create or replace view restaurant_summary
  with (security_invoker = on) as
select r.*,
       round(coalesce(avg(rt.rating), 0), 1) as avg_rating,
       count(rt.id) as review_count
  from restaurants r
  left join ratings rt on rt.restaurant_id = r.id and rt.target = 'restaurant'
 group by r.id;

-- ---------------------------------------------------------------------------
-- 18. updated_at automatique
-- ---------------------------------------------------------------------------
create or replace function touch_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at := now(); return new; end $$;

create trigger profiles_touch    before update on profiles    for each row execute function touch_updated_at();
create trigger restaurants_touch before update on restaurants for each row execute function touch_updated_at();
create trigger products_touch    before update on products    for each row execute function touch_updated_at();
