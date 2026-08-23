-- =============================================================================
--  CANARI — PRODUIT MANQUANT : « Café crème » (contre-vérification PDF)
-- =============================================================================
--  Comparaison du PDF « menu canari.pdf » (7 pages, texte extrait et police
--  encodée décodée) avec la base :
--
--    · 102 produits en base, 102 produits sur le PDF ;
--    · 100 correspondances exactes + 6 renommages déjà appliqués par
--      canari-fix-produits.sql (Milkshake, Pizza kids, Pancakes,
--      Gaufre Glacée, Supplément au choix, Cocktail De Fruit Tropical) ;
--    · UN SEUL produit du PDF absent de la base : « Café crème » à 4,5 Dt
--      (la base n'a que « Café Crème Nestlé » à 5,5 Dt — le PDF liste les
--      deux, à des prix différents : ce sont bien deux produits) ;
--    · « Banana Split » (en base) n'apparaît pas dans le texte extrait, mais
--      deux pages du PDF sont des images sans texte — il y figure sans doute.
--      Rien à corriger.
--
--  Photo : vérifiée visuellement (café crème au lait versé, latte art),
--  format téléphone 1080×1440. Idempotent : rejouer ne crée pas de doublon.
-- =============================================================================

insert into products
  (restaurant_id, category_id, slug, name, description, price, image_url)
select
  'f10a3a25-3e69-4092-ac78-cf2dfb290e2d',
  'fdf745f9-704c-4272-af61-15f5818d69ba',        -- Les Boissons Chaudes
  'cafe-creme',
  'Café crème',
  'Espresso adouci au lait chaud, mousse légère.',
  4.5,
  'https://images.unsplash.com/photo-1541167760496-1628856ab772?w=1080&h=1440&fit=crop&q=80&auto=format'
where not exists (
  select 1 from products
   where restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
     and (slug = 'cafe-creme' or lower(name) = 'café crème')
);

-- =============================================================================
--  Vérification
-- =============================================================================
--    select name, price from products
--     where restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
--       and name ilike '%crème%';
--    -- attendu : Café crème (4,5) ET Café Crème Nestlé (5,5)
--
--    select count(*) from products
--     where restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';
--    -- attendu : 103
-- =============================================================================
