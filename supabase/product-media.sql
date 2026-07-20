-- ============================================================================
-- GUESTO — Multi-médias produit : plusieurs vidéos par produit.
-- Patch IDEMPOTENT. À exécuter dans le SQL Editor Supabase (après schema.sql).
-- ============================================================================
--
-- Contexte : la table `products` possède déjà `image_url` (photo de couverture,
-- obligatoire), `gallery text[]` (photos additionnelles) et `video_url text`
-- (UNE vidéo, legacy). Ce patch ajoute la prise en charge de PLUSIEURS vidéos.
--
-- L'application lit `videos` de façon défensive (requête séparée + fallback []),
-- donc elle continue de fonctionner même AVANT l'exécution de ce patch : seule
-- la vidéo principale (video_url) reste alors visible.
-- ----------------------------------------------------------------------------

-- 1. Nouvelle colonne : liste ordonnée de vidéos (URL Storage ou externes).
alter table products
  add column if not exists videos text[] not null default '{}';

-- 2. Migration douce : les produits déjà pourvus d'une vidéo unique (video_url)
--    récupèrent cette vidéo dans `videos` si le tableau est encore vide.
update products
   set videos = array[video_url]
 where video_url is not null
   and coalesce(array_length(videos, 1), 0) = 0;

-- 3. Réexpose la vue menu_products avec la nouvelle colonne. `select p.*` est
--    figé à la création de la vue → drop + recreate. Étape facultative :
--    l'app lit aussi `videos` en requête défensive séparée, donc tout marche
--    même sans ce rafraîchissement.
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
