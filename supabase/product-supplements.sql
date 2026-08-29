-- =============================================================================
--  SUPPLÉMENTS SUR UN PRODUIT (extras payants ou offerts)
-- =============================================================================
--  À exécuter dans le SQL Editor de Supabase. Idempotent.
--
--  Différence avec les TYPES AU CHOIX (product-variants.sql) :
--    · type       = déclinaison exclusive, sans effet sur le prix (parfum) ;
--    · supplément = ajout OPTIONNEL et CUMULABLE, avec un prix propre
--      (« + Nutella 2 DT », « + Amandes » offert).
--
--  Format : liste JSON [{ "name": "Nutella", "price": 2 }, …] — price à 0
--  (ou absent) = supplément offert. NULL ou vide = produit sans suppléments.
--
--  Le choix du client est appliqué CÔTÉ SERVEUR (order-actions) : le prix des
--  suppléments est relu en base au moment de l'ajout au panier — jamais pris
--  du navigateur — puis figé dans le snapshot `order_items.unit_price`, et
--  les noms rejoignent `order_items.note`. Les triggers de total existants
--  (unit_price × qty) fonctionnent donc sans aucune modification, et l'app
--  serveur comme le back-office affichent déjà la note : rien d'autre à
--  migrer.
-- =============================================================================

alter table products
  add column if not exists supplements jsonb;

comment on column products.supplements is
  'Suppléments optionnels [{name, price}] — price 0/absent = offert. Choix client figé dans order_items (unit_price + note).';

-- ---------------------------------------------------------------------------
--  Produit de TEST (restaurant Canari) — à supprimer une fois la fonction
--  validée : depuis /admin/menu, ou :
--    delete from products where slug = 'produit-test-supplements';
-- ---------------------------------------------------------------------------
insert into products
  (restaurant_id, category_id, slug, name, description, price, image_url, supplements)
select
  'f10a3a25-3e69-4092-ac78-cf2dfb290e2d',
  'de734269-eb0d-421a-94f0-9dce8a42c562',        -- Crêpes Sucrées
  'produit-test-supplements',
  'Crêpe Test Suppléments',
  'Produit de démonstration des suppléments : Nutella (+2 DT), Fromage (+1,5 DT), Amandes (offert).',
  5.0,
  -- Photo de crêpe déjà vérifiée visuellement (canari-photos.sql).
  'https://images.unsplash.com/photo-1565087170449-fa23854a6100?w=1080&h=1440&fit=crop&q=80&auto=format',
  '[{"name":"Nutella","price":2},{"name":"Fromage","price":1.5},{"name":"Amandes","price":0}]'::jsonb
where not exists (
  select 1 from products
   where restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
     and slug = 'produit-test-supplements'
);

-- =============================================================================
--  Vérification
-- =============================================================================
--    select name, price, supplements from products
--     where slug = 'produit-test-supplements';
--    -- attendu : 1 ligne, 3 suppléments
--
--    -- après un ajout au panier avec Nutella + Amandes :
--    select product_name, unit_price, note from order_items
--     order by created_at desc limit 3;
--    -- attendu : unit_price = 7.0 (5 + 2 + 0), note = '+ Nutella, + Amandes'
-- =============================================================================
