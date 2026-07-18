-- ============================================================================
-- GUESTO — EXTENSION BACK-OFFICE OWNER + SUPERADMIN (équipe Guesto)
-- À exécuter APRÈS schema.sql (+ prod-fixes.sql). Idempotent : ré-exécutable.
--
-- Contenu :
--   1. Helper RLS is_admin() (rôle 'admin' = équipe Guesto / superadmin).
--   2. restaurants.is_active (suspension d'un établissement par Guesto).
--   3. Lecture des profils "staff" (noms/avatars des serveurs & owners
--      visibles dans les back-offices — les profils clients restent privés).
--   4. Policies owner manquantes : avancement des commandes (cuisine),
--      encaissement espèces, gestion de l'abonnement (démo sans PSP).
--   5. Policies superadmin : lecture globale + vérification d'identité des
--      serveurs + gestion des abonnements + revenus plateforme.
--   6. Compte superadmin de démo : admin@guesto.tn / guesto123.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. HELPER RLS
-- ---------------------------------------------------------------------------
create or replace function is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'admin');
$$;

-- ---------------------------------------------------------------------------
-- 2. SUSPENSION D'UN RESTAURANT (superadmin)
-- ---------------------------------------------------------------------------
alter table restaurants add column if not exists is_active boolean not null default true;

-- ---------------------------------------------------------------------------
-- 3. PROFILS — les back-offices doivent pouvoir afficher noms/avatars du
--    staff (serveurs, owners). Les profils clients restent en lecture de soi.
-- ---------------------------------------------------------------------------
drop policy if exists "profils : lecture du staff" on profiles;
create policy "profils : lecture du staff" on profiles for select
  using (role in ('server', 'owner'));

drop policy if exists "profils : admin lit tout" on profiles;
create policy "profils : admin lit tout" on profiles for select
  using (is_admin());

-- ---------------------------------------------------------------------------
-- 4. POLICIES OWNER MANQUANTES
-- ---------------------------------------------------------------------------

-- L'owner fait avancer les commandes depuis le back-office (écran cuisine :
-- confirmed → preparing → served, encaissement : served → paid, annulation).
-- Le trigger enforce_order_transition reste le filet de sécurité : aucune
-- étape du cycle ne peut être sautée, ni la confirmation serveur contournée.
drop policy if exists "orders : owner fait avancer" on orders;
create policy "orders : owner fait avancer" on orders for update
  using (is_owner_of(restaurant_id))
  with check (is_owner_of(restaurant_id));

-- Encaissement en espèces depuis le back-office (fin de repas).
-- Les paiements en ligne (Flouci/Konnect/CTP) restent créés par le client et
-- confirmés côté service_role (webhooks) — l'owner ne peut insérer que du cash.
drop policy if exists "payments : owner encaisse (espèces)" on payments;
create policy "payments : owner encaisse (espèces)" on payments for insert
  with check (is_owner_of(restaurant_id) and provider = 'cash');

-- Gestion de l'abonnement par l'owner — MODE DÉMO : en production, la
-- création/màj passe par les webhooks de facturation (service_role).
drop policy if exists "subscriptions : owner souscrit (démo)" on subscriptions;
create policy "subscriptions : owner souscrit (démo)" on subscriptions for insert
  with check (is_owner_of(restaurant_id));
drop policy if exists "subscriptions : owner change de plan (démo)" on subscriptions;
create policy "subscriptions : owner change de plan (démo)" on subscriptions for update
  using (is_owner_of(restaurant_id))
  with check (is_owner_of(restaurant_id));

-- Notification d'invitation vers le serveur (best effort, écrite par l'owner).
drop policy if exists "notifs : staff écrit" on notifications;
create policy "notifs : staff écrit" on notifications for insert
  with check (auth.uid() is not null);

-- ---------------------------------------------------------------------------
-- 5. POLICIES SUPERADMIN (équipe Guesto)
-- ---------------------------------------------------------------------------

-- Pilotage des restaurants partenaires (activation/suspension).
drop policy if exists "restaurants : admin gère" on restaurants;
create policy "restaurants : admin gère" on restaurants for update
  using (is_admin()) with check (is_admin());

-- Vérification d'identité des serveurs (pending → verified / rejected).
drop policy if exists "servers : admin vérifie" on servers;
create policy "servers : admin vérifie" on servers for update
  using (is_admin()) with check (is_admin());

-- Lecture globale pour les KPIs plateforme.
drop policy if exists "links : admin lit" on server_restaurant_links;
create policy "links : admin lit" on server_restaurant_links for select
  using (is_admin());

drop policy if exists "orders : admin lit" on orders;
create policy "orders : admin lit" on orders for select using (is_admin());

drop policy if exists "items : admin lit" on order_items;
create policy "items : admin lit" on order_items for select using (is_admin());

drop policy if exists "participants : admin lit" on order_participants;
create policy "participants : admin lit" on order_participants for select using (is_admin());

drop policy if exists "payments : admin lit" on payments;
create policy "payments : admin lit" on payments for select using (is_admin());

drop policy if exists "points : admin lit" on points_transactions;
create policy "points : admin lit" on points_transactions for select using (is_admin());

-- Revenus Guesto : lecture globale + écriture (encaissement des abonnements).
drop policy if exists "revenus : admin lit tout" on platform_revenues;
create policy "revenus : admin lit tout" on platform_revenues for select
  using (is_admin());
drop policy if exists "revenus : admin écrit" on platform_revenues;
create policy "revenus : admin écrit" on platform_revenues for insert
  with check (is_admin());

-- Abonnements : gestion complète par l'équipe Guesto.
drop policy if exists "subscriptions : admin gère" on subscriptions;
create policy "subscriptions : admin gère" on subscriptions for all
  using (is_admin()) with check (is_admin());

-- Cartes d'identité (bucket privé id-cards) : lecture par l'équipe Guesto.
-- Peut échouer dans le SQL Editor ("must be owner of table objects") →
-- créez alors la policy via Dashboard → Storage → id-cards → Policies.
do $$ begin
  create policy "id-cards : admin lit tout" on storage.objects for select
    using (bucket_id = 'id-cards' and is_admin());
exception
  when insufficient_privilege then
    raise notice 'Policy storage id-cards non créée ici — faites-le via Dashboard → Storage → Policies.';
  when duplicate_object then
    raise notice 'Policy id-cards admin déjà présente — ignoré.';
end $$;

-- ---------------------------------------------------------------------------
-- 5 bis. REALTIME — le plan de salle du back-office écoute aussi `tables`
-- (création/désactivation/régénération de QR) et `payments` (encaissements).
-- ---------------------------------------------------------------------------
do $$ begin
  alter publication supabase_realtime add table tables;
exception when duplicate_object then
  raise notice 'tables déjà dans la publication Realtime — ignoré.';
end $$;
do $$ begin
  alter publication supabase_realtime add table payments;
exception when duplicate_object then
  raise notice 'payments déjà dans la publication Realtime — ignoré.';
end $$;

-- ---------------------------------------------------------------------------
-- 6. COMPTE SUPERADMIN DE DÉMO — admin@guesto.tn / guesto123
-- ---------------------------------------------------------------------------
insert into auth.users
  (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
   raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
   confirmation_token, recovery_token, email_change, email_change_token_new)
values
  ('00000000-0000-0000-0000-000000000000', '90000000-0000-4000-8000-000000000001',
   'authenticated', 'authenticated',
   'admin@guesto.tn', crypt('guesto123', gen_salt('bf')), now(),
   '{"provider":"email","providers":["email"]}',
   '{"role":"admin","full_name":"Équipe Guesto","avatar_url":"https://images.unsplash.com/photo-1560250097-0b93528c311a?w=200"}',
   now(), now(), '', '', '', '')
on conflict (id) do nothing;

insert into auth.identities
  (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text,
       jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
       'email', now(), now(), now()
from auth.users u
where u.email = 'admin@guesto.tn'
  and not exists (select 1 from auth.identities i where i.user_id = u.id and i.provider = 'email');

-- Si le profil existait déjà (trigger), forcer le rôle admin.
update profiles set role = 'admin', full_name = coalesce(full_name, 'Équipe Guesto')
 where id = '90000000-0000-4000-8000-000000000001';
