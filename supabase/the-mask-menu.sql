-- ============================================================
-- THE MASK : menu complet (35 catégories, 181 produits)
-- ------------------------------------------------------------
-- PRÉREQUIS — créer d'abord le COMPTE du restaurant :
--   /superadmin/restaurants → « + Nouveau compte restaurant »
--   Nom : The Mask   ·   Slug attendu par ce script : the-mask
--
-- Ce script n'écrit QUE le menu (catégories + produits) et il est
-- IDEMPOTENT : relancé, il met à jour au lieu de dupliquer.
--
-- Photos : toutes VÉRIFIÉES VISUELLEMENT (aucune URL au jugé).
--   · produits   : format téléphone 1080×1440 (portrait) ;
--   · catégories : 800×800, sujet général, sans logo ni texte.
--
-- Descriptions et ingrédients : recettes STANDARD, écrites d'après
-- l'intitulé de la carte. À faire valider par le chef avant publication
-- (allergènes notamment).
-- ============================================================

do $$
declare
  v_resto uuid;
  v_cat   uuid;
begin
  select id into v_resto from restaurants where slug = 'the-mask';
  if v_resto is null then
    raise exception 'Restaurant « the-mask » introuvable — créez d''abord le compte depuis /superadmin/restaurants.';
  end if;


  -- ---- 1. Breakfast (6 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'breakfast', 'Breakfast', 'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?w=800&h=800&fit=crop&q=80&auto=format', 1)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'breakfast-quicky', 'Quicky', 'La formule express du matin, prête en quelques minutes.', 9.500, 'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café ou thé', 'jus pressé', 'croissant', 'beurre', 'confiture']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'breakfast-buongiorno', 'Buongiorno', 'Le petit déjeuner à l''italienne, viennoiserie et café.', 11.500, 'https://images.unsplash.com/photo-1482049016688-2d3e1b311543?w=1080&h=1440&fit=crop&q=80&auto=format', array['Cappuccino', 'jus d''orange', 'croissant', 'pain', 'beurre', 'confiture', 'miel']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'breakfast-ocean-breakfast', 'Ocean Breakfast', 'Formule iodée autour du saumon et de l''avocat.', 15.000, 'https://images.unsplash.com/photo-1623334044303-241021148842?w=1080&h=1440&fit=crop&q=80&auto=format', array['Toast', 'saumon fumé', 'avocat', 'œuf', 'citron', 'salade', 'boisson chaude']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'breakfast-sweet', 'Sweet', 'Version gourmande : pancakes ou pain perdu et fruits frais.', 16.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pancakes ou pain perdu', 'pâte chocolat', 'fruits frais', 'yaourt', 'boisson chaude']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'breakfast-tunisino', 'Tunisino', 'Le petit déjeuner tunisien traditionnel.', 18.000, 'https://images.unsplash.com/photo-1677137261161-0095c10418ef?w=1080&h=1440&fit=crop&q=80&auto=format', array['Mlawi', 'bsissa', 'ricotta', 'miel', 'huile d''olive', 'œufs', 'thé ou café']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'breakfast-fit', 'Fit', 'Équilibré et riche en protéines, pour bien démarrer.', 19.000, 'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?w=1080&h=1440&fit=crop&q=80&auto=format', array['Flocons d''avoine', 'œufs', 'avocat', 'fromage blanc', 'fruits frais', 'jus détox']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 2. Brunch (1 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'brunch', 'Brunch', 'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?w=800&h=800&fit=crop&q=80&auto=format', 2)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'brunch-menu-complet', 'Menu complet', 'Le brunch signature, servi en plusieurs services et à partager.', 40.000, 'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café et jus', 'viennoiseries', 'œufs au choix', 'charcuterie', 'fromages', 'crêpes', 'pancakes', 'fruits frais', 'mignardises']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 3. Pâtisserie (8 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'patisserie', 'Pâtisserie', 'https://images.unsplash.com/photo-1524351199678-941a58a3df50?w=800&h=800&fit=crop&q=80&auto=format', 3)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'patisserie-snickers', 'Snickers', 'Entremets caramel, cacahuètes et chocolat.', 6.000, 'https://images.unsplash.com/photo-1524351199678-941a58a3df50?w=1080&h=1440&fit=crop&q=80&auto=format', array['Chocolat', 'caramel', 'cacahuètes', 'biscuit', 'crème']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'patisserie-red-velvet', 'Red Velvet', 'Gâteau rouge velours au cream cheese.', 6.000, 'https://images.unsplash.com/photo-1638519651608-412009302a02?w=1080&h=1440&fit=crop&q=80&auto=format', array['Farine', 'cacao', 'colorant betterave', 'cream cheese', 'sucre', 'beurre']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'patisserie-san-sebastian', 'San Sebastian', 'Cheesecake basque brûlé, cœur fondant.', 10.500, 'https://images.unsplash.com/photo-1517427294546-5aa121f68e8a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Cream cheese', 'œufs', 'crème', 'sucre', 'farine']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'patisserie-mousse-chocolat', 'Mousse Chocolat', 'Mousse aérienne au chocolat noir.', 6.000, 'https://images.unsplash.com/photo-1617305855058-336d24456869?w=1080&h=1440&fit=crop&q=80&auto=format', array['Chocolat noir', 'œufs', 'crème', 'sucre']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'patisserie-tiramisu', 'Tiramisu', 'Le classique italien au café et mascarpone.', 9.500, 'https://images.unsplash.com/photo-1571877227200-a0d98ea607e9?w=1080&h=1440&fit=crop&q=80&auto=format', array['Mascarpone', 'biscuits cuillère', 'café', 'cacao', 'œufs']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'patisserie-dacquoise', 'Dacquoise', 'Biscuit meringué aux amandes et crème praliné.', 6.000, 'https://images.unsplash.com/photo-1610137512859-aa919f651a05?w=1080&h=1440&fit=crop&q=80&auto=format', array['Blancs d''œufs', 'amandes', 'sucre', 'praliné', 'crème']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'patisserie-cheesecake', 'Cheesecake', 'Cheesecake crémeux sur base de biscuit.', 9.000, 'https://images.unsplash.com/photo-1524351199678-941a58a3df50?w=1080&h=1440&fit=crop&q=80&auto=format', array['Cream cheese', 'biscuits', 'beurre', 'sucre', 'coulis de fruits']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'patisserie-pistache', 'Pistache', 'Entremets à la crème de pistache.', 6.000, 'https://images.unsplash.com/photo-1638519651608-412009302a02?w=1080&h=1440&fit=crop&q=80&auto=format', array['Crème pistache', 'pistaches concassées', 'biscuit', 'chocolat blanc']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 4. Ice Cream (4 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'ice-cream', 'Ice Cream', 'https://images.unsplash.com/photo-1588195539297-f0b4efdb5472?w=800&h=800&fit=crop&q=80&auto=format', 4)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'ice-cream-solo-scoop', 'Solo Scoop', 'Une boule, parfum au choix.', 5.000, 'https://images.unsplash.com/photo-1588195539297-f0b4efdb5472?w=1080&h=1440&fit=crop&q=80&auto=format', array['Glace artisanale', 'cornet ou coupe']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'ice-cream-double-scoop', 'Double Scoop', 'Deux boules, deux parfums.', 8.000, 'https://images.unsplash.com/photo-1597249536924-b226b1a1259d?w=1080&h=1440&fit=crop&q=80&auto=format', array['Glace artisanale', 'coupe']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'ice-cream-triple-scoop', 'Triple Scoop', 'Trois boules à composer.', 10.000, 'https://images.unsplash.com/photo-1636696301991-3e176a6b77dc?w=1080&h=1440&fit=crop&q=80&auto=format', array['Glace artisanale', 'coupe', 'décor']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'ice-cream-banana-split', 'Banana Split', 'Le grand classique : banane, glace et chantilly.', 12.000, 'https://images.unsplash.com/photo-1657225953401-5f95007fc8e0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Banane', 'glace vanille, chocolat, fraise', 'chantilly', 'sauce chocolat', 'amandes']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 5. Fondant (3 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'fondant', 'Fondant', 'https://images.unsplash.com/photo-1617305855058-336d24456869?w=800&h=800&fit=crop&q=80&auto=format', 5)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'fondant-chocolat', 'Chocolat', 'Fondant au cœur coulant, servi tiède.', 8.000, 'https://images.unsplash.com/photo-1617305855058-336d24456869?w=1080&h=1440&fit=crop&q=80&auto=format', array['Chocolat noir', 'beurre', 'œufs', 'sucre', 'farine']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'fondant-noisette', 'Noisette', 'Fondant parfumé à la noisette.', 9.000, 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=1080&h=1440&fit=crop&q=80&auto=format', array['Chocolat', 'pâte de noisette', 'beurre', 'œufs', 'noisettes concassées']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'fondant-pistache', 'Pistache', 'Fondant à la crème de pistache.', 10.000, 'https://images.unsplash.com/photo-1610137512859-aa919f651a05?w=1080&h=1440&fit=crop&q=80&auto=format', array['Chocolat blanc', 'crème pistache', 'beurre', 'œufs', 'pistaches']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 6. Chocolat Chaud (3 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'chocolat-chaud', 'Chocolat Chaud', 'https://images.unsplash.com/photo-1542990253-0d0f5be5f0ed?w=800&h=800&fit=crop&q=80&auto=format', 6)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'chocolat-chaud-chocolat-petit', 'Chocolat — petit', 'Chocolat chaud onctueux, format tasse.', 7.000, 'https://images.unsplash.com/photo-1542990253-0d0f5be5f0ed?w=1080&h=1440&fit=crop&q=80&auto=format', array['Chocolat', 'lait entier']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'chocolat-chaud-chocolat-grand', 'Chocolat — grand', 'Le même, en grande tasse.', 8.500, 'https://images.unsplash.com/photo-1618576230663-9714aecfb99a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Chocolat', 'lait entier']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'chocolat-chaud-demi-chaud', 'Demi chaud', 'Chocolat chaud servi avec une boule de glace.', 9.500, 'https://images.unsplash.com/photo-1719953107038-da34352e407e?w=1080&h=1440&fit=crop&q=80&auto=format', array['Chocolat chaud', 'boule de glace vanille', 'chantilly']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 7. Hot Drinks (11 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'hot-drinks', 'Hot Drinks', 'https://images.unsplash.com/photo-1510591509098-f4fdc6d0ff04?w=800&h=800&fit=crop&q=80&auto=format', 7)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'hot-drinks-expresso', 'Expresso', 'Expresso serré, crema dense.', 4.500, 'https://images.unsplash.com/photo-1510591509098-f4fdc6d0ff04?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café arabica']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'hot-drinks-americano', 'Americano', 'Expresso allongé à l''eau chaude.', 5.000, 'https://images.unsplash.com/photo-1610889556528-9a770e32642f?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'eau chaude']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'hot-drinks-cappuccin', 'Cappuccin', 'Expresso et mousse de lait.', 5.500, 'https://images.unsplash.com/photo-1647670869056-858f74e5403a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'lait', 'mousse de lait']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'hot-drinks-cafe-creme', 'Café Crème', 'Café allongé à la crème de lait.', 6.000, 'https://images.unsplash.com/photo-1529892485617-25f63cd7b1e9?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'lait', 'crème']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'hot-drinks-chocolat-au-lait', 'Chocolat au lait', 'Chocolat chaud au lait, doux.', 6.000, 'https://images.unsplash.com/photo-1618576230663-9714aecfb99a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Chocolat', 'lait']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'hot-drinks-nescafe-au-lait', 'Nescafé au lait', 'Café soluble préparé au lait.', 6.000, 'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café soluble', 'lait', 'sucre']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'hot-drinks-cafe-turc', 'Café Turc', 'Préparé au cezve, servi avec son marc.', 8.000, 'https://images.unsplash.com/photo-1695593217066-1e663f8524db?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café moulu très fin', 'eau', 'sucre']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'hot-drinks-cappucino-arome', 'Cappucino Arôme', 'Cappuccino aromatisé au choix.', 8.000, 'https://images.unsplash.com/photo-1542990253-0d0f5be5f0ed?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'lait', 'sirop (vanille, caramel ou noisette)']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'hot-drinks-cappucino-chantilly', 'Cappucino Chantilly', 'Cappuccino coiffé de chantilly et cacao.', 9.000, 'https://images.unsplash.com/photo-1719953107038-da34352e407e?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'lait', 'chantilly', 'cacao']::text[], 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'hot-drinks-mocha', 'Mocha', 'Café et chocolat, coiffé de chantilly.', 9.000, 'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?w=1080&h=1440&fit=crop&q=80&auto=format', array['Expresso', 'chocolat', 'lait', 'chantilly']::text[], 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'hot-drinks-cafe-liegeois', 'Café Liégeois', 'Café glacé, glace vanille et chantilly.', 9.000, 'https://images.unsplash.com/photo-1510591509098-f4fdc6d0ff04?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café froid', 'glace vanille', 'chantilly', 'cacao']::text[], 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 8. Thé (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'the', 'Thé', 'https://images.unsplash.com/photo-1591299089616-c9604047b1a6?w=800&h=800&fit=crop&q=80&auto=format', 8)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'the-vert', 'Vert', 'Thé vert à la menthe, servi en verre.', 4.000, 'https://images.unsplash.com/photo-1591299089616-c9604047b1a6?w=1080&h=1440&fit=crop&q=80&auto=format', array['Thé vert', 'menthe fraîche', 'sucre']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'the-infusion', 'Infusion', 'Infusion de plantes, sans théine.', 5.000, 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=1080&h=1440&fit=crop&q=80&auto=format', array['Verveine', 'camomille', 'tilleul']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'the-vert-amandes', 'Vert amandes', 'Thé vert et amandes grillées.', 6.000, 'https://images.unsplash.com/photo-1571756681237-bec114be6320?w=1080&h=1440&fit=crop&q=80&auto=format', array['Thé vert', 'menthe', 'amandes grillées']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'the-pignons', 'Pignons', 'Thé aux pignons de pin, le plus prisé.', 10.000, 'https://images.pexels.com/photos/10805330/pexels-photo-10805330.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Thé vert', 'menthe', 'pignons de pin']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'the-fruits-sec', 'Fruits sec', 'Thé garni d''un assortiment de fruits secs.', 10.000, 'https://images.unsplash.com/photo-1608133988679-554453a5a3cc?w=1080&h=1440&fit=crop&q=80&auto=format', array['Thé vert', 'amandes', 'noix', 'pignons', 'cacahuètes']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 9. Iced Coffee (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'iced-coffee', 'Iced Coffee', 'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?w=800&h=800&fit=crop&q=80&auto=format', 9)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'iced-coffee-vanille', 'Vanille', 'Café glacé parfumé à la vanille.', 8.000, 'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'lait', 'sirop vanille', 'glaçons']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'iced-coffee-caramel', 'Caramel', 'Café glacé au caramel.', 8.000, 'https://images.unsplash.com/photo-1719953107038-da34352e407e?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'lait', 'caramel', 'glaçons']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'iced-coffee-noisette', 'Noisette', 'Café glacé à la noisette.', 8.500, 'https://images.unsplash.com/photo-1637178035222-a08f2d4dd1a3?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'lait', 'sirop noisette', 'glaçons']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'iced-coffee-cookies', 'Cookies', 'Café glacé aux éclats de cookies.', 8.500, 'https://images.unsplash.com/photo-1726039468346-2f3e0f1f5b52?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'lait', 'cookies', 'chantilly']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'iced-coffee-chocolat', 'Chocolat', 'Café glacé chocolaté.', 9.000, 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'lait', 'chocolat', 'glaçons', 'chantilly']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 10. Frappuccino (8 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'frappuccino', 'Frappuccino', 'https://images.unsplash.com/photo-1637178035222-a08f2d4dd1a3?w=800&h=800&fit=crop&q=80&auto=format', 10)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccino-vanille', 'Vanille', 'Frappé glacé à la vanille.', 8.000, 'https://images.unsplash.com/photo-1637178035222-a08f2d4dd1a3?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'lait', 'vanille', 'glace pilée', 'chantilly']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccino-fraise', 'Fraise', 'Frappé glacé à la fraise.', 8.000, 'https://images.unsplash.com/photo-1726039468346-2f3e0f1f5b52?w=1080&h=1440&fit=crop&q=80&auto=format', array['Lait', 'fraise', 'glace pilée', 'chantilly']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccino-pistache', 'Pistache', 'Frappé glacé à la pistache.', 8.000, 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=1080&h=1440&fit=crop&q=80&auto=format', array['Lait', 'crème pistache', 'glace pilée', 'chantilly']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccino-caramel', 'Caramel', 'Frappé glacé au caramel.', 8.000, 'https://images.unsplash.com/photo-1633966094251-8e656bc6300d?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'lait', 'caramel', 'glace pilée', 'chantilly']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccino-snickers', 'Snickers', 'Frappé caramel, cacahuètes et chocolat.', 8.000, 'https://images.unsplash.com/photo-1637178035222-a08f2d4dd1a3?w=1080&h=1440&fit=crop&q=80&auto=format', array['Lait', 'caramel', 'cacahuètes', 'chocolat', 'glace pilée']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccino-oreo', 'Oreo', 'Frappé aux biscuits Oreo.', 8.000, 'https://images.unsplash.com/photo-1726039468346-2f3e0f1f5b52?w=1080&h=1440&fit=crop&q=80&auto=format', array['Lait', 'biscuits Oreo', 'glace pilée', 'chantilly']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccino-kinder', 'Kinder', 'Frappé au chocolat au lait Kinder.', 8.500, 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=1080&h=1440&fit=crop&q=80&auto=format', array['Lait', 'chocolat Kinder', 'glace pilée', 'chantilly']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccino-ferrero', 'Ferrero', 'Frappé chocolat-noisette façon Ferrero.', 8.500, 'https://images.unsplash.com/photo-1633966094251-8e656bc6300d?w=1080&h=1440&fit=crop&q=80&auto=format', array['Lait', 'chocolat', 'noisettes', 'glace pilée', 'chantilly']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 11. Soft Drinks (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'soft-drinks', 'Soft Drinks', 'https://images.unsplash.com/photo-1523362628745-0c100150b504?w=800&h=800&fit=crop&q=80&auto=format', 11)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'soft-drinks-eau-1l', 'Eau 1L', 'Eau minérale plate, grande bouteille.', 3.500, 'https://images.unsplash.com/photo-1523362628745-0c100150b504?w=1080&h=1440&fit=crop&q=80&auto=format', array['Eau minérale']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'soft-drinks-eau-0-5l', 'Eau 0.5L', 'Eau minérale plate, petit format.', 2.500, 'https://images.unsplash.com/photo-1616118132534-381148898bb4?w=1080&h=1440&fit=crop&q=80&auto=format', array['Eau minérale']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'soft-drinks-eau-gazeifiee', 'Eau Gazeifiée', 'Eau pétillante bien fraîche.', 3.500, 'https://images.unsplash.com/photo-1616118134296-63970235de49?w=1080&h=1440&fit=crop&q=80&auto=format', array['Eau minérale gazeuse']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'soft-drinks-soda', 'Soda', 'Soda au choix, servi frais.', 5.500, 'https://images.unsplash.com/photo-1554866585-cd94860890b7?w=1080&h=1440&fit=crop&q=80&auto=format', array['Soda']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'soft-drinks-boisson-energetique', 'Boisson énergétique', 'Canette énergisante bien fraîche.', 9.500, 'https://images.unsplash.com/photo-1560689189-65b6ed6228e7?w=1080&h=1440&fit=crop&q=80&auto=format', array['Boisson énergisante']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 12. Fresh Juice (8 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'fresh-juice', 'Fresh Juice', 'https://images.unsplash.com/photo-1623084921164-4a8c5c37a912?w=800&h=800&fit=crop&q=80&auto=format', 12)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'fresh-juice-citron', 'Citron', 'Citronnade pressée minute.', 8.000, 'https://images.unsplash.com/photo-1623084921164-4a8c5c37a912?w=1080&h=1440&fit=crop&q=80&auto=format', array['Citron', 'eau', 'sucre', 'glaçons']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'fresh-juice-orange', 'Orange', 'Orange pressée, rien d''autre.', 9.000, 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=1080&h=1440&fit=crop&q=80&auto=format', array['Oranges fraîches']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'fresh-juice-banane', 'Banane', 'Banane mixée au lait, onctueuse.', 9.500, 'https://images.unsplash.com/photo-1685967836529-b0e8d6938227?w=1080&h=1440&fit=crop&q=80&auto=format', array['Banane', 'lait', 'sucre']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'fresh-juice-pasteque', 'Pastèque', 'Pastèque fraîche mixée.', 8.500, 'https://images.unsplash.com/photo-1502741224143-90386d7f8c82?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pastèque', 'glaçons']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'fresh-juice-fraise', 'Fraise', 'Fraises fraîches mixées.', 8.500, 'https://images.unsplash.com/photo-1610970881699-44a5587cabec?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fraises', 'sucre', 'eau']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'fresh-juice-melon', 'Mélon', 'Melon de saison mixé.', 8.500, 'https://images.unsplash.com/photo-1662130187270-a4d52c700eb6?w=1080&h=1440&fit=crop&q=80&auto=format', array['Melon', 'glaçons']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'fresh-juice-kiwi', 'Kiwi', 'Kiwi frais, acidulé.', 9.000, 'https://images.unsplash.com/photo-1623084921164-4a8c5c37a912?w=1080&h=1440&fit=crop&q=80&auto=format', array['Kiwi', 'sucre', 'eau']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'fresh-juice-ananas', 'Ananas', 'Ananas frais pressé.', 9.000, 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=1080&h=1440&fit=crop&q=80&auto=format', array['Ananas', 'glaçons']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 13. Healthy Juice (3 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'healthy-juice', 'Healthy Juice', 'https://images.unsplash.com/photo-1610970881699-44a5587cabec?w=800&h=800&fit=crop&q=80&auto=format', 13)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'healthy-juice-concombre', 'Concombre', 'Jus vert désaltérant au concombre.', 7.000, 'https://images.unsplash.com/photo-1610970881699-44a5587cabec?w=1080&h=1440&fit=crop&q=80&auto=format', array['Concombre', 'citron', 'menthe']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'healthy-juice-carotte', 'Carotte', 'Jus de carotte pressé, riche en vitamines.', 8.000, 'https://images.unsplash.com/photo-1615478503562-ec2d8aa0e24e?w=1080&h=1440&fit=crop&q=80&auto=format', array['Carotte', 'orange', 'gingembre']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'healthy-juice-body-builder', 'Body Builder', 'Le jus protéiné du sportif.', 10.000, 'https://images.unsplash.com/photo-1623065422902-30a2d299bbe4?w=1080&h=1440&fit=crop&q=80&auto=format', array['Banane', 'lait', 'flocons d''avoine', 'miel', 'fruits secs']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 14. Cocktails (6 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'cocktails', 'Cocktails', 'https://images.unsplash.com/photo-1619604394865-437a9fd6853c?w=800&h=800&fit=crop&q=80&auto=format', 14)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-tunisia', 'Tunisia', 'Cocktail maison aux fruits du pays.', 8.500, 'https://images.unsplash.com/photo-1619604394865-437a9fd6853c?w=1080&h=1440&fit=crop&q=80&auto=format', array['Orange', 'grenadine', 'citron', 'soda']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-poland', 'Poland', 'Mélange fruité et acidulé.', 9.000, 'https://images.unsplash.com/photo-1607446045710-d5a8fd9bc1db?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pomme', 'citron', 'menthe', 'tonic']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-north-korea', 'North Korea', 'Cocktail sombre aux fruits rouges.', 10.000, 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fruits rouges', 'cassis', 'citron', 'soda']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-italy', 'Italy', 'Aux couleurs italiennes, doux-amer.', 11.000, 'https://images.unsplash.com/photo-1662130187270-a4d52c700eb6?w=1080&h=1440&fit=crop&q=80&auto=format', array['Orange sanguine', 'citron', 'tonic', 'basilic']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-brasil', 'Brasil', 'Tropical et rafraîchissant.', 10.500, 'https://images.unsplash.com/photo-1568901839119-631418a3910d?w=1080&h=1440&fit=crop&q=80&auto=format', array['Citron vert', 'sucre de canne', 'fruit de la passion', 'soda']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-bali', 'Bali', 'Cocktail exotique crémeux.', 12.000, 'https://images.unsplash.com/photo-1619604394865-437a9fd6853c?w=1080&h=1440&fit=crop&q=80&auto=format', array['Ananas', 'coco', 'mangue', 'lait de coco']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 15. Summer Vibes (6 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'summer-vibes', 'Summer Vibes', 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=800&h=800&fit=crop&q=80&auto=format', 15)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'summer-vibes-water-melon-sugary', 'Water Melon Sugary', 'Pastèque glacée et sucrée.', 8.000, 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pastèque', 'sucre', 'citron vert', 'glace pilée']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'summer-vibes-tropical-parrot', 'Tropical Parrot', 'Multifruit tropical très coloré.', 9.500, 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=1080&h=1440&fit=crop&q=80&auto=format', array['Ananas', 'mangue', 'fruit de la passion', 'grenadine']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'summer-vibes-blue-curacao', 'Blue Curacao', 'Le bleu emblématique, citronné.', 9.500, 'https://images.unsplash.com/photo-1607446045710-d5a8fd9bc1db?w=1080&h=1440&fit=crop&q=80&auto=format', array['Bleu curaçao (sans alcool)', 'citron', 'soda', 'glace']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'summer-vibes-huawai', 'Huawai', 'Ananas, coco et curaçao bleu.', 9.500, 'https://images.unsplash.com/photo-1619604394865-437a9fd6853c?w=1080&h=1440&fit=crop&q=80&auto=format', array['Ananas', 'lait de coco', 'bleu curaçao', 'glace']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'summer-vibes-red-tulip', 'Red Tulip', 'Fruits rouges et agrumes.', 10.000, 'https://images.unsplash.com/photo-1668533889350-21a05111310b?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fraise', 'framboise', 'orange', 'grenadine']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'summer-vibes-big-berlin', 'Big Berlin', 'Grand format, mélange de fruits rouges.', 12.500, 'https://images.unsplash.com/photo-1662130187270-a4d52c700eb6?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fruits rouges', 'cassis', 'citron', 'soda', 'menthe']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 16. Mojito (12 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'mojito', 'Mojito', 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=800&h=800&fit=crop&q=80&auto=format', 16)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojito-virgine', 'Virgine', 'Le mojito classique, sans alcool.', 8.000, 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=1080&h=1440&fit=crop&q=80&auto=format', array['Citron vert', 'menthe', 'sucre de canne', 'soda', 'glace']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojito-framboise', 'Framboise', 'Mojito parfumé à la framboise.', 8.500, 'https://images.unsplash.com/photo-1668533889350-21a05111310b?w=1080&h=1440&fit=crop&q=80&auto=format', array['Framboise', 'menthe', 'citron vert', 'soda']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojito-orange', 'Orange', 'Mojito à l''orange.', 8.500, 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Orange', 'menthe', 'citron vert', 'soda']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojito-pinacolada', 'Pinacolada', 'Mojito crémeux ananas-coco.', 8.500, 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=1080&h=1440&fit=crop&q=80&auto=format', array['Ananas', 'coco', 'menthe', 'citron vert']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojito-fraise', 'Fraise', 'Mojito à la fraise.', 8.500, 'https://images.unsplash.com/photo-1668533889350-21a05111310b?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fraise', 'menthe', 'citron vert', 'soda']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojito-pasteque', 'Pastèque', 'Mojito à la pastèque, très désaltérant.', 8.500, 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pastèque', 'menthe', 'citron vert', 'soda']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojito-fruits-de-bois', 'Fruits de bois', 'Mojito aux fruits des bois.', 9.000, 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fruits rouges', 'menthe', 'citron vert', 'soda']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojito-cerise', 'Cerise', 'Mojito à la cerise.', 9.000, 'https://images.unsplash.com/photo-1668533889350-21a05111310b?w=1080&h=1440&fit=crop&q=80&auto=format', array['Cerise', 'menthe', 'citron vert', 'soda']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojito-ananas', 'Ananas', 'Mojito à l''ananas.', 9.000, 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Ananas', 'menthe', 'citron vert', 'soda']::text[], 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojito-peche', 'Pêche', 'Mojito à la pêche.', 9.500, 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pêche', 'menthe', 'citron vert', 'soda']::text[], 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojito-big-black', 'Big Black', 'Grand format aux fruits noirs.', 10.000, 'https://images.unsplash.com/photo-1668533889350-21a05111310b?w=1080&h=1440&fit=crop&q=80&auto=format', array['Mûre', 'cassis', 'menthe', 'citron vert', 'soda']::text[], 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojito-big-bleu', 'Big Bleu', 'Grand format bleu curaçao.', 10.000, 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Bleu curaçao', 'menthe', 'citron vert', 'soda']::text[], 11)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 17. Milkshake (8 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'milkshake', 'Milkshake', 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=800&h=800&fit=crop&q=80&auto=format', 17)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshake-vanille', 'Vanille', 'Milkshake vanille, épais et crémeux.', 8.000, 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=1080&h=1440&fit=crop&q=80&auto=format', array['Glace vanille', 'lait', 'chantilly']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshake-fraise', 'Fraise', 'Milkshake à la fraise.', 8.000, 'https://images.unsplash.com/photo-1553787499-6f9133860278?w=1080&h=1440&fit=crop&q=80&auto=format', array['Glace fraise', 'lait', 'fraises', 'chantilly']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshake-pistache', 'Pistache', 'Milkshake à la pistache.', 8.000, 'https://images.unsplash.com/photo-1633966094251-8e656bc6300d?w=1080&h=1440&fit=crop&q=80&auto=format', array['Glace pistache', 'lait', 'pistaches']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshake-caramel', 'Caramel', 'Milkshake au caramel beurre salé.', 9.000, 'https://images.unsplash.com/photo-1568901839119-631418a3910d?w=1080&h=1440&fit=crop&q=80&auto=format', array['Glace vanille', 'caramel', 'lait', 'chantilly']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshake-snickers', 'Snickers', 'Caramel, cacahuètes et chocolat.', 9.000, 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=1080&h=1440&fit=crop&q=80&auto=format', array['Glace', 'caramel', 'cacahuètes', 'chocolat', 'lait']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshake-oreo', 'Oreo', 'Milkshake aux biscuits Oreo.', 9.000, 'https://images.unsplash.com/photo-1553787499-6f9133860278?w=1080&h=1440&fit=crop&q=80&auto=format', array['Glace vanille', 'Oreo', 'lait', 'chantilly']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshake-kinder', 'Kinder', 'Milkshake au chocolat Kinder.', 9.500, 'https://images.unsplash.com/photo-1633966094251-8e656bc6300d?w=1080&h=1440&fit=crop&q=80&auto=format', array['Glace vanille', 'chocolat Kinder', 'lait', 'chantilly']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshake-ferrero', 'Ferrero', 'Chocolat-noisette façon Ferrero.', 9.500, 'https://images.unsplash.com/photo-1568901839119-631418a3910d?w=1080&h=1440&fit=crop&q=80&auto=format', array['Glace', 'chocolat', 'noisettes', 'lait', 'chantilly']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 18. Smoothies (3 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'smoothies', 'Smoothies', 'https://images.unsplash.com/photo-1589733955941-5eeaf752f6dd?w=800&h=800&fit=crop&q=80&auto=format', 18)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-red', 'Red', 'Smoothie rouge aux fruits d''été.', 10.000, 'https://images.unsplash.com/photo-1589733955941-5eeaf752f6dd?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fraise', 'framboise', 'banane', 'yaourt']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-green', 'Green', 'Smoothie vert vitaminé.', 11.000, 'https://images.unsplash.com/photo-1615478503562-ec2d8aa0e24e?w=1080&h=1440&fit=crop&q=80&auto=format', array['Kiwi', 'pomme', 'épinard', 'banane', 'citron']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-white', 'White', 'Smoothie blanc doux et crémeux.', 12.000, 'https://images.unsplash.com/photo-1623065422902-30a2d299bbe4?w=1080&h=1440&fit=crop&q=80&auto=format', array['Banane', 'lait', 'yaourt', 'coco', 'miel']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 19. Jwejem (3 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'jwejem', 'Jwejem', 'https://images.unsplash.com/photo-1697615206035-31406935fd20?w=800&h=800&fit=crop&q=80&auto=format', 19)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jwejem-mini', 'Mini', 'Salade de fruits de saison, petit format.', 11.000, 'https://images.unsplash.com/photo-1697615206035-31406935fd20?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fruits frais de saison', 'yaourt', 'miel']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jwejem-maxi', 'Maxi', 'Grande salade de fruits, à partager.', 13.500, 'https://images.unsplash.com/photo-1657225953401-5f95007fc8e0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fruits frais de saison', 'fruits secs', 'yaourt', 'miel']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jwejem-chocolat', 'Chocolat', 'Fruits frais nappés de chocolat fondu.', 15.000, 'https://images.unsplash.com/photo-1517427294546-5aa121f68e8a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fruits frais', 'chocolat fondu', 'fruits secs', 'chantilly']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 20. Crêpes (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'crepes', 'Crêpes', 'https://images.unsplash.com/photo-1515467837915-15c4777ba46a?w=800&h=800&fit=crop&q=80&auto=format', 20)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-said', 'Said', 'Crêpe maison, garniture simple.', 9.000, 'https://images.unsplash.com/photo-1515467837915-15c4777ba46a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâte à crêpe', 'beurre', 'sucre']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-nutella', 'Nutella', 'Crêpe généreusement nappée de Nutella.', 12.000, 'https://images.unsplash.com/photo-1565087170449-fa23854a6100?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâte à crêpe', 'Nutella']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-nutella-fruits-secs', 'Nutella Fruits secs', 'Nutella et fruits secs concassés.', 14.000, 'https://images.pexels.com/photos/3225499/pexels-photo-3225499.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Pâte à crêpe', 'Nutella', 'amandes', 'noisettes', 'pistaches']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-morjene', 'Morjene', 'Crêpe de la maison, recette signature.', 9.500, 'https://images.pexels.com/photos/6262157/pexels-photo-6262157.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Pâte à crêpe', 'crème', 'sucre glace']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-vip', 'VIP', 'La crêpe d''exception : garnitures multiples et glace.', 18.000, 'https://images.pexels.com/photos/32275020/pexels-photo-32275020.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Pâte à crêpe', 'Nutella', 'crème pistache', 'fruits frais', 'fruits secs', 'glace', 'chantilly']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 21. Gaufres (6 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'gaufres', 'Gaufres', 'https://images.unsplash.com/photo-1721078917681-40f74d16d7b7?w=800&h=800&fit=crop&q=80&auto=format', 21)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-said', 'Said', 'Gaufre nature, sucre glace.', 9.000, 'https://images.unsplash.com/photo-1721078917681-40f74d16d7b7?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâte à gaufre', 'beurre', 'sucre glace']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-nutella', 'Nutella', 'Gaufre nappée de Nutella.', 13.000, 'https://images.unsplash.com/photo-1634215751955-5bdb12db6c0c?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâte à gaufre', 'Nutella']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-nutella-fruits-secs', 'Nutella Fruits secs', 'Nutella et fruits secs.', 15.000, 'https://images.unsplash.com/photo-1562513872-634b8fae6dbe?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâte à gaufre', 'Nutella', 'amandes', 'noisettes', 'pistaches']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-morjene', 'Morjene', 'Gaufre signature de la maison.', 9.500, 'https://images.pexels.com/photos/31823002/pexels-photo-31823002.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Pâte à gaufre', 'crème', 'sucre glace']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-banane', 'Banane', 'Gaufre banane et chocolat.', 11.500, 'https://images.pexels.com/photos/31822989/pexels-photo-31822989.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Pâte à gaufre', 'banane', 'chocolat', 'chantilly']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-vip', 'VIP', 'Gaufre d''exception, garnitures multiples et glace.', 17.000, 'https://images.unsplash.com/photo-1721078917681-40f74d16d7b7?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâte à gaufre', 'Nutella', 'crème pistache', 'fruits frais', 'glace', 'chantilly']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 22. Pancakes (3 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'pancakes', 'Pancakes', 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=800&h=800&fit=crop&q=80&auto=format', 22)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-said', 'Said', 'Pile de pancakes, beurre et sirop.', 9.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâte à pancakes', 'beurre', 'sirop d''érable']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-nutella', 'Nutella', 'Pancakes nappés de Nutella.', 12.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâte à pancakes', 'Nutella']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-banane', 'Banane', 'Pancakes à la banane et au chocolat.', 11.500, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâte à pancakes', 'banane', 'chocolat', 'chantilly']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 23. Crêpes & Gaufres Salées (8 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'crepes-gaufres-salees', 'Crêpes & Gaufres Salées', 'https://images.pexels.com/photos/11094175/pexels-photo-11094175.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=800&h=800', 23)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-gaufres-salees-fromage', 'Fromage', 'Crêpe salée au fromage fondu.', 8.500, 'https://images.pexels.com/photos/11094175/pexels-photo-11094175.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Pâte à crêpe', 'mozzarella', 'fromage fondu']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-gaufres-salees-thon-fromage', 'Thon fromage', 'Thon et fromage fondu, relevé.', 10.500, 'https://images.pexels.com/photos/31822989/pexels-photo-31822989.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Pâte à crêpe', 'thon', 'mozzarella', 'harissa', 'olives']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-gaufres-salees-special', 'Special', 'Garniture complète de la maison.', 12.000, 'https://images.pexels.com/photos/13870876/pexels-photo-13870876.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Pâte à crêpe', 'thon', 'fromage', 'œuf', 'olives', 'harissa']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-gaufres-salees-fourree-poulet', 'Fourrée Poulet', 'Généreusement fourrée au poulet.', 19.000, 'https://images.unsplash.com/photo-1771268494481-cc301a1b7505?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâte à crêpe', 'poulet grillé', 'champignons', 'mozzarella', 'sauce blanche']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-gaufres-salees-fourree-viande-hachee', 'Fourrée Viande Hachée', 'Fourrée à la viande hachée.', 22.000, 'https://images.pexels.com/photos/31823002/pexels-photo-31823002.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Pâte à crêpe', 'viande hachée', 'oignon', 'mozzarella', 'sauce tomate']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-gaufres-salees-4-fromage', '4 Fromage', 'Quatre fromages fondus.', 14.000, 'https://images.unsplash.com/photo-1670843633381-46d78a3fb6a0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâte à crêpe', 'mozzarella', 'gouda', 'emmental', 'fromage fondu']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-gaufres-salees-mexicain', 'Mexicain', 'Version relevée aux légumes grillés.', 17.000, 'https://images.pexels.com/photos/11094175/pexels-photo-11094175.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Pâte à crêpe', 'viande', 'poivrons', 'oignon', 'sauce piquante', 'mozzarella']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-gaufres-salees-americain', 'Américain', 'Garniture riche façon burger.', 19.000, 'https://images.pexels.com/photos/31822989/pexels-photo-31822989.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Pâte à crêpe', 'steak haché', 'cheddar', 'oignon', 'sauce burger', 'frites']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 24. Omelettes (3 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'omelettes', 'Omelettes', 'https://images.unsplash.com/photo-1510693206972-df098062cb71?w=800&h=800&fit=crop&q=80&auto=format', 24)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'omelettes-fromage', 'Fromage', 'Omelette baveuse au fromage fondu.', 8.500, 'https://images.unsplash.com/photo-1510693206972-df098062cb71?w=1080&h=1440&fit=crop&q=80&auto=format', array['Œufs', 'mozzarella', 'beurre', 'persil']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'omelettes-thon-fromage', 'Thon Fromage', 'Omelette thon et fromage.', 10.000, 'https://images.pexels.com/photos/27442281/pexels-photo-27442281.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Œufs', 'thon', 'fromage', 'persil']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'omelettes-jambon-champignon', 'Jambon Champignon', 'Omelette forestière.', 9.500, 'https://images.unsplash.com/photo-1677137261161-0095c10418ef?w=1080&h=1440&fit=crop&q=80&auto=format', array['Œufs', 'dinde/jambon', 'champignons', 'fromage']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 25. Burger (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'burger', 'Burger', 'https://images.unsplash.com/photo-1594212699903-ec8a3eca50f5?w=800&h=800&fit=crop&q=80&auto=format', 25)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'burger-meat', 'Meat', 'Steak haché maison, cheddar et crudités.', 17.000, 'https://images.unsplash.com/photo-1594212699903-ec8a3eca50f5?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pain burger', 'steak haché', 'cheddar', 'salade', 'tomate', 'oignon', 'sauce', 'frites']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'burger-double-meat', 'Double Meat', 'Deux steaks, double cheddar.', 20.000, 'https://images.unsplash.com/photo-1607013251379-e6eecfffe234?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pain burger', '2 steaks hachés', 'double cheddar', 'crudités', 'sauce', 'frites']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'burger-crispy', 'Crispy', 'Poulet pané croustillant.', 15.000, 'https://images.unsplash.com/photo-1703219342329-fce8488cf443?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pain burger', 'poulet pané', 'cheddar', 'salade', 'sauce', 'frites']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'burger-double-crispy', 'Double Crispy', 'Double poulet pané.', 17.000, 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pain burger', '2 filets panés', 'cheddar', 'salade', 'sauce', 'frites']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'burger-happy-meal', 'Happy Meal', 'Le grand plateau à partager.', 60.000, 'https://images.unsplash.com/photo-1594212699903-ec8a3eca50f5?w=1080&h=1440&fit=crop&q=80&auto=format', array['Assortiment de burgers', 'frites', 'nuggets', 'boissons', 'sauces']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 26. Tacos (2 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'tacos', 'Tacos', 'https://images.unsplash.com/photo-1552332386-f8dd00dc2f85?w=800&h=800&fit=crop&q=80&auto=format', 26)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'tacos-poulet-champignons', 'Poulet Champignons', 'Tacos poulet, champignons et sauce fromagère.', 13.000, 'https://images.unsplash.com/photo-1552332386-f8dd00dc2f85?w=1080&h=1440&fit=crop&q=80&auto=format', array['Galette', 'poulet', 'champignons', 'sauce fromagère', 'frites', 'crudités']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'tacos-viande-hachee', 'Viande Hachée', 'Tacos à la viande hachée.', 15.000, 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=1080&h=1440&fit=crop&q=80&auto=format', array['Galette', 'viande hachée', 'sauce fromagère', 'frites', 'crudités']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 27. Menu Kids (3 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'menu-kids', 'Menu Kids', 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=800&h=800&fit=crop&q=80&auto=format', 27)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'menu-kids-nuggets-6-pieces', 'Nuggets (6 pièces)', 'Six nuggets de poulet et leur sauce.', 9.500, 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=1080&h=1440&fit=crop&q=80&auto=format', array['Poulet pané', 'sauce au choix', 'frites']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'menu-kids-cordon-bleu', 'Cordon Bleu', 'Cordon bleu doré, portion enfant.', 11.000, 'https://images.unsplash.com/photo-1541592106381-b31e9677c0e5?w=1080&h=1440&fit=crop&q=80&auto=format', array['Escalope', 'fromage', 'jambon', 'chapelure', 'frites']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'menu-kids-frites', 'Frites', 'Portion de frites maison.', 7.000, 'https://images.unsplash.com/photo-1703219342329-fce8488cf443?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pommes de terre', 'huile', 'sel']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 28. Les Salades (4 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'les-salades', 'Les Salades', 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=800&h=800&fit=crop&q=80&auto=format', 28)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-salades-mechouia', 'Mechouia', 'Purée de légumes grillés, spécialité tunisienne.', 7.500, 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=1080&h=1440&fit=crop&q=80&auto=format', array['Poivrons grillés', 'tomates grillées', 'ail', 'huile d''olive', 'thon', 'œuf', 'olives']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-salades-tunisienne', 'Tunisienne', 'Crudités coupées en petits dés.', 9.000, 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate', 'concombre', 'oignon', 'poivron', 'olives', 'huile d''olive', 'citron']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-salades-cesar', 'César', 'César au poulet grillé et parmesan.', 15.000, 'https://images.unsplash.com/photo-1670843633381-46d78a3fb6a0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Laitue romaine', 'poulet grillé', 'parmesan', 'croûtons', 'sauce César']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-salades-fruits-de-mer', 'Fruits de mer', 'Salade marine fraîche.', 18.000, 'https://images.unsplash.com/photo-1611599537845-1c7aca0091c0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Crevettes', 'calamars', 'moules', 'citron', 'huile d''olive', 'herbes']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 29. Les Entrées Chaudes (3 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'les-entrees-chaudes', 'Les Entrées Chaudes', 'https://images.unsplash.com/photo-1645676456446-79c5a8aa9451?w=800&h=800&fit=crop&q=80&auto=format', 29)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-entrees-chaudes-brik-au-thon', 'Brik au thon', 'Feuille de brik croustillante, œuf coulant.', 7.000, 'https://images.unsplash.com/photo-1645676456446-79c5a8aa9451?w=1080&h=1440&fit=crop&q=80&auto=format', array['Feuille de brik', 'thon', 'œuf', 'persil', 'câpres', 'pomme de terre']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-entrees-chaudes-brik-thon-fromage', 'Brik thon fromage', 'Brik au thon et fromage fondu.', 9.000, 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=1080&h=1440&fit=crop&q=80&auto=format', array['Feuille de brik', 'thon', 'fromage', 'œuf', 'persil']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-entrees-chaudes-brik-chevrette', 'Brik chevrette', 'Brik garnie de petites crevettes.', 10.000, 'https://images.unsplash.com/photo-1670843633381-46d78a3fb6a0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Feuille de brik', 'chevrettes', 'fromage', 'œuf', 'persil']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 30. Nos Délices de Volaille (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'nos-delices-de-volaille', 'Nos Délices de Volaille', 'https://images.unsplash.com/photo-1598103442097-8b74394b95c6?w=800&h=800&fit=crop&q=80&auto=format', 30)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'nos-delices-de-volaill-escalope-grillee', 'Escalope grillée', 'Escalope de poulet grillée, garniture au choix.', 17.000, 'https://images.unsplash.com/photo-1598103442097-8b74394b95c6?w=1080&h=1440&fit=crop&q=80&auto=format', array['Escalope', 'huile d''olive', 'ail', 'herbes', 'garniture']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'nos-delices-de-volaill-escalope-panee', 'Escalope Panée', 'Escalope panée croustillante.', 18.000, 'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Escalope', 'farine', 'œuf', 'chapelure', 'frites']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'nos-delices-de-volaill-cordon-bleu', 'Cordon Bleu', 'Escalope roulée fromage et jambon, panée.', 16.000, 'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?w=1080&h=1440&fit=crop&q=80&auto=format', array['Escalope', 'fromage', 'dinde/jambon', 'chapelure', 'garniture']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'nos-delices-de-volaill-emince-de-poulet-aux-champignons', 'Émincé de poulet aux champignons', 'Émincé mijoté dans une sauce crémeuse.', 19.000, 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=1080&h=1440&fit=crop&q=80&auto=format', array['Poulet', 'champignons', 'crème', 'ail', 'persil', 'garniture']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'nos-delices-de-volaill-mazza-de-poulet', 'Mazza de poulet', 'Grand plateau de poulet à partager.', 45.000, 'https://images.unsplash.com/photo-1598103442097-8b74394b95c6?w=1080&h=1440&fit=crop&q=80&auto=format', array['Assortiment de volaille grillée et panée', 'garnitures', 'sauces']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 31. Les Pâtes (6 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'les-pates', 'Les Pâtes', 'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=800&h=800&fit=crop&q=80&auto=format', 31)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-penne-puttanesca', 'Penne puttanesca', 'Sauce tomate relevée, olives et câpres.', 16.000, 'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=1080&h=1440&fit=crop&q=80&auto=format', array['Penne', 'tomate', 'olives noires', 'câpres', 'ail', 'piment']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-spaghetti-bolognaise', 'Spaghetti bolognaise', 'Sauce à la viande mijotée.', 18.000, 'https://images.unsplash.com/photo-1612152328178-4a6c83d96429?w=1080&h=1440&fit=crop&q=80&auto=format', array['Spaghetti', 'viande hachée', 'tomate', 'oignon', 'carotte', 'parmesan']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-spaghetti-fruits-de-mer', 'Spaghetti fruits de mer', 'Spaghetti aux fruits de mer.', 28.000, 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Spaghetti', 'crevettes', 'calamars', 'moules', 'ail', 'tomate', 'persil']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-tagliatelle-poulet', 'Tagliatelle poulet', 'Tagliatelles crémeuses au poulet.', 22.000, 'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tagliatelles', 'poulet', 'crème', 'champignons', 'parmesan']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-tagliatelle-4-fromages', 'Tagliatelle 4 fromages', 'Sauce fondante aux quatre fromages.', 25.000, 'https://images.unsplash.com/photo-1612152328178-4a6c83d96429?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tagliatelles', 'crème', 'mozzarella', 'parmesan', 'gorgonzola', 'emmental']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-lasagne-viande-hachee', 'Lasagne viande hachée', 'Lasagnes gratinées à la viande.', 22.000, 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâtes à lasagne', 'viande hachée', 'sauce tomate', 'béchamel', 'mozzarella']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 32. Plats Variés (6 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'plats-varies', 'Plats Variés', 'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?w=800&h=800&fit=crop&q=80&auto=format', 32)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-varies-couscous-royal-poisson', 'Couscous Royal (poisson)', 'Couscous au poisson et légumes, à la tunisienne.', 30.000, 'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?w=1080&h=1440&fit=crop&q=80&auto=format', array['Semoule', 'poisson', 'carotte', 'courgette', 'pois chiches', 'bouillon épicé']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-varies-paella', 'Paella', 'Riz safrané aux fruits de mer.', 27.000, 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Riz', 'safran', 'crevettes', 'calamars', 'moules', 'poivrons', 'petits pois']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-varies-risotto-poulet', 'Risotto poulet', 'Risotto crémeux au poulet et parmesan.', 23.000, 'https://images.unsplash.com/photo-1476124369491-e7addf5db371?w=1080&h=1440&fit=crop&q=80&auto=format', array['Riz arborio', 'poulet', 'bouillon', 'crème', 'parmesan', 'oignon']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-varies-ojja-escalope', 'Ojja escalope', 'Œufs pochés dans une sauce tomate relevée.', 20.000, 'https://images.unsplash.com/photo-1590412200988-a436970781fa?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate', 'poivron', 'harissa', 'ail', 'escalope', 'œufs', 'huile d''olive']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-varies-ojja-merguez', 'Ojja merguez', 'Ojja à la merguez, bien relevée.', 21.000, 'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate', 'poivron', 'harissa', 'merguez', 'œufs', 'ail']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-varies-ojja-fruits-de-mer', 'Ojja fruits de mer', 'Ojja version marine.', 25.000, 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate', 'poivron', 'harissa', 'crevettes', 'calamars', 'moules', 'œufs']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 33. Nos Viandes Rouges (4 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'nos-viandes-rouges', 'Nos Viandes Rouges', 'https://images.unsplash.com/photo-1544025162-d76694265947?w=800&h=800&fit=crop&q=80&auto=format', 33)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'nos-viandes-rouges-filet-de-buf', 'Filet de bœuf', 'Pièce tendre grillée, cuisson au choix.', 34.000, 'https://images.unsplash.com/photo-1544025162-d76694265947?w=1080&h=1440&fit=crop&q=80&auto=format', array['Filet de bœuf', 'beurre', 'sel', 'poivre', 'garniture']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'nos-viandes-rouges-cotelette-d-agneau', 'Côtelette d''agneau', 'Côtelettes grillées, goût prononcé.', 28.000, 'https://images.unsplash.com/photo-1603360946369-dc9bb6258143?w=1080&h=1440&fit=crop&q=80&auto=format', array['Côtelettes d''agneau', 'ail', 'romarin', 'huile d''olive']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'nos-viandes-rouges-grillade-mixte', 'Grillade mixte', 'Assortiment de viandes grillées.', 32.000, 'https://images.unsplash.com/photo-1594212699903-ec8a3eca50f5?w=1080&h=1440&fit=crop&q=80&auto=format', array['Escalope', 'merguez', 'côtelette', 'kefta', 'garniture']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'nos-viandes-rouges-work-asiatique', 'Work asiatique', 'Wok de nouilles sautées et viande, sauce asiatique.', 36.000, 'https://images.unsplash.com/photo-1626804475297-41608ea09aeb?w=1080&h=1440&fit=crop&q=80&auto=format', array['Nouilles', 'viande', 'légumes croquants', 'sauce soja', 'sésame', 'gingembre']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 34. Les Poissons (4 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'les-poissons', 'Les Poissons', 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=800&h=800&fit=crop&q=80&auto=format', 34)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-daurade-grillee', 'Daurade grillée', 'Daurade entière grillée, citron et huile d''olive.', 20.000, 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=1080&h=1440&fit=crop&q=80&auto=format', array['Daurade', 'huile d''olive', 'citron', 'ail', 'persil', 'garniture']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-loup-grille', 'Loup grillé', 'Loup de mer grillé à la plancha.', 22.000, 'https://images.unsplash.com/photo-1611599537845-1c7aca0091c0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Loup de mer', 'huile d''olive', 'citron', 'herbes', 'garniture']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-crevettes-panees', 'Crevettes panées', 'Crevettes panées croustillantes.', 30.000, 'https://images.unsplash.com/photo-1652952561151-97e82f26c336?w=1080&h=1440&fit=crop&q=80&auto=format', array['Crevettes', 'farine', 'œuf', 'chapelure', 'sauce tartare', 'citron']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-symphonie-de-pecheur-2-pers', 'Symphonie de pêcheur (2 pers.)', 'Grand plateau de la mer à partager.', 90.000, 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Poissons grillés', 'crevettes', 'calamars', 'moules', 'garnitures', 'sauces']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 35. Chicha (6 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'chicha', 'Chicha', 'https://images.unsplash.com/photo-1635547821500-77542481940c?w=800&h=800&fit=crop&q=80&auto=format', 35)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'chicha-menthe', 'Menthe', 'Tabac à la menthe, frais et léger.', 17.000, 'https://images.unsplash.com/photo-1635547821500-77542481940c?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tabac aromatisé menthe', 'charbon naturel']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'chicha-pomme', 'Pomme', 'Le parfum classique à la double pomme.', 17.000, 'https://images.unsplash.com/photo-1574238752695-675b86d49267?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tabac aromatisé pomme', 'charbon naturel']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'chicha-love', 'Love', 'Mélange fruité de la maison.', 20.000, 'https://images.unsplash.com/photo-1685003227041-49af807c0113?w=1080&h=1440&fit=crop&q=80&auto=format', array['Mélange de tabacs fruités', 'charbon naturel']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'chicha-chickmoney', 'Chickmoney', 'Mélange signature, très parfumé.', 20.000, 'https://images.unsplash.com/photo-1633194454925-4741c7104a1e?w=1080&h=1440&fit=crop&q=80&auto=format', array['Mélange de tabacs', 'charbon naturel']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'chicha-quasar', 'Quasar', 'Préparation premium, fumée dense.', 25.000, 'https://images.unsplash.com/photo-1630175772812-3368aad7982d?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tabac premium', 'charbon naturel', 'gestion Kaloud']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'chicha-glacon', 'Glaçon', 'Servie sur glace, fumée très fraîche.', 20.000, 'https://images.unsplash.com/photo-1635547821500-77542481940c?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tabac aromatisé', 'glaçons', 'charbon naturel']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  raise notice 'Menu The Mask importé.';
end $$;

-- ============================================================
-- Vérification
-- ============================================================
--   select c.name, count(p.id) as produits
--     from categories c
--     left join products p on p.category_id = c.id
--    where c.restaurant_id = (select id from restaurants where slug = 'the-mask')
--    group by c.name, c.sort_order order by c.sort_order;
--   -- attendu : 35 lignes, 181 produits au total
-- ============================================================
