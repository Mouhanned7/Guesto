-- ============================================================
-- MONTRÉAL : menu complet (23 catégories, 147 produits)
-- ------------------------------------------------------------
-- PRÉREQUIS — créer d'abord le COMPTE du restaurant :
--   /superadmin/restaurants → « + Nouveau compte restaurant »
--   Nom : Montréal   ·   Slug attendu par ce script : montreal
--
-- Ce script n'écrit QUE le menu (catégories + produits) et il est
-- IDEMPOTENT : relancé, il met à jour au lieu de dupliquer.
--
-- PHOTOS — toutes VÉRIFIÉES VISUELLEMENT, aucune URL écrite au jugé :
--   · 74 reprises du stock déjà contrôlé pour Le Canari ;
--   · 58 nouvelles, examinées sur planches de contact avant d'entrer ici.
--     Quatre ont été rejetées et remplacées en cours de route : deux floues,
--     une photo amateur, et deux galettes garnies de lardons — inacceptables
--     sur une carte tunisienne.
--   · produits   : format téléphone 1080×1440 (portrait) ;
--   · catégories : 800×800, sujet général, sans logo ni texte.
--
-- Un même visuel peut servir plusieurs articles d'une même famille (les six
-- citronnades, les trois coupes de glace) : mieux vaut une photo juste et
-- partagée qu'une photo fausse et unique.
--
-- DESCRIPTIONS ET INGRÉDIENTS : repris de la carte quand elle les donne,
-- écrits d'après l'intitulé sinon. À FAIRE VALIDER PAR LE CHEF avant
-- publication — les allergènes en particulier.
-- ============================================================

do $$
declare
  v_resto uuid;
  v_cat   uuid;
begin
  select id into v_resto from restaurants where slug = 'montreal';
  if v_resto is null then
    raise exception 'Restaurant « montreal » introuvable — créez d''abord le compte depuis /superadmin/restaurants.';
  end if;

  -- ---- 1. Petit Déjeuner (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'petit-dejeuner', 'Petit Déjeuner', 'https://images.pexels.com/photos/8675532/pexels-photo-8675532.jpeg?auto=compress&cs=tinysrgb&w=800&h=800&fit=crop', 1)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-classic', 'Classic', 'boisson chaude au choix + jus frais + cake maison + eau 0,5L', 12.500, 'https://images.pexels.com/photos/8675532/pexels-photo-8675532.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['boisson chaude au choix', 'jus frais', 'cake maison', 'eau 0,5L']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-healthy', 'Healthy', 'boisson chaude au choix + jus frais + cake maison + pain de mie + œuf + yaourt aux granolas + figue sèche (chriha) + ricotta + beurre d''arachide + salade + fruits de saison + eau 0,5L', 24.000, 'https://images.pexels.com/photos/4109506/pexels-photo-4109506.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['boisson chaude au choix', 'jus frais', 'cake maison', 'pain de mie', 'œuf', 'yaourt aux granolas', 'figue sèche (chriha)', 'ricotta', 'beurre d''arachide', 'salade', 'fruits de saison', 'eau 0,5L']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-diamond', 'Diamond', 'boisson chaude au choix + jus frais + cake maison + beurre + confiture + chocolat + omelette nature + fromages et charcuteries + pain + fruits de saison + eau 0,5L', 26.000, 'https://images.pexels.com/photos/35663504/pexels-photo-35663504.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['boisson chaude au choix', 'jus frais', 'cake maison', 'beurre', 'confiture', 'chocolat', 'omelette nature', 'fromages et charcuteries', 'pain', 'fruits de saison', 'eau 0,5L']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-tunisian', 'Tunisian', 'boisson chaude au choix + jus frais + cake maison + ojja aux merguez + salade méchouia + mlawi + beurre + chamia + ricotta + bsissa + huile d''olive + pain + dattes + eau 0,5L', 29.000, 'https://images.pexels.com/photos/36644363/pexels-photo-36644363.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['boisson chaude au choix', 'jus frais', 'cake maison', 'ojja aux merguez', 'salade méchouia', 'mlawi', 'beurre', 'chamia', 'ricotta', 'bsissa', 'huile d''olive', 'pain']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-montreal-2-personnes', 'Montréal (2 personnes)', '2 boissons chaudes au choix + 2 jus frais + 2 cakes maison + mini crêpe + fondant au chocolat + 2 croissants + omelette nature + fromages et charcuteries + 2 yaourts + beurre + chocolat + kinder + spéculoos + confiture + pain + fruits de saison + eau 1L', 46.000, 'https://images.pexels.com/photos/36578614/pexels-photo-36578614.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['2 boissons chaudes au choix', '2 jus frais', '2 cakes maison', 'mini crêpe', 'fondant au chocolat', '2 croissants', 'omelette nature', 'fromages et charcuteries', '2 yaourts', 'beurre', 'chocolat', 'kinder']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 2. Cafés (10 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'cafes', 'Cafés', 'https://images.unsplash.com/photo-1510591509098-f4fdc6d0ff04?w=800&h=800&fit=crop&q=80&auto=format', 2)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cafes-express', 'Express', 'Un ristretto serré, tiré court — le réveil tunisien par excellence.', 4.000, 'https://images.unsplash.com/photo-1510591509098-f4fdc6d0ff04?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cafes-cafe-americain', 'Café Américain', 'Un espresso allongé à l''eau chaude : même caractère, plus long à savourer.', 4.500, 'https://images.pexels.com/photos/7855562/pexels-photo-7855562.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cafes-cafe-capucin', 'Café Capucin', 'L''espresso coiffé d''un nuage de lait, dans son petit verre.', 4.500, 'https://images.unsplash.com/photo-1647670869056-858f74e5403a?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cafes-cafe-creme', 'Café Crème', 'Espresso et lait crémeux, l''équilibre de tous les jours.', 5.000, 'https://images.unsplash.com/photo-1529892485617-25f63cd7b1e9?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cafes-cafe-special-nestle', 'Café Spécial Nestlé', 'Café gourmand préparé au chocolat au lait.', 5.000, 'https://images.unsplash.com/photo-1618576230663-9714aecfb99a?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cafes-cafe-creme-nestle', 'Café Crème Nestlé', 'Café crème préparé au chocolat au lait, plus doux, plus rond.', 6.000, 'https://images.unsplash.com/photo-1529892485617-25f63cd7b1e9?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cafes-cappuccino', 'Cappuccino', 'Un tiers d''espresso, un tiers de lait, un tiers de mousse.', 8.000, 'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cafes-cappuccino-a-la-chantilly', 'Cappuccino à la Chantilly', 'Le cappuccino, coiffé d''une chantilly montée maison.', 9.000, 'https://images.pexels.com/photos/20066400/pexels-photo-20066400.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cafes-cafe-glace-iced-coffee', 'Café Glacé (Iced coffee)', 'Nutella / Caramel / Spéculoos', 12.500, 'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cafes-cafe-montreal', 'Café Montréal', 'café au choix + fondant au chocolat + une boule de glace', 13.500, 'https://images.unsplash.com/photo-1719953107038-da34352e407e?w=1080&h=1440&fit=crop&q=80&auto=format', array['café au choix', 'fondant au chocolat', 'une boule de glace']::text[], 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 3. Boissons Chaudes (8 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'boissons-chaudes', 'Boissons Chaudes', 'https://images.unsplash.com/photo-1542990253-0d0f5be5f0ed?w=800&h=800&fit=crop&q=80&auto=format', 3)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-chocolat-au-lait', 'Chocolat au Lait', 'Chocolat chaud au lait, doux et réconfortant.', 5.000, 'https://images.unsplash.com/photo-1542990253-0d0f5be5f0ed?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-chocolat-chaud', 'Chocolat Chaud', 'Chocolat fondu dans du lait chaud, épais comme il faut.', 8.000, 'https://images.unsplash.com/photo-1542990253-0d0f5be5f0ed?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-chocolat-chaud-creme-chantilly', 'Chocolat Chaud Crème Chantilly', 'Le chocolat chaud, sous un dôme de chantilly.', 9.500, 'https://images.pexels.com/photos/14761085/pexels-photo-14761085.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-chocolat-chaud-speculoos', 'Chocolat Chaud Spéculoos', 'Chocolat chaud parfumé au spéculoos, biscuité jusqu''au bout.', 12.500, 'https://images.unsplash.com/photo-1633966094251-8e656bc6300d?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-frappuccino-caramel', 'Frappuccino Caramel', 'Frappuccino Caramel — servi comme à la maison.', 11.000, 'https://images.unsplash.com/photo-1637178035222-a08f2d4dd1a3?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-frappuccino-chocolat-au-choix', 'Frappuccino Chocolat au Choix', 'Nutella / Oreo / Kinder / Spéculoos', 13.500, 'https://images.unsplash.com/photo-1726039468346-2f3e0f1f5b52?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-milkshake-vanille', 'Milkshake Vanille', 'Milkshake Vanille — servi comme à la maison.', 11.000, 'https://images.unsplash.com/photo-1568901839119-631418a3910d?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-milkshake-chocolat-au-choix', 'Milkshake Chocolat au choix', 'Nutella / Oreo / Kinder / Spéculoos', 13.500, 'https://images.unsplash.com/photo-1553787499-6f9133860278?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 4. Thé (6 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'the', 'Thé', 'https://images.unsplash.com/photo-1591299089616-c9604047b1a6?w=800&h=800&fit=crop&q=80&auto=format', 4)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'the-the-a-la-menthe', 'Thé à la Menthe', 'Thé vert et menthe fraîche, servi brûlant dans son verre.', 3.000, 'https://images.unsplash.com/photo-1591299089616-c9604047b1a6?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'the-the-infusion', 'Thé Infusion', 'Infusion de plantes, sans théine — pour finir la soirée en douceur.', 3.500, 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'the-verveine-infusion', 'Verveine Infusion', 'Verveine en infusion : légère, digestive, apaisante.', 3.500, 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'the-the-aux-amandes', 'Thé aux Amandes', 'Thé vert à la menthe et amandes grillées, à la tunisienne.', 7.000, 'https://images.unsplash.com/photo-1571756681237-bec114be6320?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'the-the-aux-pignons', 'Thé aux Pignons', 'Thé vert garni de pignons de pin — le thé des grandes occasions.', 12.000, 'https://images.pexels.com/photos/10805330/pexels-photo-10805330.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array[]::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'the-the-baklawa', 'Thé Baklawa', 'Thé et fruits secs façon baklawa, sucré et parfumé.', 13.500, 'https://images.unsplash.com/photo-1608133988679-554453a5a3cc?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 5. Boissons Fraîches (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'boissons-fraiches', 'Boissons Fraîches', 'https://images.unsplash.com/photo-1616118132534-381148898bb4?w=800&h=800&fit=crop&q=80&auto=format', 5)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-fraiches-eau-0-5l', 'Eau 0.5L', 'Eau minérale, petite bouteille.', 2.000, 'https://images.unsplash.com/photo-1616118132534-381148898bb4?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-fraiches-eau-1l', 'Eau 1L', 'Eau minérale, format partage.', 3.500, 'https://images.unsplash.com/photo-1523362628745-0c100150b504?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-fraiches-eau-gazeifiee', 'Eau Gazéifiée', 'Eau pétillante, fraîche.', 4.000, 'https://images.unsplash.com/photo-1616118134296-63970235de49?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-fraiches-soda', 'Soda', 'Boisson gazeuse au choix, bien fraîche.', 4.500, 'https://images.unsplash.com/photo-1554866585-cd94860890b7?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-fraiches-boisson-energetique', 'Boisson Énergétique', 'Canette énergisante, servie glacée.', 11.500, 'https://images.unsplash.com/photo-1560689189-65b6ed6228e7?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 6. Jus frais (14 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'jus-frais', 'Jus frais', 'https://images.unsplash.com/photo-1623084921164-4a8c5c37a912?w=800&h=800&fit=crop&q=80&auto=format', 6)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-citronnade', 'Citronnade', 'Citrons pressés du jour, à peine sucrés.', 7.000, 'https://images.unsplash.com/photo-1623084921164-4a8c5c37a912?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-citronnade-a-la-menthe', 'Citronnade à la menthe', 'La citronnade maison, relevée de menthe fraîche.', 7.500, 'https://images.unsplash.com/photo-1623084921164-4a8c5c37a912?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-citronnade-glacee', 'Citronnade glacée', 'Citronnade servie sur glace pilée.', 8.500, 'https://images.unsplash.com/photo-1623084921164-4a8c5c37a912?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-citronnade-aux-amandes', 'Citronnade aux amandes', 'Citronnade et lait d''amande : la version crémeuse.', 9.000, 'https://images.pexels.com/photos/4187716/pexels-photo-4187716.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-jus-d-orange', 'Jus d''Orange', 'Oranges pressées à la commande, rien d''autre.', 9.000, 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-jus-de-fraise', 'Jus de Fraise', 'Fraises fraîches mixées, sans arôme ajouté.', 9.000, 'https://images.unsplash.com/photo-1502741224143-90386d7f8c82?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-jus-de-peche', 'Jus de Pêche', 'Pêches de saison mixées à la commande.', 9.000, 'https://images.pexels.com/photos/10526110/pexels-photo-10526110.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-jus-de-banane', 'Jus de Banane', 'Bananes et lait, onctueux.', 9.500, 'https://images.unsplash.com/photo-1685967836529-b0e8d6938227?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-jus-de-kiwi', 'Jus de Kiwi', 'Kiwis frais mixés, acidulé et vif.', 9.500, 'https://images.unsplash.com/photo-1610970881699-44a5587cabec?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-jus-d-ananas', 'Jus d''Ananas', 'Ananas frais pressé, tropical.', 9.500, 'https://images.pexels.com/photos/5817623/pexels-photo-5817623.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-duo-citron-fraise', 'Duo Citron + Fraise', 'Duo citron et fraise, l''acidité et le fruit.', 10.000, 'https://images.unsplash.com/photo-1502741224143-90386d7f8c82?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-duo-banane-fraise', 'Duo Banane + Fraise', 'Duo banane et fraise, doux et crémeux.', 12.000, 'https://images.unsplash.com/photo-1589733955941-5eeaf752f6dd?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 11)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-duo-banane-kiwi', 'Duo Banane + Kiwi', 'Duo banane et kiwi, sucré et acidulé.', 12.000, 'https://images.unsplash.com/photo-1610970881699-44a5587cabec?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 12)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'jus-frais-duo-au-choix', 'Duo Au choix', 'Deux fruits de votre choix, mixés à la commande.', 12.000, 'https://images.unsplash.com/photo-1662130187270-a4d52c700eb6?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 13)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 7. Cocktails (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'cocktails', 'Cocktails', 'https://images.unsplash.com/photo-1607446045710-d5a8fd9bc1db?w=800&h=800&fit=crop&q=80&auto=format', 7)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-pina-colada', 'Pina Colada', 'noix de coco + ananas', 13.500, 'https://images.unsplash.com/photo-1607446045710-d5a8fd9bc1db?w=1080&h=1440&fit=crop&q=80&auto=format', array['noix de coco', 'ananas']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-cold-green', 'Cold Green', 'kiwi + fraise + banane', 13.500, 'https://images.unsplash.com/photo-1610970881699-44a5587cabec?w=1080&h=1440&fit=crop&q=80&auto=format', array['kiwi', 'fraise', 'banane']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-exotique-detox', 'Exotique Detox', 'ananas + kiwi + menthe + miel (optionnel)', 15.500, 'https://images.pexels.com/photos/10003793/pexels-photo-10003793.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['ananas', 'kiwi', 'menthe', 'miel (optionnel)']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-montreal', 'Montréal', 'banane + dattes + fruits secs', 17.000, 'https://images.unsplash.com/photo-1685967836529-b0e8d6938227?w=1080&h=1440&fit=crop&q=80&auto=format', array['banane', 'dattes', 'fruits secs']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-jwejem', 'Jwejem', 'fruits + fruits secs + yaourt + crème chantilly', 19.000, 'https://images.unsplash.com/photo-1697615206035-31406935fd20?w=1080&h=1440&fit=crop&q=80&auto=format', array['fruits', 'fruits secs', 'yaourt', 'crème chantilly']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 8. Mojitos (6 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'mojitos', 'Mojitos', 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=800&h=800&fit=crop&q=80&auto=format', 8)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-virgin', 'Virgin', 'Menthe fraîche, citron vert et sucre de canne, sans alcool.', 9.500, 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-bleu-curacao', 'Bleu Curaçao', 'Mojito au curaçao bleu, sans alcool.', 12.500, 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-fraise-ou-fruits-rouges', 'Fraise ou Fruits rouges', 'Mojito fraise ou fruits rouges, au choix.', 12.500, 'https://images.unsplash.com/photo-1668533889350-21a05111310b?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-exotique', 'Exotique', 'kiwi + ananas + fruits de passion', 12.500, 'https://images.unsplash.com/photo-1619604394865-437a9fd6853c?w=1080&h=1440&fit=crop&q=80&auto=format', array['kiwi', 'ananas', 'fruits de passion']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-pina-colada', 'Pina Colada', 'Pina Colada — servi comme à la maison.', 13.000, 'https://images.unsplash.com/photo-1607446045710-d5a8fd9bc1db?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-energetique-shark', 'Énergétique (Shark)', 'Mojito monté à la boisson énergisante.', 18.500, 'https://images.unsplash.com/photo-1560689189-65b6ed6228e7?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 9. Smoothies (4 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'smoothies', 'Smoothies', 'https://images.unsplash.com/photo-1662130187270-a4d52c700eb6?w=800&h=800&fit=crop&q=80&auto=format', 9)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-pina-colada', 'Pina Colada', 'ananas + noix de coco + yaourt', 14.000, 'https://images.unsplash.com/photo-1662130187270-a4d52c700eb6?w=1080&h=1440&fit=crop&q=80&auto=format', array['ananas', 'noix de coco', 'yaourt']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-the-green', 'The Green', 'kiwi + noix de coco + yaourt', 14.000, 'https://images.unsplash.com/photo-1610970881699-44a5587cabec?w=1080&h=1440&fit=crop&q=80&auto=format', array['kiwi', 'noix de coco', 'yaourt']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-golden-bee', 'Golden Bee', 'fraise + fruits rouges + menthe + yaourt', 14.000, 'https://images.unsplash.com/photo-1589733955941-5eeaf752f6dd?w=1080&h=1440&fit=crop&q=80&auto=format', array['fraise', 'fruits rouges', 'menthe', 'yaourt']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-tropical', 'Tropical', 'banane + mangue + citron + yaourt', 14.000, 'https://images.unsplash.com/photo-1623065422902-30a2d299bbe4?w=1080&h=1440&fit=crop&q=80&auto=format', array['banane', 'mangue', 'citron', 'yaourt']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 10. Crêpes Salées (8 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'crepes-salees', 'Crêpes Salées', 'https://images.pexels.com/photos/11094175/pexels-photo-11094175.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=800&h=800', 10)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-salees-crepe-regina', 'Crêpe Regina', 'jambon + fromage + champignons + harissa', 14.500, 'https://images.pexels.com/photos/11094175/pexels-photo-11094175.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['jambon', 'fromage', 'champignons', 'harissa']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-salees-crepe-pizza', 'Crêpe Pizza', 'thon + fromage + sauce pizza + olives', 15.500, 'https://images.pexels.com/photos/32924917/pexels-photo-32924917.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['thon', 'fromage', 'sauce pizza', 'olives']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-salees-crepe-thon', 'Crêpe Thon', 'thon + fromage + harissa', 16.500, 'https://images.pexels.com/photos/32924917/pexels-photo-32924917.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['thon', 'fromage', 'harissa']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-salees-crepe-tunisienne', 'Crêpe Tunisienne', 'thon + fromage + œuf + harissa', 17.500, 'https://images.unsplash.com/photo-1645676456446-79c5a8aa9451?w=1080&h=1440&fit=crop&q=80&auto=format', array['thon', 'fromage', 'œuf', 'harissa']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-salees-crepe-poulet-a-la-creme', 'Crêpe Poulet à la Crème', 'poulet + fromage + sauce aux champignons', 18.500, 'https://images.pexels.com/photos/13870876/pexels-photo-13870876.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['poulet', 'fromage', 'sauce aux champignons']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-salees-crepe-poulet-pesto', 'Crêpe Poulet Pesto', 'poulet grillé + fromage + sauce pesto', 19.500, 'https://images.pexels.com/photos/32924917/pexels-photo-32924917.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['poulet grillé', 'fromage', 'sauce pesto']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-salees-crepe-viande', 'Crêpe Viande', 'viande hachée + fromage + harissa', 21.500, 'https://images.unsplash.com/photo-1771268494481-cc301a1b7505?w=1080&h=1440&fit=crop&q=80&auto=format', array['viande hachée', 'fromage', 'harissa']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-salees-crepe-montreal', 'Crêpe Montréal', 'saumon + fromage + ricotta', 23.500, 'https://images.pexels.com/photos/30877809/pexels-photo-30877809.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['saumon', 'fromage', 'ricotta']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 11. Crêpes Sucrées (7 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'crepes-sucrees', 'Crêpes Sucrées', 'https://images.pexels.com/photos/6758329/pexels-photo-6758329.jpeg?auto=compress&cs=tinysrgb&w=800&h=800&fit=crop', 11)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-crepe-sucre', 'Crêpe Sucre', 'La plus simple : sucre et beurre, pliée en quatre.', 9.500, 'https://images.pexels.com/photos/6758329/pexels-photo-6758329.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-crepe-au-chocolat', 'Crêpe au Chocolat', 'Crêpe nappée de chocolat fondu.', 12.000, 'https://images.unsplash.com/photo-1565087170449-fa23854a6100?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-crepe-au-nutella', 'Crêpe au Nutella', 'Crêpe garnie de pâte chocolat-noisette.', 15.000, 'https://images.unsplash.com/photo-1515467837915-15c4777ba46a?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-crepe-au-nutella-banane', 'Crêpe au Nutella Banane', 'Chocolat-noisette et rondelles de banane.', 16.000, 'https://images.pexels.com/photos/3225499/pexels-photo-3225499.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array[]::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-crepe-au-nutella-oreo-ou-speculoos-ou-kinder', 'Crêpe au Nutella Oreo ou Spéculoos ou Kinder', 'Chocolat-noisette et le biscuit de votre choix.', 17.000, 'https://images.pexels.com/photos/11136513/pexels-photo-11136513.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array[]::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-crepe-a-la-pistache', 'Crêpe à la Pistache', 'Crème de pistache et éclats de pistache torréfiée.', 18.500, 'https://images.pexels.com/photos/6262157/pexels-photo-6262157.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array[]::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-crepe-kidream', 'Crêpe Kidream', 'nutella + fruits de saison + fruits secs + une boule de glace', 21.000, 'https://images.unsplash.com/photo-1760533535532-61698e2cffd3?w=1080&h=1440&fit=crop&q=80&auto=format', array['nutella', 'fruits de saison', 'fruits secs', 'une boule de glace']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 12. Bubble Waffle Sucré (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'bubble-waffle-sucre', 'Bubble Waffle Sucré', 'https://images.pexels.com/photos/24963005/pexels-photo-24963005.jpeg?auto=compress&cs=tinysrgb&w=800&h=800&fit=crop', 12)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'bubble-waffle-sucre-bubble-chocolat', 'Bubble Chocolat', 'Gaufre bulles hongkongaise, nappée de chocolat.', 13.500, 'https://images.pexels.com/photos/24963005/pexels-photo-24963005.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'bubble-waffle-sucre-bubble-nutella', 'Bubble Nutella', 'Gaufre bulles et pâte chocolat-noisette.', 16.500, 'https://images.pexels.com/photos/25078488/pexels-photo-25078488.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'bubble-waffle-sucre-bubble-nutella-banane', 'Bubble Nutella Banane', 'Gaufre bulles, chocolat-noisette et banane.', 17.500, 'https://images.pexels.com/photos/34281937/pexels-photo-34281937.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'bubble-waffle-sucre-bubble-nutella-oreo-ou-speculoos-ou-kind', 'Bubble Nutella Oreo ou Spéculoos ou Kinder', 'Gaufre bulles, chocolat-noisette et le biscuit de votre choix.', 18.500, 'https://images.pexels.com/photos/34926596/pexels-photo-34926596.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'bubble-waffle-sucre-bubble-montreal', 'Bubble Montréal', 'nutella + fruits de saison + fruits secs + une boule de glace', 24.500, 'https://images.pexels.com/photos/37367857/pexels-photo-37367857.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['nutella', 'fruits de saison', 'fruits secs', 'une boule de glace']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 13. Bubble Waffle Salé (4 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'bubble-waffle-sale', 'Bubble Waffle Salé', 'https://images.pexels.com/photos/31823002/pexels-photo-31823002.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=800&h=800', 13)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'bubble-waffle-sale-bubble-poulet-a-la-creme', 'Bubble Poulet à la Crème', 'escalope + sauce aux champignons', 19.500, 'https://images.pexels.com/photos/31823002/pexels-photo-31823002.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['escalope', 'sauce aux champignons']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'bubble-waffle-sale-bubble-poulet-pesto', 'Bubble Poulet Pesto', 'poulet grillé + sauce pesto', 21.500, 'https://images.pexels.com/photos/31823002/pexels-photo-31823002.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['poulet grillé', 'sauce pesto']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'bubble-waffle-sale-bubble-boeuf', 'Bubble Boeuf', 'émincé de boeuf + sauce piquante', 24.500, 'https://images.pexels.com/photos/31822989/pexels-photo-31822989.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['émincé de boeuf', 'sauce piquante']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'bubble-waffle-sale-bubble-montreal', 'Bubble Montréal', 'saumon + sauce du chef', 27.500, 'https://images.pexels.com/photos/31822989/pexels-photo-31822989.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['saumon', 'sauce du chef']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 14. Entrées (4 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'entrees', 'Entrées', 'https://images.pexels.com/photos/29935339/pexels-photo-29935339.jpeg?auto=compress&cs=tinysrgb&w=800&h=800&fit=crop', 14)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-salade-cesar', 'Salade César', 'Romaine, poulet grillé, croûtons, parmesan et sauce César.', 19.000, 'https://images.pexels.com/photos/29935339/pexels-photo-29935339.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-salade-burrata', 'Salade Burrata', 'Burrata crémeuse, tomates, roquette et huile d''olive.', 22.000, 'https://images.pexels.com/photos/24706520/pexels-photo-24706520.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-salade-aux-fruits-de-mer', 'Salade aux Fruits de mer', 'Crevettes et fruits de mer sur lit de salade croquante.', 27.000, 'https://images.pexels.com/photos/10875293/pexels-photo-10875293.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-salade-montreal', 'Salade Montréal', 'saumon', 29.000, 'https://images.pexels.com/photos/11654303/pexels-photo-11654303.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 15. Healthy (3 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'healthy', 'Healthy', 'https://images.unsplash.com/photo-1510693206972-df098062cb71?w=800&h=800&fit=crop&q=80&auto=format', 15)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'healthy-omelette-vita', 'Omelette Vita', 'omelette fromage + légumes grillés ou salade verte', 18.000, 'https://images.unsplash.com/photo-1510693206972-df098062cb71?w=1080&h=1440&fit=crop&q=80&auto=format', array['omelette fromage', 'légumes grillés ou salade verte']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'healthy-salade-quinoa', 'Salade quinoa', 'sur commande', 26.000, 'https://images.pexels.com/photos/5639353/pexels-photo-5639353.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'healthy-pasta-vita', 'Pasta Vita', 'pâtes complètes + légumes + poulet grillé', 32.000, 'https://images.pexels.com/photos/10165780/pexels-photo-10165780.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['pâtes complètes', 'légumes', 'poulet grillé']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 16. Pizza Napolitaine (13 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'pizza-napolitaine', 'Pizza Napolitaine', 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=800&h=800&fit=crop&q=80&auto=format', 16)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-margherita', 'Margherita', 'sauce tomate + mozzarella + basilic', 18.000, 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=1080&h=1440&fit=crop&q=80&auto=format', array['sauce tomate', 'mozzarella', 'basilic']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-vegetariana', 'Vegetariana', 'sauce tomate + mozzarella + aubergine + courgette + poivron + champignons + basilic', 26.000, 'https://images.unsplash.com/photo-1552539618-7eec9b4d1796?w=1080&h=1440&fit=crop&q=80&auto=format', array['sauce tomate', 'mozzarella', 'aubergine', 'courgette', 'poivron', 'champignons', 'basilic']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-altonno', 'Altonno', 'sauce tomate + mozzarella + thon + olives + basilic', 26.000, 'https://images.unsplash.com/photo-1571207133905-e63101f15248?w=1080&h=1440&fit=crop&q=80&auto=format', array['sauce tomate', 'mozzarella', 'thon', 'olives', 'basilic']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-regina', 'Regina', 'sauce tomate + mozzarella + jambon + champignons + basilic', 27.000, 'https://images.unsplash.com/photo-1658171757201-41b9aa2b3651?w=1080&h=1440&fit=crop&q=80&auto=format', array['sauce tomate', 'mozzarella', 'jambon', 'champignons', 'basilic']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-pollo', 'Pollo', 'sauce blanche aux champignons + mozzarella + poulet + basilic', 28.000, 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=1080&h=1440&fit=crop&q=80&auto=format', array['sauce blanche aux champignons', 'mozzarella', 'poulet', 'basilic']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-quattro-formaggi', 'Quattro Formaggi', 'sauce blanche + mozzarella + cheddar + parmesan + gruyère + basilic', 28.000, 'https://images.unsplash.com/photo-1732223229355-95a1433404bf?w=1080&h=1440&fit=crop&q=80&auto=format', array['sauce blanche', 'mozzarella', 'cheddar', 'parmesan', 'gruyère', 'basilic']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-napoli', 'Napoli', 'sauce tomate + mozzarella + anchois + basilic', 28.000, 'https://images.pexels.com/photos/27608959/pexels-photo-27608959.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['sauce tomate', 'mozzarella', 'anchois', 'basilic']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-beef', 'Beef', 'sauce tomate + mozzarella + viande hachée + basilic', 28.000, 'https://images.unsplash.com/photo-1620374230614-0ba831289903?w=1080&h=1440&fit=crop&q=80&auto=format', array['sauce tomate', 'mozzarella', 'viande hachée', 'basilic']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-orientale', 'Orientale', 'sauce tomate + mozzarella + merguez + œuf + basilic', 29.000, 'https://images.pexels.com/photos/33457579/pexels-photo-33457579.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['sauce tomate', 'mozzarella', 'merguez', 'œuf', 'basilic']::text[], 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-gourmet', 'Gourmet', 'sauce blanche + mozzarella + ricotta + miel + noix', 31.000, 'https://images.pexels.com/photos/18888404/pexels-photo-18888404.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['sauce blanche', 'mozzarella', 'ricotta', 'miel', 'noix']::text[], 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-pizza-pesto', 'Pizza Pesto', 'sauce pesto + burrata + basilic', 32.000, 'https://images.pexels.com/photos/19252764/pexels-photo-19252764.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['sauce pesto', 'burrata', 'basilic']::text[], 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-kidream', 'Kidream', 'sauce tomate + mozzarella + fruits de mer + basilic', 38.000, 'https://images.unsplash.com/photo-1652952561151-97e82f26c336?w=1080&h=1440&fit=crop&q=80&auto=format', array['sauce tomate', 'mozzarella', 'fruits de mer', 'basilic']::text[], 11)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pizza-napolitaine-montreal', 'Montréal', 'sauce blanche + mozzarella + saumon + basilic', 38.000, 'https://images.pexels.com/photos/33457625/pexels-photo-33457625.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['sauce blanche', 'mozzarella', 'saumon', 'basilic']::text[], 12)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 17. Panuzzo (4 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'panuzzo', 'Panuzzo', 'https://images.pexels.com/photos/29614913/pexels-photo-29614913.jpeg?auto=compress&cs=tinysrgb&w=800&h=800&fit=crop', 17)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'panuzzo-panuzzo-pollo', 'Panuzzo Pollo', 'escalope grillé + gruyère + sauce piquante + laitue + tomate + oignons caramélisés + frites', 19.500, 'https://images.pexels.com/photos/29614913/pexels-photo-29614913.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['escalope grillé', 'gruyère', 'sauce piquante', 'laitue', 'tomate', 'oignons caramélisés', 'frites']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'panuzzo-panuzzo-a-la-creme', 'Panuzzo à la crème', 'escalope sauce aux champignons + gruyère + frites', 20.500, 'https://images.unsplash.com/photo-1676976197041-2824f74e42d6?w=1080&h=1440&fit=crop&q=80&auto=format', array['escalope sauce aux champignons', 'gruyère', 'frites']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'panuzzo-panuzzo-manzo', 'Panuzzo Manzo', 'émincé de boeuf + sauce piquante + gruyère + laitue + tomate + oignons caramélisés + frites', 21.500, 'https://images.pexels.com/photos/19034914/pexels-photo-19034914.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['émincé de boeuf', 'sauce piquante', 'gruyère', 'laitue', 'tomate', 'oignons caramélisés', 'frites']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'panuzzo-panuzzo-beef', 'Panuzzo Beef', 'viande hachée + sauce piquante + gruyère + poivron + tomate + oignons + œuf + frites', 22.500, 'https://images.unsplash.com/photo-1550507992-eb63ffee0847?w=1080&h=1440&fit=crop&q=80&auto=format', array['viande hachée', 'sauce piquante', 'gruyère', 'poivron', 'tomate', 'oignons', 'œuf', 'frites']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 18. Pasta (11 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'pasta', 'Pasta', 'https://images.pexels.com/photos/27976900/pexels-photo-27976900.jpeg?auto=compress&cs=tinysrgb&w=800&h=800&fit=crop', 18)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pasta-arrabbiata', 'Arrabbiata', 'sauce piquante au thon + olives + câpres', 19.000, 'https://images.pexels.com/photos/27976900/pexels-photo-27976900.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['sauce piquante au thon', 'olives', 'câpres']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pasta-pollo-impanato', 'Pollo Impanato', 'sauce pesto + poulet', 24.000, 'https://images.unsplash.com/photo-1612152328178-4a6c83d96429?w=1080&h=1440&fit=crop&q=80&auto=format', array['sauce pesto', 'poulet']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pasta-quattro-formaggi', 'Quattro Formaggi', 'Quatre fromages fondus, sans sauce tomate.', 27.000, 'https://images.pexels.com/photos/12918198/pexels-photo-12918198.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pasta-carbonara', 'Carbonara', 'sauce blanche + poulet + jambon + champignons', 28.000, 'https://images.pexels.com/photos/29039082/pexels-photo-29039082.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['sauce blanche', 'poulet', 'jambon', 'champignons']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pasta-bolonaise', 'Bolonaise', 'Sauce bolognaise mijotée, parmesan râpé.', 28.000, 'https://images.pexels.com/photos/36841076/pexels-photo-36841076.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pasta-lasagne-du-chef', 'Lasagne du chef', 'Lasagnes maison, gratinées au four.', 28.000, 'https://images.pexels.com/photos/31119092/pexels-photo-31119092.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pasta-ravioli-epinard', 'Ravioli Epinard', 'Raviolis farcis épinards et ricotta.', 29.000, 'https://images.pexels.com/photos/33396606/pexels-photo-33396606.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pasta-salamone-affumicato', 'Salamone Affumicato', 'sauce blanche + tagliatelle + saumon', 34.000, 'https://images.pexels.com/photos/4253129/pexels-photo-4253129.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['sauce blanche', 'tagliatelle', 'saumon']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pasta-ravioli-bolonaise', 'Ravioli Bolonaise', 'Raviolis nappés de sauce bolognaise.', 36.000, 'https://images.pexels.com/photos/34565210/pexels-photo-34565210.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pasta-frutti-di-mare', 'Frutti di Mare', 'Pâtes aux fruits de mer, sauce tomate et persil.', 38.000, 'https://images.pexels.com/photos/31235402/pexels-photo-31235402.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pasta-ravioli-chevrette', 'Ravioli chevrette', 'Raviolis aux crevettes, sauce crémeuse.', 39.000, 'https://images.pexels.com/photos/32742941/pexels-photo-32742941.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 19. Plats (12 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'plats', 'Plats', 'https://images.pexels.com/photos/29177374/pexels-photo-29177374.jpeg?auto=compress&cs=tinysrgb&w=800&h=800&fit=crop', 19)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-ojja-aux-merguez', 'Ojja aux merguez', 'Œufs pochés dans une sauce tomate épicée, merguez grillées.', 22.000, 'https://images.pexels.com/photos/29177374/pexels-photo-29177374.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-brochettes-dorees', 'Brochettes dorées', 'brochettes de poulet + garnitures', 24.000, 'https://images.pexels.com/photos/16423838/pexels-photo-16423838.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['brochettes de poulet', 'garnitures']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-ojja-a-l-escalope', 'Ojja à l''escalope', 'L''ojja tunisienne, à l''escalope de poulet.', 25.000, 'https://images.pexels.com/photos/29177374/pexels-photo-29177374.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-escalope-a-la-creme', 'Escalope à la crème', 'escalope sauce aux champignons + garnitures', 26.000, 'https://images.pexels.com/photos/5175602/pexels-photo-5175602.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['escalope sauce aux champignons', 'garnitures']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-daurade', 'Daurade', 'poisson daurade (élevage) + garnitures', 32.000, 'https://images.pexels.com/photos/37534678/pexels-photo-37534678.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['poisson daurade (élevage)', 'garnitures']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-ojja-aux-fruits-de-mer', 'Ojja aux fruits de mer', 'L''ojja tunisienne, aux fruits de mer.', 34.000, 'https://images.pexels.com/photos/35672959/pexels-photo-35672959.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-boeuf-a-la-creme', 'Boeuf à la crème', 'émincé de boeuf sauce blanche + garnitures', 38.000, 'https://images.pexels.com/photos/36183178/pexels-photo-36183178.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['émincé de boeuf sauce blanche', 'garnitures']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-filet-de-boeuf-aux-poivres', 'Filet de Boeuf aux Poivres', 'émincé de boeuf sauce aux poivres + garnitures', 38.000, 'https://images.pexels.com/photos/14100858/pexels-photo-14100858.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['émincé de boeuf sauce aux poivres', 'garnitures']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-calamar-grille', 'Calamar Grillé', 'calamars grillés + garnitures', 46.000, 'https://images.pexels.com/photos/15254107/pexels-photo-15254107.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['calamars grillés', 'garnitures']::text[], 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-crevette-royale', 'Crevette Royale', 'crevettes royales grillées + garnitures', 54.000, 'https://images.pexels.com/photos/8882949/pexels-photo-8882949.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['crevettes royales grillées', 'garnitures']::text[], 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-plateau-montreal-terre-2-personnes', 'Plateau Montréal Terre (2 personnes)', 'escalope + côtelettes + foie + kebab + merguez + garnitures - la composition peut varier selon la disponibilité des produits frais', 140.000, 'https://images.pexels.com/photos/16014227/pexels-photo-16014227.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['escalope', 'côtelettes', 'foie', 'kebab', 'merguez']::text[], 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'plats-plateau-montreal-mer-2-personnes', 'Plateau Montréal Mer (2 personnes)', 'daurade + crevettes royales + calamars dorés + garnitures - la composition peut varier selon la disponibilité des produits frais', 160.000, 'https://images.pexels.com/photos/4316005/pexels-photo-4316005.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array['daurade', 'crevettes royales', 'calamars dorés']::text[], 11)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 20. Menu Enfant (2 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'menu-enfant', 'Menu Enfant', 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=800&h=800&fit=crop&q=80&auto=format', 20)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'menu-enfant-kidream', 'Kidream', 'nuggets + frites + pâtes ou riz', 14.000, 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=1080&h=1440&fit=crop&q=80&auto=format', array['nuggets', 'frites', 'pâtes ou riz']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'menu-enfant-assiette-de-frites', 'Assiette de frites', 'Frites maison, servies chaudes.', 9.000, 'https://images.pexels.com/photos/8272621/pexels-photo-8272621.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 21. Glaces (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'glaces', 'Glaces', 'https://images.pexels.com/photos/9227966/pexels-photo-9227966.jpeg?auto=compress&cs=tinysrgb&w=800&h=800&fit=crop', 21)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'glaces-sorbet-citron', 'Sorbet Citron', 'deux boules de glace au citron', 6.500, 'https://images.pexels.com/photos/9227966/pexels-photo-9227966.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'glaces-1-boule', '1 Boule', 'Une boule de glace, parfum au choix.', 3.500, 'https://images.unsplash.com/photo-1588195539297-f0b4efdb5472?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'glaces-2-boules', '2 Boules', 'Deux boules de glace, parfums au choix.', 6.500, 'https://images.unsplash.com/photo-1597249536924-b226b1a1259d?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'glaces-3-boules', '3 Boules', 'Trois boules de glace, parfums au choix.', 8.500, 'https://images.unsplash.com/photo-1636696301991-3e176a6b77dc?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'glaces-banana-split', 'Banana Split', 'Banane, trois boules de glace, chantilly et amandes.', 14.500, 'https://images.unsplash.com/photo-1657225953401-5f95007fc8e0?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 22. Desserts (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'desserts', 'Desserts', 'https://images.unsplash.com/photo-1697615206035-31406935fd20?w=800&h=800&fit=crop&q=80&auto=format', 22)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'desserts-coupe-salade-de-fruits', 'Coupe Salade de Fruits', 'Fruits frais de saison, coupés à la commande.', 11.000, 'https://images.unsplash.com/photo-1697615206035-31406935fd20?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'desserts-cheesecake', 'Cheesecake', 'Cheesecake crémeux sur base de biscuit.', 14.500, 'https://images.unsplash.com/photo-1524351199678-941a58a3df50?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'desserts-tiramisu', 'Tiramisu', 'Mascarpone, café et cacao — la recette classique.', 14.500, 'https://images.unsplash.com/photo-1571877227200-a0d98ea607e9?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'desserts-fondant-au-chocolat', 'Fondant au Chocolat', 'Fondant au cœur coulant, servi tiède.', 15.000, 'https://images.unsplash.com/photo-1617305855058-336d24456869?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'desserts-assiette-de-fruits', 'Assiette de Fruits', 'Assiette de fruits frais de saison, à partager.', 20.000, 'https://images.pexels.com/photos/27583289/pexels-photo-27583289.jpeg?auto=compress&cs=tinysrgb&w=1080&h=1440&fit=crop', array[]::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 23. Extra (1 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'extra', 'Extra', 'https://images.unsplash.com/photo-1529892485617-25f63cd7b1e9?w=800&h=800&fit=crop&q=80&auto=format', 23)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'extra-latte-art-photo', 'Latte art photo', 'Votre image imprimée sur votre café', 5.000, 'https://images.unsplash.com/photo-1529892485617-25f63cd7b1e9?w=1080&h=1440&fit=crop&q=80&auto=format', array[]::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
end $$;

-- ============================================================
-- Vérification
-- ============================================================
--   select c.sort_order, c.name, count(p.id) as produits
--     from categories c
--     left join products p on p.category_id = c.id
--    where c.restaurant_id = (select id from restaurants where slug = 'montreal')
--    group by c.id order by c.sort_order;
--
--   -- Aucun produit sans photo ?
--   select name from products
--    where restaurant_id = (select id from restaurants where slug = 'montreal')
--      and (image_url is null or image_url = '');
-- ============================================================
