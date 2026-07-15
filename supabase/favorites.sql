-- ============================================================
-- Favoris client — plats aimés par un utilisateur (compte ou invité anonyme).
-- À exécuter dans Supabase : Dashboard → SQL Editor → coller → Run.
-- ============================================================

create table if not exists favorites (
  profile_id  uuid not null references profiles (id) on delete cascade,
  product_id  uuid not null references products (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (profile_id, product_id)
);

create index if not exists idx_favorites_profile on favorites (profile_id);

alter table favorites enable row level security;

-- Chaque utilisateur ne voit et ne gère QUE ses propres favoris.
create policy "favoris : lecture de soi" on favorites
  for select using (profile_id = auth.uid());

create policy "favoris : ajout de soi" on favorites
  for insert with check (profile_id = auth.uid());

create policy "favoris : retrait de soi" on favorites
  for delete using (profile_id = auth.uid());

-- La couche data lit les favoris via la vue menu_products (jointure) ;
-- rien d'autre à créer.
