-- ============================================================================
-- GUESTO — Promotion « À la une » par défaut.
-- Patch IDEMPOTENT. À exécuter dans le SQL Editor Supabase (après schema.sql).
-- ============================================================================
--
-- L'encart promo de l'App Client (« À la une ») met en avant le PREMIER
-- produit en offre. Ce patch permet à l'owner de CHOISIR ce produit depuis le
-- back-office (Menu → étoile sur un produit en offre) au lieu de subir
-- l'ordre du menu.
--
-- L'application lit `featured` de façon défensive : tout fonctionne même
-- AVANT l'exécution de ce patch — la sélection est alors simplement
-- indisponible (message explicite au premier clic sur l'étoile).
-- ----------------------------------------------------------------------------

alter table products
  add column if not exists featured boolean not null default false;

-- Une seule vedette par restaurant — garanti en base, pas seulement en app.
create unique index if not exists products_one_featured_per_restaurant
  on products (restaurant_id)
  where featured;

-- Réexpose la vue menu_products avec la nouvelle colonne (`select p.*` est
-- figé à la création de la vue → drop + recreate, comme product-media.sql).
drop view if exists menu_products;
create view menu_products
  with (security_invoker = on) as
select p.*,
       c.slug as category_slug,
       round(coalesce(avg(pr.rating), 0), 1) as avg_rating,
       count(pr.id) as review_count
  from products p
  left join categories c on c.id = p.category_id
  left join product_reviews pr on pr.product_id = p.id
 group by p.id, c.slug;
