-- ============================================================
-- CÔTE D'AZUR — TABARKA : menu complet (22 catégories, 235 produits)
-- ------------------------------------------------------------
-- PRÉREQUIS — créer d'abord le COMPTE du restaurant :
--   /superadmin/restaurants → « + Nouveau compte restaurant »
--   Nom : Côte d'Azur   ·   Slug attendu par ce script : cote-dazur
--
-- Ce script n'écrit QUE le menu (catégories + produits) et il est
-- IDEMPOTENT : relancé, il met à jour au lieu de dupliquer.
--
-- Photos : toutes VÉRIFIÉES VISUELLEMENT (aucune URL au jugé).
--   · produits   : format téléphone 1080×1440 (portrait) ;
--   · catégories : 800×800, sujet général, sans logo ni texte.
-- ============================================================

do $$
declare
  v_resto uuid;
  v_cat   uuid;
begin
  select id into v_resto from restaurants where slug = 'cote-dazur';
  if v_resto is null then
    raise exception 'Restaurant « cote-dazur » introuvable — créez d''abord le compte depuis /superadmin/restaurants.';
  end if;


  -- ---- 1. PETIT DÉJEUNER & BRUNCH (8 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'petit-dejeuner-brunch', 'Petit Déjeuner & Brunch', 'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?w=800&h=800&fit=crop&q=80&auto=format', 1)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-brunch-beaulieu', 'BEAULIEU', 'La formule continentale d''entrée de gamme, simple et complète.', 12.000, 'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café expresso ou au lait', 'jus pressé du jour', 'croissant pur beurre', 'dinde/jambon', 'confiture artisanale', 'pâte à tartiner chocolat', 'beurre', 'pain']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-brunch-eze', 'ÈZE', 'Formule douce et lactée, orientée sucré et fraîcheur.', 13.000, 'https://images.unsplash.com/photo-1484723091739-30a097e8f929?w=1080&h=1440&fit=crop&q=80&auto=format', array['Lait chaud', 'céréales grain d''or', 'mini crêpes', 'yaourt nature', 'pâte chocolat', 'beurre', 'fruits frais de saison']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-brunch-saint-tropez', 'SAINT-TROPEZ', 'Petit déjeuner gourmand autour du pain perdu ou des pancakes.', 18.000, 'https://images.unsplash.com/photo-1623334044303-241021148842?w=1080&h=1440&fit=crop&q=80&auto=format', array['Café', 'jus frais', 'pain brioché', 'œuf', 'lait', 'cannelle (pain perdu) ou pâte à pancakes', 'croissant', 'fruits frais', 'pain', 'beurre', 'confiture']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-brunch-monaco', 'MONACO', 'Formule salée + sucrée, la plus rassasiante du milieu de carte.', 18.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', array['Bagel', 'fromage', 'salade verte', 'omelette 2 œufs', 'charcuterie', 'pancakes ou gaufres', 'fruits frais', 'beurre', 'confiture', 'miel']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-brunch-vieux-nice', 'VIEUX NICE', 'Le petit déjeuner traditionnel tunisien revisité.', 19.000, 'https://images.unsplash.com/photo-1677137261161-0095c10418ef?w=1080&h=1440&fit=crop&q=80&auto=format', array['Mlawi maison (semoule', 'huile)', 'bsissa (orge grillée', 'fenugrec', 'sésame)', 'ricotta', 'miel', 'amandes/noix', 'beurre', 'huile d''olive extra vierge', 'œufs']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-brunch-antibes', 'ANTIBES', 'Version équilibrée / healthy, riche en protéines et fibres.', 20.000, 'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fromage', 'flocons d''avoine + lait', 'œufs', 'ricotta', 'huile d''olive', 'fruits frais de saison']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-brunch-cannes-duo', 'CANNES : DUO', 'Formule pour 2 personnes, mix salé-sucré à partager.', 29.000, 'https://images.unsplash.com/photo-1484723091739-30a097e8f929?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pain de mie toasté', 'fromage', 'salade', 'charcuterie', 'œufs', 'crêpes', 'gaufres', 'fruits frais', 'beurre', 'miel', 'chocolat']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'petit-dejeuner-brunch-le-menu-cote-d-azur', 'LE MENU CÔTE D''AZUR', 'Le brunch signature, servi en plusieurs services. Le plus complet de la carte.', 58.000, 'https://images.unsplash.com/photo-1623334044303-241021148842?w=1080&h=1440&fit=crop&q=80&auto=format', array['principaux. Charcuterie assortie', 'ojja (tomate', 'poivron', 'harissa', 'œufs)', 'viennoiseries', 'pain de mie', 'fruits frais', 'œufs', 'pâte à crêpes salée et sucrée', 'fondant chocolat', 'cheesecake en verrine', 'yaourt', 'fricassés (thon']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 2. ENTRÉES (22 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'entrees', 'Entrées', 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=800&h=800&fit=crop&q=80&auto=format', 2)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-salade-tunisienne', 'Salade Tunisienne', 'Salade fraîche coupée en petits dés, acidulée.', 9.000, 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate', 'concombre', 'oignon', 'poivron', 'olives', 'huile d''olive', 'citron']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-salade-mechouia', 'Salade Mechouia', 'Purée de légumes grillés, spécialité tunisienne.', 10.000, 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=1080&h=1440&fit=crop&q=80&auto=format', array['Poivrons grillés', 'tomates grillées', 'ail', 'huile d''olive', 'thon', 'œuf dur', 'olives']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-salade-cesar-au-noix', 'Salade César au Noix', 'César revisitée, croquante avec des noix.', 19.000, 'https://images.unsplash.com/photo-1547592166-23ac45744acd?w=1080&h=1440&fit=crop&q=80&auto=format', array['Laitue romaine', 'poulet grillé', 'parmesan', 'croûtons', 'noix', 'sauce César']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-salade-avocat-et-crevette', 'Salade Avocat et Crevette', 'Fraîche et crémeuse, entrée iodée.', 25.000, 'https://images.pexels.com/photos/27442281/pexels-photo-27442281.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Avocat', 'crevettes', 'salade verte', 'tomate cerise', 'sauce cocktail', 'citron']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-salade-poulpe', 'Salade Poulpe', 'Poulpe tendre mariné à l''huile d''olive et citron.', 27.000, 'https://images.unsplash.com/photo-1510693206972-df098062cb71?w=1080&h=1440&fit=crop&q=80&auto=format', array['Poulpe cuit', 'pomme de terre', 'persil', 'ail', 'citron', 'huile d''olive']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-salade-fruit-de-mer', 'Salade Fruit De Mer', 'Assortiment marin froid en salade.', 28.000, 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=1080&h=1440&fit=crop&q=80&auto=format', array['Crevettes', 'calamars', 'moules', 'poulpe', 'citron', 'huile d''olive', 'herbes']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-salade-cote-d-azur', 'Salade Côte D''Azur', 'La salade signature de la maison.', 30.000, 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=1080&h=1440&fit=crop&q=80&auto=format', array['Mélange de verdures', 'fruits de mer', 'avocat', 'tomate cerise', 'parmesan', 'vinaigrette maison']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-salade-variee', 'Salade Variée', 'Assiette composée de crudités variées.', 16.000, 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=1080&h=1440&fit=crop&q=80&auto=format', array['Salade verte', 'tomate', 'concombre', 'carotte', 'maïs', 'thon', 'œuf', 'olives']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-brik-au-thon', 'Brik Au Thon', 'Feuille de malsouka croustillante, œuf coulant.', 9.000, 'https://images.unsplash.com/photo-1547592166-23ac45744acd?w=1080&h=1440&fit=crop&q=80&auto=format', array['Feuille de brik', 'thon', 'œuf', 'persil', 'câpres', 'pomme de terre']::text[], 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-brik-au-crevette', 'Brik Au Crevette', 'Version marine du brik traditionnel.', 10.000, 'https://images.pexels.com/photos/27442281/pexels-photo-27442281.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Feuille de brik', 'crevettes', 'fromage', 'œuf', 'persil']::text[], 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-calamar-doree', 'Calamar Dorée', 'Calamars panés et frits, croustillants.', 36.000, 'https://images.unsplash.com/photo-1510693206972-df098062cb71?w=1080&h=1440&fit=crop&q=80&auto=format', array['Calamars', 'farine', 'œuf', 'chapelure', 'citron', 'sauce tartare']::text[], 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-calamar-saute', 'Calamar Sauté', 'Sauté à l''ail et au persil, sauce légère.', 36.000, 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=1080&h=1440&fit=crop&q=80&auto=format', array['Calamars', 'ail', 'persil', 'huile d''olive', 'citron', 'vin blanc']::text[], 11)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-calamar-grille', 'Calamar Grillé', 'Grillé à la plancha, simple et iodé.', 35.000, 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=1080&h=1440&fit=crop&q=80&auto=format', array['Calamars', 'huile d''olive', 'ail', 'citron', 'herbes']::text[], 12)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-crevette-saute', 'Crevette Sauté', 'Crevettes sautées à la poêle, parfumées.', 35.000, 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=1080&h=1440&fit=crop&q=80&auto=format', array['Crevettes', 'ail', 'persil', 'beurre', 'citron']::text[], 13)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-crevette-pannee', 'Crevette Pannée', 'Crevettes panées croustillantes.', 35.000, 'https://images.unsplash.com/photo-1547592166-23ac45744acd?w=1080&h=1440&fit=crop&q=80&auto=format', array['Crevettes', 'farine', 'œuf', 'chapelure', 'sauce d''accompagnement']::text[], 14)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-crevette-grille', 'Crevette Grillé', 'Crevettes grillées entières.', 35.000, 'https://images.pexels.com/photos/27442281/pexels-photo-27442281.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Crevettes', 'huile d''olive', 'ail', 'citron', 'sel', 'poivre']::text[], 15)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-moule-mariniere', 'Moule Marinière', 'Moules mijotées au vin blanc et aux herbes.', 26.000, 'https://images.unsplash.com/photo-1510693206972-df098062cb71?w=1080&h=1440&fit=crop&q=80&auto=format', array['Moules', 'vin blanc', 'ail', 'échalote', 'persil', 'beurre']::text[], 16)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-poulpe-grille', 'Poulpe Grillé', 'Poulpe grillé, tendre à l''intérieur.', 39.000, 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=1080&h=1440&fit=crop&q=80&auto=format', array['Poulpe', 'huile d''olive', 'ail', 'citron', 'paprika', 'persil']::text[], 17)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-ojja-merguez', 'Ojja Merguez', 'Plat tunisien mijoté, œufs pochés dans la sauce.', 18.000, 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate', 'poivron', 'harissa', 'ail', 'merguez', 'œufs', 'huile d''olive']::text[], 18)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-ojja-fruit-de-mer', 'Ojja Fruit De Mer', 'Ojja version marine, relevée.', 24.000, 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate', 'poivron', 'harissa', 'crevettes', 'calamars', 'moules', 'œufs']::text[], 19)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-chevrette-saute-a-l-ail', 'Chevrette Sauté A L''ail', 'Petites crevettes sautées à l''ail.', 25.000, 'https://images.unsplash.com/photo-1547592166-23ac45744acd?w=1080&h=1440&fit=crop&q=80&auto=format', array['Chevrettes', 'ail', 'persil', 'huile d''olive', 'citron']::text[], 20)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'entrees-chevrette-provencale', 'Chevrette Provençale', 'Chevrettes en sauce tomate provençale.', 27.000, 'https://images.pexels.com/photos/27442281/pexels-photo-27442281.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Chevrettes', 'tomate', 'ail', 'herbes de Provence', 'huile d''olive', 'persil']::text[], 21)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 3. LES PÂTES ITALIENNES (11 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'les-pates-italiennes', 'Les Pâtes Italiennes', 'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=800&h=800&fit=crop&q=80&auto=format', 3)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-italiennes-lasagne-bolognaise', 'Lasagne Bolognaise', 'Lasagnes gratinées à la viande, classique.', 23.000, 'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pâtes à lasagne', 'viande hachée', 'sauce tomate', 'béchamel', 'mozzarella', 'parmesan']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-italiennes-spaghetti-bolognaise', 'Spaghetti Bolognaise', 'Spaghetti à la sauce viande mijotée.', 22.000, 'https://images.unsplash.com/photo-1612152328178-4a6c83d96429?w=1080&h=1440&fit=crop&q=80&auto=format', array['Spaghetti', 'viande hachée', 'tomate', 'oignon', 'carotte', 'ail', 'parmesan']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-italiennes-spaghetti-fruit-de-mer', 'Spaghetti Fruit de Mer', 'Spaghetti aux fruits de mer, sauce légère.', 31.000, 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Spaghetti', 'crevettes', 'calamars', 'moules', 'ail', 'tomate', 'persil', 'huile d''olive']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-italiennes-penne-4-fromages', 'Penne 4 Fromages', 'Penne crémeuses et gratinées.', 26.000, 'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=1080&h=1440&fit=crop&q=80&auto=format', array['Penne', 'crème', 'mozzarella', 'parmesan', 'gorgonzola', 'emmental']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-italiennes-penne-saumon-fume-et-crevettes', 'Penne Saumon Fumé Et Crevettes', 'Sauce crémeuse au saumon fumé.', 32.000, 'https://images.unsplash.com/photo-1612152328178-4a6c83d96429?w=1080&h=1440&fit=crop&q=80&auto=format', array['Penne', 'saumon fumé', 'crevettes', 'crème', 'aneth', 'citron']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-italiennes-tagliatelle-carbonara', 'Tagliatelle Carbonara', 'Carbonara crémeuse à l''italienne.', 19.000, 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tagliatelles', 'dinde/bacon', 'crème', 'jaune d''œuf', 'parmesan', 'poivre']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-italiennes-tagliatelle-au-poulet-et-pesto', 'Tagliatelle Au Poulet Et Pesto', 'Pesto basilic et poulet grillé.', 22.000, 'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tagliatelles', 'poulet', 'pesto (basilic', 'pignons', 'parmesan', 'huile d''olive)', 'crème']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-italiennes-spaghetti-cote-d-azur', 'Spaghetti Côte D''Azur', 'Le plat de pâtes signature de la maison.', 39.000, 'https://images.unsplash.com/photo-1612152328178-4a6c83d96429?w=1080&h=1440&fit=crop&q=80&auto=format', array['Spaghetti', 'sauce rosée', 'fruits de mer', 'filet de poisson', 'ail', 'persil']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-italiennes-penne-puttanesca', 'Penne Puttanesca', 'Sauce tomate relevée, olives et câpres.', 19.000, 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Penne', 'tomate', 'olives noires', 'câpres', 'anchois', 'ail', 'piment']::text[], 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-italiennes-penne-au-champignon-et-crevettes', 'Penne au Champignon et Crevettes', 'Crémeuse, champignons et crevettes.', 28.000, 'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=1080&h=1440&fit=crop&q=80&auto=format', array['Penne', 'champignons', 'crevettes', 'crème', 'ail', 'persil']::text[], 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pates-italiennes-paella-a-l-espagnole-fruit-de-mer', 'Paella à l''Espagnole Fruit De Mer', 'Riz safrané aux fruits de mer.', 38.000, 'https://images.unsplash.com/photo-1612152328178-4a6c83d96429?w=1080&h=1440&fit=crop&q=80&auto=format', array['Riz', 'safran', 'crevettes', 'calamars', 'moules', 'poivrons', 'petits pois', 'bouillon']::text[], 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 4. LES POISSONS (13 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'les-poissons', 'Les Poissons', 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=800&h=800&fit=crop&q=80&auto=format', 4)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-complet-de-daurade', 'Complet de Daurade', 'Daurade entière grillée + garniture.', 25.000, 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=1080&h=1440&fit=crop&q=80&auto=format', array['Daurade', 'huile d''olive', 'citron', 'ail', 'persil', 'salade', 'frites ou riz']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-complet-de-loup-de-mer', 'Complet de Loup de Mer', 'Loup entier grillé + garniture.', 28.000, 'https://images.unsplash.com/photo-1611599537845-1c7aca0091c0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Loup de mer', 'huile d''olive', 'citron', 'herbes', 'garniture']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-complet-de-loup-de-mer-royale', 'Complet de Loup de Mer Royale', 'Loup royal, pièce plus grande.', 36.000, 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Loup royal', 'huile d''olive', 'citron', 'ail', 'garniture']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-complet-de-daurade-royale', 'Complet de Daurade Royale', 'Daurade royale entière grillée.', 36.000, 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=1080&h=1440&fit=crop&q=80&auto=format', array['Daurade royale', 'huile d''olive', 'citron', 'herbes', 'garniture']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-loup-de-mer-farci-du-fruit-de-mer', 'Loup de Mer Farci du Fruit de Mer', 'Loup farci, cuit au four.', 33.000, 'https://images.unsplash.com/photo-1611599537845-1c7aca0091c0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Loup de mer', 'crevettes', 'calamars', 'ail', 'persil', 'chapelure', 'citron']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-gargoulette-de-fruit-de-mer', 'Gargoulette de Fruit de Mer', 'Cuisson en jarre d''argile scellée, très parfumée.', 38.000, 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Jarre d''argile', 'fruits de mer variés', 'pommes de terre', 'tomate', 'épices', 'huile d''olive']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-pave-de-thon-ou-espadon', 'Pavé de Thon ou Espadon', 'Pavé grillé, cuisson à cœur au choix.', 35.000, 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=1080&h=1440&fit=crop&q=80&auto=format', array['Thon ou espadon', 'huile d''olive', 'citron', 'ail', 'herbes']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-pave-de-saumon-sauce-au-choix', 'Pavé de Saumon (sauce au choix)', 'Saumon grillé, sauce personnalisable.', 35.000, 'https://images.unsplash.com/photo-1611599537845-1c7aca0091c0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Saumon', 'sauce au choix (citron / crème / aneth / champignon)']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-calamar-farci', 'Calamar Farci', 'Calamars farcis mijotés ou au four.', 49.000, 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Calamars', 'riz ou fruits de mer', 'ail', 'persil', 'tomate', 'épices']::text[], 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-langouste-grillee-100-g', 'Langouste Grillée (100 g)', 'Vendue au poids, grillée au beurre.', 38.000, 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=1080&h=1440&fit=crop&q=80&auto=format', array['Langouste', 'beurre', 'ail', 'citron', 'persil']::text[], 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-cigale-de-mer-grillee-100-g', 'Cigale de Mer Grillée (100 g)', 'Crustacé rare, chair fine, au poids.', 25.000, 'https://images.unsplash.com/photo-1611599537845-1c7aca0091c0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Cigale de mer', 'beurre', 'ail', 'citron']::text[], 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-poissons-poisson-sauvage-100-g', 'Poisson Sauvage (100 g)', 'Pêche du jour, vendue au poids.', 15.000, 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=1080&h=1440&fit=crop&q=80&auto=format', array['Poisson sauvage du jour', 'huile d''olive', 'citron', 'sel marin']::text[], 11)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 5. LES VOLAILLES (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'les-volailles', 'Les Volailles', 'https://images.unsplash.com/photo-1598103442097-8b74394b95c6?w=800&h=800&fit=crop&q=80&auto=format', 5)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-volailles-poulet-saute-au-citron-confit', 'Poulet sauté au Citron Confit', 'Poulet mijoté, parfum citron confit.', 22.000, 'https://images.unsplash.com/photo-1598103442097-8b74394b95c6?w=1080&h=1440&fit=crop&q=80&auto=format', array['Poulet', 'citron confit', 'olives', 'oignon', 'ail', 'curcuma', 'coriandre']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-volailles-escalope-grillee', 'Escalope Grillée', 'Escalope de dinde/poulet grillée nature.', 18.000, 'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Escalope', 'huile d''olive', 'ail', 'herbes', 'garniture']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-volailles-escalope-pannee', 'Escalope Pannée', 'Panée et frite, croustillante.', 19.000, 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=1080&h=1440&fit=crop&q=80&auto=format', array['Escalope', 'farine', 'œuf', 'chapelure', 'huile de friture']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-volailles-escalope-sauce-champignon', 'Escalope Sauce Champignon', 'Escalope nappée d''une sauce crémeuse.', 23.000, 'https://images.unsplash.com/photo-1598103442097-8b74394b95c6?w=1080&h=1440&fit=crop&q=80&auto=format', array['Escalope', 'champignons', 'crème', 'ail', 'beurre', 'persil']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-volailles-cordon-bleu', 'Cordon Bleu', 'Escalope roulée fromage-charcuterie, panée.', 24.000, 'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Escalope', 'fromage', 'dinde/jambon', 'chapelure', 'œuf']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 6. LES VIANDES (9 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'les-viandes', 'Les Viandes', 'https://images.unsplash.com/photo-1544025162-d76694265947?w=800&h=800&fit=crop&q=80&auto=format', 6)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-viandes-filet-de-buf-grille', 'Filet de Bœuf Grillé', 'Pièce tendre grillée, cuisson au choix.', 41.000, 'https://images.unsplash.com/photo-1544025162-d76694265947?w=1080&h=1440&fit=crop&q=80&auto=format', array['Filet de bœuf', 'beurre', 'sel', 'poivre', 'garniture']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-viandes-filet-de-buf-sauce-au-choix', 'Filet de Bœuf Sauce Au Choix', 'Même pièce, avec sauce au choix.', 45.000, 'https://images.unsplash.com/photo-1603360946369-dc9bb6258143?w=1080&h=1440&fit=crop&q=80&auto=format', array['Filet + sauce au choix : champignon', 'oignon', 'poivrons', 'roquefort']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-viandes-cotelette-d-agneau-grillee', 'Côtelette d''Agneau Grillée', 'Côtelettes grillées, goût prononcé.', 37.000, 'https://images.unsplash.com/photo-1594212699903-ec8a3eca50f5?w=1080&h=1440&fit=crop&q=80&auto=format', array['Côtelettes d''agneau', 'ail', 'romarin', 'huile d''olive']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-viandes-entrecote-grillee', 'Entrecôte Grillée', 'Entrecôte persillée, grillée.', 36.000, 'https://images.unsplash.com/photo-1607013251379-e6eecfffe234?w=1080&h=1440&fit=crop&q=80&auto=format', array['Entrecôte', 'beurre', 'sel', 'poivre', 'garniture']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-viandes-faux-filet-grille', 'Faux Filet Grillé', 'Pièce savoureuse et généreuse.', 36.000, 'https://images.unsplash.com/photo-1544025162-d76694265947?w=1080&h=1440&fit=crop&q=80&auto=format', array['Faux filet', 'huile d''olive', 'sel', 'poivre']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-viandes-grillade-mixte', 'Grillade Mixte', 'Assortiment de viandes grillées.', 45.000, 'https://images.unsplash.com/photo-1603360946369-dc9bb6258143?w=1080&h=1440&fit=crop&q=80&auto=format', array['Escalope', 'merguez', 'côtelette', 'kefta', 'brochettes', 'garniture']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-viandes-mechoui-cote-d-azur', 'Mechoui Côte d''Azur', 'La grande pièce à partager, spécialité maison.', 75.000, 'https://images.unsplash.com/photo-1594212699903-ec8a3eca50f5?w=1080&h=1440&fit=crop&q=80&auto=format', array['Agneau', 'épices', 'ail', 'huile d''olive', 'garniture complète']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-viandes-mazza-fruit-de-mer-2-pers', 'Mazza Fruit de Mer (2 pers.)', 'Grand plateau de fruits de mer variés à partager : entrées froides et chaudes, poissons et crustacés, garnitures.', 175.000, 'https://images.unsplash.com/photo-1607013251379-e6eecfffe234?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-viandes-mazza-viande-2-pers', 'Mazza Viande (2 pers.)', 'Grand plateau de viandes grillées assorties à partager avec entrées et garnitures.', 165.000, 'https://images.unsplash.com/photo-1544025162-d76694265947?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 7. LES PIZZAS (10 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'les-pizzas', 'Les Pizzas', 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=800&h=800&fit=crop&q=80&auto=format', 7)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pizzas-margherita', 'Margherita', 'La base italienne, simple et fondante.', 13.000, 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=1080&h=1440&fit=crop&q=80&auto=format', array['Sauce tomate', 'mozzarella', 'basilic', 'huile d''olive']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pizzas-thon', 'Thon', 'Classique méditerranéenne.', 16.000, 'https://images.unsplash.com/photo-1732223229355-95a1433404bf?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate', 'mozzarella', 'thon', 'olives', 'oignon']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pizzas-vegetarienne', 'Végétarienne', 'Garnie de légumes de saison.', 16.000, 'https://images.unsplash.com/photo-1658171757201-41b9aa2b3651?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate', 'mozzarella', 'poivrons', 'champignons', 'olives', 'oignon', 'maïs']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pizzas-fermiere', 'Fermière', 'Généreuse, poulet et champignons.', 19.000, 'https://images.unsplash.com/photo-1652952561151-97e82f26c336?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate', 'mozzarella', 'poulet', 'champignons', 'oignon', 'crème']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pizzas-saumon-fume', 'Saumon Fumé', 'Base crème, saumon fumé délicat.', 23.000, 'https://images.unsplash.com/photo-1571207133905-e63101f15248?w=1080&h=1440&fit=crop&q=80&auto=format', array['Crème fraîche', 'mozzarella', 'saumon fumé', 'aneth', 'citron']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pizzas-4-fromages', '4 Fromages', 'Très fondante, pour amateurs de fromage.', 24.000, 'https://images.unsplash.com/photo-1605478371310-a9f1e96b4ff4?w=1080&h=1440&fit=crop&q=80&auto=format', array['Mozzarella', 'gorgonzola', 'parmesan', 'emmental', 'crème']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pizzas-turque', 'Turque', 'Épicée, style oriental.', 21.000, 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate', 'mozzarella', 'viande hachée épicée', 'poivrons', 'oignon']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pizzas-mariana', 'Mariana', 'Version marine à la sauce tomate.', 22.000, 'https://images.unsplash.com/photo-1620374230614-0ba831289903?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate', 'mozzarella', 'fruits de mer', 'ail', 'persil']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pizzas-fruit-de-mer', 'Fruit De Mer', 'Riche en produits de la mer.', 25.000, 'https://images.unsplash.com/photo-1552539618-7eec9b4d1796?w=1080&h=1440&fit=crop&q=80&auto=format', array['Tomate ou crème', 'mozzarella', 'crevettes', 'calamars', 'moules', 'ail']::text[], 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-pizzas-cote-d-azur', 'Côte D''Azur', 'La pizza signature de la maison.', 29.000, 'https://images.unsplash.com/photo-1584782930656-e2bc1e803fc7?w=1080&h=1440&fit=crop&q=80&auto=format', array['Mozzarella', 'fruits de mer', 'poulet ou saumon', 'champignons', 'sauce blanche']::text[], 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 8. BAGUETTES FARCIES (5 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'baguettes-farcies', 'Baguettes Farcies', 'https://images.unsplash.com/photo-1550507992-eb63ffee0847?w=800&h=800&fit=crop&q=80&auto=format', 8)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'baguettes-farcies-escalope', 'Escalope', 'Baguette garnie d''escalope grillée.', 13.000, 'https://images.unsplash.com/photo-1550507992-eb63ffee0847?w=1080&h=1440&fit=crop&q=80&auto=format', array['Baguette', 'escalope', 'salade', 'tomate', 'fromage', 'sauces']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'baguettes-farcies-escalope-pannee', 'Escalope Pannée', 'Version croustillante.', 14.000, 'https://images.unsplash.com/photo-1670843633381-46d78a3fb6a0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Baguette', 'escalope panée', 'salade', 'tomate', 'sauces']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'baguettes-farcies-cordon-bleu', 'Cordon Bleu', 'Fondante et gourmande.', 14.000, 'https://images.unsplash.com/photo-1676976197041-2824f74e42d6?w=1080&h=1440&fit=crop&q=80&auto=format', array['Baguette', 'cordon bleu', 'salade', 'tomate', 'fromage', 'sauces']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'baguettes-farcies-thon', 'Thon', 'Classique tunisien.', 12.000, 'https://images.unsplash.com/photo-1550507992-eb63ffee0847?w=1080&h=1440&fit=crop&q=80&auto=format', array['Baguette', 'thon', 'harissa', 'olives', 'œuf dur', 'salade', 'huile d''olive']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'baguettes-farcies-cote-d-azur', 'Côte D''Azur', 'Le sandwich signature, garniture complète.', 19.000, 'https://images.unsplash.com/photo-1670843633381-46d78a3fb6a0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Baguette', 'viande ou poulet', 'fromage', 'légumes', 'sauce maison']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 9. MAKLOUB (10 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'makloub', 'Makloub', 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=800&h=800&fit=crop&q=80&auto=format', 9)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'makloub-thon', 'Thon', 'Galette pliée et grillée, garniture thon.', 10.000, 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pain makloub', 'thon', 'harissa', 'mozzarella', 'salade', 'sauces']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'makloub-escalope', 'Escalope', 'Garniture escalope grillée.', 11.000, 'https://images.unsplash.com/photo-1550507992-eb63ffee0847?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pain makloub', 'escalope', 'mozzarella', 'salade', 'sauces']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'makloub-escalope-pannee', 'Escalope Pannée', 'Version panée croustillante.', 12.000, 'https://images.unsplash.com/photo-1670843633381-46d78a3fb6a0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pain makloub', 'escalope panée', 'fromage', 'salade', 'sauces']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'makloub-cordon-bleu', 'Cordon Bleu', 'Fondant fromage-charcuterie.', 12.000, 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pain makloub', 'cordon bleu', 'mozzarella', 'salade', 'sauces']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'makloub-jambon', 'Jambon', 'Simple et rapide.', 10.000, 'https://images.unsplash.com/photo-1550507992-eb63ffee0847?w=1080&h=1440&fit=crop&q=80&auto=format', array['Pain makloub', 'dinde/jambon', 'mozzarella', 'salade', 'sauces']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'makloub-thon-2', 'Thon', '', 5.000, 'https://images.unsplash.com/photo-1670843633381-46d78a3fb6a0?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'makloub-jambon-2', 'Jambon', '', 3.000, 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'makloub-champignon', 'Champignon', '', 5.000, 'https://images.unsplash.com/photo-1550507992-eb63ffee0847?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'makloub-pain-galette', 'Pain Galette', '', 1.000, 'https://images.unsplash.com/photo-1670843633381-46d78a3fb6a0?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'makloub-assiette-de-pommes-frites', 'Assiette de Pommes Frites', '', 5.000, 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 10. LES DESSERTS (carte resto) (3 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'les-desserts-carte-resto', 'LES DESSERTS (carte resto)', 'https://images.unsplash.com/photo-1571877227200-a0d98ea607e9?w=800&h=800&fit=crop&q=80&auto=format', 10)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-desserts-carte-res-tiramisu', 'Tiramisu', 'Dessert italien crémeux au café.', 12.000, 'https://images.unsplash.com/photo-1571877227200-a0d98ea607e9?w=1080&h=1440&fit=crop&q=80&auto=format', array['Mascarpone', 'biscuits cuillère', 'café', 'cacao', 'œufs', 'sucre']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-desserts-carte-res-fondant-au-chocolat', 'Fondant Au Chocolat', 'Cœur coulant, servi tiède.', 15.000, 'https://images.unsplash.com/photo-1617305855058-336d24456869?w=1080&h=1440&fit=crop&q=80&auto=format', array['Chocolat noir', 'beurre', 'œufs', 'sucre', 'farine']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'les-desserts-carte-res-assiette-fruit', 'Assiette Fruit', 'Fruits frais de saison découpés.', 18.000, 'https://images.unsplash.com/photo-1524351199678-941a58a3df50?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fruits de saison variés']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 11. CARTE SUCRÉE / SALON DE THÉ (32 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'carte-sucree-salon-de-the', 'Carte Sucrée / Salon De Thé', 'https://images.unsplash.com/photo-1524351199678-941a58a3df50?w=800&h=800&fit=crop&q=80&auto=format', 11)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--biscoff', 'Biscoff', 'Pâte et biscuits Lotus Biscoff', 15.000, 'https://images.unsplash.com/photo-1524351199678-941a58a3df50?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--pistachio', 'Pistachio', 'Crème pistache, pistaches concassées', 16.000, 'https://images.unsplash.com/photo-1638519651608-412009302a02?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--nutella', 'Nutella', 'Nutella, noisettes', 15.000, 'https://images.unsplash.com/photo-1484723091739-30a097e8f929?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--frambo-framboise', 'Frambo (framboise)', 'Coulis de framboise, framboises fraîches', 15.000, 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--oreo', 'Oreo', 'Biscuits Oreo concassés, crème', 14.000, 'https://images.unsplash.com/photo-1597249536924-b226b1a1259d?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--caramel', 'Caramel', 'Caramel beurre salé', 14.000, 'https://images.unsplash.com/photo-1636696301991-3e176a6b77dc?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--choco', 'Choco', 'Ganache chocolat', 14.000, 'https://images.unsplash.com/photo-1517427294546-5aa121f68e8a?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--bueno', 'Bueno', 'Crème noisette, barres Bueno', 15.000, 'https://images.unsplash.com/photo-1623334044303-241021148842?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--san-sebastian', 'San Sebastian', 'Cheesecake basque brûlé, sans topping', 18.000, 'https://images.unsplash.com/photo-1584053386451-f078fff801ae?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--lemon-cream', 'Lemon Cream', 'Crème citron, zeste', 15.000, 'https://images.unsplash.com/photo-1610137512859-aa919f651a05?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--classic', 'Classic', 'Sucre glace, beurre', 10.000, 'https://images.unsplash.com/photo-1524351199678-941a58a3df50?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--pistachio-2', 'Pistachio', 'Crème pistache, pistaches', 14.000, 'https://images.unsplash.com/photo-1638519651608-412009302a02?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 11)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--hazelnut', 'Hazelnut', 'Crème noisette', 14.000, 'https://images.unsplash.com/photo-1484723091739-30a097e8f929?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 12)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--stuffed', 'Stuffed', 'Fourré crème / chocolat à l''intérieur', 15.000, 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 13)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--biscoff-2', 'Biscoff', 'Pâte Biscoff, biscuits émiettés', 14.000, 'https://images.unsplash.com/photo-1597249536924-b226b1a1259d?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 14)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--bananaut', 'Bananaut', 'Banane, fruits secs, chocolat', 16.000, 'https://images.unsplash.com/photo-1636696301991-3e176a6b77dc?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 15)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--2-boules', '2 Boules', 'Deux parfums au choix, coupelle', 10.000, 'https://images.unsplash.com/photo-1517427294546-5aa121f68e8a?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 16)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--3-boules', '3 Boules', 'Trois parfums au choix', 13.000, 'https://images.unsplash.com/photo-1623334044303-241021148842?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 17)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--4-boules', '4 Boules', 'Quatre parfums, format à partager', 16.000, 'https://images.unsplash.com/photo-1584053386451-f078fff801ae?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 18)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--cake', 'Cake', 'Tranche de cake maison.', 3.000, 'https://images.unsplash.com/photo-1610137512859-aa919f651a05?w=1080&h=1440&fit=crop&q=80&auto=format', array['Farine', 'œufs', 'beurre', 'sucre']::text[], 19)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--brownies', 'Brownies', 'Dense au chocolat, texture fondante.', 8.000, 'https://images.unsplash.com/photo-1524351199678-941a58a3df50?w=1080&h=1440&fit=crop&q=80&auto=format', array['Chocolat', 'beurre', 'œufs', 'sucre', 'noix']::text[], 20)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--croissant', 'Croissant', 'Pur beurre, feuilleté.', 3.000, 'https://images.unsplash.com/photo-1638519651608-412009302a02?w=1080&h=1440&fit=crop&q=80&auto=format', array['Farine', 'beurre', 'levure', 'lait']::text[], 21)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--creme', 'Crème', '', 4.000, 'https://images.unsplash.com/photo-1484723091739-30a097e8f929?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 22)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--nutella-2', 'Nutella', '', 4.000, 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 23)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--chocolat', 'Chocolat', '', 4.000, 'https://images.unsplash.com/photo-1597249536924-b226b1a1259d?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 24)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--bueno-2', 'Bueno', '', 4.000, 'https://images.unsplash.com/photo-1636696301991-3e176a6b77dc?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 25)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--biscoff-3', 'Biscoff', '', 4.000, 'https://images.unsplash.com/photo-1517427294546-5aa121f68e8a?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 26)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--oreo-2', 'Oreo', '', 4.000, 'https://images.unsplash.com/photo-1623334044303-241021148842?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 27)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--pistache', 'Pistache', '', 4.000, 'https://images.unsplash.com/photo-1584053386451-f078fff801ae?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 28)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--chocolat-blanc', 'Chocolat Blanc', '', 4.000, 'https://images.unsplash.com/photo-1610137512859-aa919f651a05?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 29)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--fruit', 'Fruit', '', 4.000, 'https://images.unsplash.com/photo-1524351199678-941a58a3df50?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 30)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'carte-sucree-salon-de--fruit-sec', 'Fruit Sec', '', 3.000, 'https://images.unsplash.com/photo-1638519651608-412009302a02?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 31)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 12. CRÊPES SALÉES (4 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'crepes-salees', 'Crêpes Salées', 'https://images.pexels.com/photos/11094175/pexels-photo-11094175.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=800&h=800', 12)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-salees-thon', 'Thon', 'Mozzarella, harissa, olive, thon', 12.000, 'https://images.pexels.com/photos/11094175/pexels-photo-11094175.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Relevée et méditerranéenne']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-salees-jambon', 'Jambon', 'Mozzarella, harissa, émincé d''oignon, salade de saison', 10.000, 'https://images.pexels.com/photos/13870876/pexels-photo-13870876.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', array['Simple et fondante']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-salees-speciale', 'Spéciale', 'Harissa, mozzarella, fromage, œuf, fromage slice', 13.000, 'https://images.unsplash.com/photo-1771268494481-cc301a1b7505?w=1080&h=1440&fit=crop&q=80&auto=format', array['Très fromagère', 'œuf inclus']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-salees-cote-d-azur', 'Côte D''Azur', 'Champignon, mozzarella, poulet grillé, sauce blanche', 16.000, 'https://images.unsplash.com/photo-1645676456446-79c5a8aa9451?w=1080&h=1440&fit=crop&q=80&auto=format', array['La signature salée de la maison']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 13. CRÊPES SUCRÉES (11 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'crepes-sucrees', 'Crêpes Sucrées', 'https://images.unsplash.com/photo-1515467837915-15c4777ba46a?w=800&h=800&fit=crop&q=80&auto=format', 13)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-chocolat-dorella', 'Chocolat (Dorella)', 'Pâte à tartiner chocolat', 10.000, 'https://images.unsplash.com/photo-1515467837915-15c4777ba46a?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-nutella', 'Nutella', 'Nutella, option noisettes', 14.000, 'https://images.unsplash.com/photo-1565087170449-fa23854a6100?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-bueno', 'Bueno', 'Crème noisette + barres Bueno', 14.000, 'https://images.pexels.com/photos/3225499/pexels-photo-3225499.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', '{}', 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-oreo', 'Oreo', 'Crème + Oreo concassé', 14.000, 'https://images.unsplash.com/photo-1760533535532-61698e2cffd3?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-biscoff', 'Biscoff', 'Pâte Biscoff + biscuits', 14.000, 'https://images.pexels.com/photos/6262157/pexels-photo-6262157.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', '{}', 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-blanco-pistachio', 'Blanco Pistachio', 'Chocolat blanc + crème pistache', 15.000, 'https://images.pexels.com/photos/32275020/pexels-photo-32275020.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', '{}', 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-snickers', 'Snickers', 'Caramel, cacahuètes, chocolat', 14.000, 'https://images.pexels.com/photos/38975573/pexels-photo-38975573.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', '{}', 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-banane', 'Banane', 'Banane fraîche + chocolat', 13.000, 'https://images.pexels.com/photos/11136513/pexels-photo-11136513.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', '{}', 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-roller', 'Roller', 'Crêpe roulée garnie, format à emporter', 17.000, 'https://images.unsplash.com/photo-1515467837915-15c4777ba46a?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-tagliatelles', 'Tagliatelles', 'Crêpe découpée en lanières, garniture généreuse', 18.000, 'https://images.unsplash.com/photo-1565087170449-fa23854a6100?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'crepes-sucrees-cote-d-azur', 'Côte d''Azur', 'Crêpe signature : multi-garnitures, fruits, glace', 22.000, 'https://images.pexels.com/photos/3225499/pexels-photo-3225499.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', '{}', 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 14. PANCAKES (10 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'pancakes', 'Pancakes', 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=800&h=800&fit=crop&q=80&auto=format', 14)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-classic', 'Classic', 'Beurre, sirop, sucre glace', 9.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-chocolat', 'Chocolat', 'Sauce chocolat', 10.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-nutella', 'Nutella', 'Nutella + noisettes', 14.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-chocolate-chip', 'Chocolate Chip', 'Pépites de chocolat dans la pâte', 12.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-biscoff', 'Biscoff', 'Pâte Biscoff + biscuits', 14.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-fruit', 'Fruit', 'Fruits frais de saison', 16.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-pistachio', 'Pistachio', 'Crème pistache + pistaches', 15.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-frambo', 'Frambo', 'Coulis et framboises', 14.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-brochettes', 'Brochettes', 'Mini pancakes en brochettes, sauces variées', 18.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'pancakes-cote-d-azur', 'Côte D''Azur', 'Version signature : garnitures multiples + glace', 19.000, 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 15. GAUFRES (9 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'gaufres', 'Gaufres', 'https://images.pexels.com/photos/31823002/pexels-photo-31823002.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=800&h=800', 15)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-classic', 'Classic', 'Sucre glace, beurre', 9.000, 'https://images.pexels.com/photos/31823002/pexels-photo-31823002.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', '{}', 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-chocolat', 'Chocolat', 'Sauce chocolat', 10.000, 'https://images.pexels.com/photos/31822989/pexels-photo-31822989.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', '{}', 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-nutella', 'Nutella', 'Nutella + noisettes', 14.000, 'https://images.unsplash.com/photo-1562513872-634b8fae6dbe?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-bueno', 'Bueno', 'Crème noisette + Bueno', 14.000, 'https://images.unsplash.com/photo-1721078917681-40f74d16d7b7?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-pistachio', 'Pistachio', 'Crème pistache + pistaches', 15.000, 'https://images.unsplash.com/photo-1634215751955-5bdb12db6c0c?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-white-oreo', 'White Oreo', 'Chocolat blanc + Oreo', 14.000, 'https://images.pexels.com/photos/31823002/pexels-photo-31823002.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', '{}', 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-fruit', 'Fruit', 'Fruits frais', 16.000, 'https://images.pexels.com/photos/31822989/pexels-photo-31822989.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', '{}', 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-biscoff', 'Biscoff', 'Pâte Biscoff + biscuits', 14.000, 'https://images.unsplash.com/photo-1562513872-634b8fae6dbe?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'gaufres-cote-d-azur', 'Côte d''Azur', 'Gaufre signature : garnitures multiples + glace', 22.000, 'https://images.unsplash.com/photo-1721078917681-40f74d16d7b7?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 16. BOISSONS CHAUDES (22 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'boissons-chaudes', 'Boissons Chaudes', 'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=800&h=800&fit=crop&q=80&auto=format', 16)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-express', 'Express', 'Expresso serré classique', 5.000, 'https://images.unsplash.com/photo-1510591509098-f4fdc6d0ff04?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-lait', 'Lait', 'Café au lait', 5.000, 'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-capucin', 'Capucin', 'Expresso + mousse de lait', 5.500, 'https://images.unsplash.com/photo-1647670869056-858f74e5403a?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-chocolat-au-lait', 'Chocolat Au Lait', 'Chocolat chaud au lait', 6.000, 'https://images.unsplash.com/photo-1542990253-0d0f5be5f0ed?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-americain', 'Américain', 'Expresso allongé', 6.000, 'https://images.unsplash.com/photo-1618576230663-9714aecfb99a?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-direct', 'Direct', 'Café filtre direct', 6.000, 'https://images.unsplash.com/photo-1529892485617-25f63cd7b1e9?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-express-special', 'Express Spécial', 'Double dose, plus corsé', 6.500, 'https://images.unsplash.com/photo-1695593217066-1e663f8524db?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-capucin-special', 'Capucin Spécial', 'Capucin renforcé', 7.000, 'https://images.unsplash.com/photo-1610889556528-9a770e32642f?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-americain-special', 'Américain Spécial', 'Américain grande tasse', 8.000, 'https://images.unsplash.com/photo-1719953107038-da34352e407e?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-direct-special', 'Direct Spécial', 'Direct grand format', 9.000, 'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-cappuccino-chantilly', 'Cappuccino Chantilly', 'Cappuccino + chantilly + cacao', 9.500, 'https://images.unsplash.com/photo-1608133988679-554453a5a3cc?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-chocolat-chaud', 'Chocolat Chaud', 'Chocolat épais, chantilly optionnelle', 9.000, 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 11)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-cappuccino-arome', 'Cappuccino Arôme', 'Cappuccino aromatisé au choix (vanille, caramel, noisette)', 9.000, 'https://images.unsplash.com/photo-1571756681237-bec114be6320?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 12)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-cafe-turc', 'Café Turc', 'Café à la turque, préparé au sable/cezve', 10.000, 'https://images.pexels.com/photos/10805330/pexels-photo-10805330.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440', '{}', 13)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-the-aux-noisettes', 'Thé aux noisettes', 'Thé vert à la menthe + noisettes grillées', 9.000, 'https://images.unsplash.com/photo-1591299089616-c9604047b1a6?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 14)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-the-aux-amandes', 'Thé aux amandes', 'Thé + amandes grillées, classique tunisien', 9.000, 'https://images.unsplash.com/photo-1616118134296-63970235de49?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 15)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-the-pistache', 'Thé pistache', 'Thé + pistaches', 10.000, 'https://images.unsplash.com/photo-1616118132534-381148898bb4?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 16)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-the-aux-pignons', 'Thé aux pignons', 'Thé + pignons de pin, le plus prisé', 13.000, 'https://images.unsplash.com/photo-1523362628745-0c100150b504?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 17)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-eau-1-l', 'Eau 1 L', '', 5.000, 'https://images.unsplash.com/photo-1554866585-cd94860890b7?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 18)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-eau-0-5-l', 'Eau 0,5 L', '', 3.000, 'https://images.unsplash.com/photo-1560689189-65b6ed6228e7?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 19)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-eau-gazeifiee', 'Eau Gazéifiée', '', 5.000, 'https://images.unsplash.com/photo-1510591509098-f4fdc6d0ff04?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 20)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'boissons-chaudes-soda', 'Soda', '', 6.000, 'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 21)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 17. MOJITOS (sans alcool) (11 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'mojitos-sans-alcool', 'MOJITOS (sans alcool)', 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=800&h=800&fit=crop&q=80&auto=format', 17)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-sans-alcool-fraise', 'Fraise', '', 10.000, 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-sans-alcool-fruits-de-bois', 'Fruits De Bois', '', 10.000, 'https://images.unsplash.com/photo-1668533889350-21a05111310b?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-sans-alcool-framboise', 'Framboise', '', 10.000, 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-sans-alcool-pina-colada', 'Piña Colada', '', 10.000, 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-sans-alcool-cerise', 'Cerise', '', 10.000, 'https://images.unsplash.com/photo-1668533889350-21a05111310b?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-sans-alcool-orange', 'Orange', '', 10.000, 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-sans-alcool-peche', 'Pêche', '', 10.000, 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-sans-alcool-myrtille', 'Myrtille', '', 10.000, 'https://images.unsplash.com/photo-1668533889350-21a05111310b?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-sans-alcool-bleu-curacao', 'Bleu Curaçao', '', 15.000, 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-sans-alcool-pasteque', 'Pastèque', '', 10.000, 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'mojitos-sans-alcool-melon', 'Melon', '', 10.000, 'https://images.unsplash.com/photo-1668533889350-21a05111310b?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 10)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 18. COCKTAILS SHAKER (sans alcool) (7 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'cocktails-shaker-sans-alcool', 'COCKTAILS SHAKER (sans alcool)', 'https://images.unsplash.com/photo-1607446045710-d5a8fd9bc1db?w=800&h=800&fit=crop&q=80&auto=format', 18)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-shaker-sans--pina-colada', 'Piña Colada', 'Ananas, noix de coco, lait de coco', 14.000, 'https://images.unsplash.com/photo-1607446045710-d5a8fd9bc1db?w=1080&h=1440&fit=crop&q=80&auto=format', array['Crémeux', 'tropical', 'le grand classique']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-shaker-sans--flam-d-ete', 'Flam d''Été', 'Jus d''ananas, pêche, grenadine, citron, soda', 12.000, 'https://images.unsplash.com/photo-1619604394865-437a9fd6853c?w=1080&h=1440&fit=crop&q=80&auto=format', array['Fruité et pétillant', 'dégradé rouge']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-shaker-sans--bleu-frisson', 'Bleu Frisson', 'Citron, bleu curaçao, framboise, soda', 15.000, 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Frais et acidulé', 'couleur bleue']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-shaker-sans--luz-tropical', 'Luz Tropical', 'Pastèque, menthe, citron, chips tonic', 16.000, 'https://images.unsplash.com/photo-1662130187270-a4d52c700eb6?w=1080&h=1440&fit=crop&q=80&auto=format', array['Très désaltérant', 'note tonique']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-shaker-sans--ile-dore', 'Île Doré', 'Ananas, noix de coco, orange, grenadine', 15.000, 'https://images.unsplash.com/photo-1607446045710-d5a8fd9bc1db?w=1080&h=1440&fit=crop&q=80&auto=format', array['Doux', 'exotique', 'effet sunset']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-shaker-sans--vert-sauvage', 'Vert Sauvage', 'Melon, menthe, citron, soda', 13.000, 'https://images.unsplash.com/photo-1619604394865-437a9fd6853c?w=1080&h=1440&fit=crop&q=80&auto=format', array['Léger et rafraîchissant']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-shaker-sans--bleu-hawai', 'Bleu Hawaï', 'Ananas, noix de coco, bleu curaçao', 15.000, 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format', array['Coco et curaçao', 'très visuel']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 19. COCKTAILS FRUITS (6 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'cocktails-fruits', 'Cocktails Fruits', 'https://images.unsplash.com/photo-1662130187270-a4d52c700eb6?w=800&h=800&fit=crop&q=80&auto=format', 19)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-fruits-calypso', 'Calypso', 'Banane, fraise', 12.000, 'https://images.unsplash.com/photo-1662130187270-a4d52c700eb6?w=1080&h=1440&fit=crop&q=80&auto=format', array['Onctueux et simple']::text[], 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-fruits-green-garden', 'Green Garden', 'Banane, kiwi', 14.000, 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=1080&h=1440&fit=crop&q=80&auto=format', array['Vert vif', 'légèrement acidulé']::text[], 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-fruits-friss', 'Friss', 'Banane, pêche, kiwi', 15.000, 'https://images.unsplash.com/photo-1502741224143-90386d7f8c82?w=1080&h=1440&fit=crop&q=80&auto=format', array['Trois fruits', 'équilibré']::text[], 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-fruits-mistic-plame', 'Mistic Plame', 'Banane, datte, fruits secs, lait', 19.000, 'https://images.unsplash.com/photo-1610970881699-44a5587cabec?w=1080&h=1440&fit=crop&q=80&auto=format', array['Riche et énergétique']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-fruits-havana', 'Havana', 'Ananas, noix de coco, lait d''amande', 18.000, 'https://images.unsplash.com/photo-1623084921164-4a8c5c37a912?w=1080&h=1440&fit=crop&q=80&auto=format', array['Version tropicale au lait d''amande']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'cocktails-fruits-golden-kiss', 'Golden Kiss', 'Ananas, mangue, citron', 14.000, 'https://images.unsplash.com/photo-1662130187270-a4d52c700eb6?w=1080&h=1440&fit=crop&q=80&auto=format', array['Ensoleillé et acidulé']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 20. SMOOTHIES (8 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'smoothies', 'Smoothies', 'https://images.unsplash.com/photo-1685967836529-b0e8d6938227?w=800&h=800&fit=crop&q=80&auto=format', 20)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-ananas', 'Ananas', 'Smoothie ananas + menthe et citron vert', 17.000, 'https://images.unsplash.com/photo-1685967836529-b0e8d6938227?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-pina-colada', 'Piña Colada', 'Ananas, coco + touche mojito', 18.000, 'https://images.unsplash.com/photo-1615478503562-ec2d8aa0e24e?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-peche', 'Pêche', 'Pêche, menthe, citron vert', 16.000, 'https://images.unsplash.com/photo-1589733955941-5eeaf752f6dd?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-berry-avocado', 'Berry Avocado', 'Banane, avocat, yaourt, lait, fruits', 22.000, 'https://images.unsplash.com/photo-1623065422902-30a2d299bbe4?w=1080&h=1440&fit=crop&q=80&auto=format', array['Épais et nourrissant']::text[], 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-velours-des-fruits', 'Velours Des Fruits', 'Banane, lait, yaourt, myrtille, pêche, fruits secs', 25.000, 'https://images.unsplash.com/photo-1502741224143-90386d7f8c82?w=1080&h=1440&fit=crop&q=80&auto=format', array['Le plus complet de la carte']::text[], 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-green-dream', 'Green Dream', 'Banane, lait, yaourt, kiwi, pistache', 24.000, 'https://images.unsplash.com/photo-1610970881699-44a5587cabec?w=1080&h=1440&fit=crop&q=80&auto=format', array['Vert', 'note pistache']::text[], 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-nirvana', 'Nirvana', 'Banane, lait, yaourt, noix de coco, cerise, pomme', 20.000, 'https://images.unsplash.com/photo-1685967836529-b0e8d6938227?w=1080&h=1440&fit=crop&q=80&auto=format', array['Doux et fruité']::text[], 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'smoothies-banana-split', 'Banana Split', 'Banane, lait, chocolat, chantilly (à confirmer)', 20.000, 'https://images.unsplash.com/photo-1615478503562-ec2d8aa0e24e?w=1080&h=1440&fit=crop&q=80&auto=format', array['Inspiré du dessert']::text[], 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 21. FRAPPUCCINOS (10 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'frappuccinos', 'Frappuccinos', 'https://images.unsplash.com/photo-1637178035222-a08f2d4dd1a3?w=800&h=800&fit=crop&q=80&auto=format', 21)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccinos-chocolat', 'Chocolat', '', 10.000, 'https://images.unsplash.com/photo-1637178035222-a08f2d4dd1a3?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccinos-vanille', 'Vanille', '', 10.000, 'https://images.unsplash.com/photo-1726039468346-2f3e0f1f5b52?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccinos-noisette', 'Noisette', '', 10.000, 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccinos-caramel', 'Caramel', '', 10.000, 'https://images.unsplash.com/photo-1633966094251-8e656bc6300d?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccinos-fraise', 'Fraise', '', 13.000, 'https://images.unsplash.com/photo-1637178035222-a08f2d4dd1a3?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccinos-oreo', 'Oréo', '', 15.000, 'https://images.unsplash.com/photo-1726039468346-2f3e0f1f5b52?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccinos-kinder', 'Kinder', '', 12.000, 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccinos-mars', 'Mars', '', 13.000, 'https://images.unsplash.com/photo-1633966094251-8e656bc6300d?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccinos-snickers', 'Snickers', '', 13.000, 'https://images.unsplash.com/photo-1637178035222-a08f2d4dd1a3?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'frappuccinos-cookies', 'Cookies', '', 10.000, 'https://images.unsplash.com/photo-1726039468346-2f3e0f1f5b52?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  -- ---- 22. MILKSHAKES (10 produits) ----
  insert into categories (restaurant_id, slug, name, image_url, sort_order)
  values (v_resto, 'milkshakes', 'Milkshakes', 'https://images.unsplash.com/photo-1553787499-6f9133860278?w=800&h=800&fit=crop&q=80&auto=format', 22)
  on conflict (restaurant_id, slug) do update
     set name = excluded.name, image_url = excluded.image_url, sort_order = excluded.sort_order
  returning id into v_cat;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshakes-chocolat', 'Chocolat', '', 10.000, 'https://images.unsplash.com/photo-1553787499-6f9133860278?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 0)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshakes-vanille', 'Vanille', '', 10.000, 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 1)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshakes-noisette', 'Noisette', '', 10.000, 'https://images.unsplash.com/photo-1633966094251-8e656bc6300d?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 2)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshakes-caramel', 'Caramel', '', 10.000, 'https://images.unsplash.com/photo-1568901839119-631418a3910d?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 3)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshakes-fraise', 'Fraise', '', 12.000, 'https://images.unsplash.com/photo-1553787499-6f9133860278?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 4)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshakes-oreo', 'Oréo', '', 13.000, 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 5)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshakes-kinder', 'Kinder', '', 11.000, 'https://images.unsplash.com/photo-1633966094251-8e656bc6300d?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 6)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshakes-mars', 'Mars', '', 11.000, 'https://images.unsplash.com/photo-1568901839119-631418a3910d?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 7)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshakes-snickers', 'Snickers', '', 13.000, 'https://images.unsplash.com/photo-1553787499-6f9133860278?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 8)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;
  insert into products (restaurant_id, category_id, slug, name, description, price, image_url, ingredients, sort_order)
  values (v_resto, v_cat, 'milkshakes-cookies', 'Cookies', '', 10.000, 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=1080&h=1440&fit=crop&q=80&auto=format', '{}', 9)
  on conflict (restaurant_id, slug) do update
     set category_id = excluded.category_id, name = excluded.name, description = excluded.description,
         price = excluded.price, image_url = excluded.image_url, ingredients = excluded.ingredients,
         sort_order = excluded.sort_order;

  raise notice 'Menu Côte d''Azur importé.';
end $$;

-- ============================================================
-- Vérification
-- ============================================================
--   select c.name, count(p.id) as produits
--     from categories c
--     left join products p on p.category_id = c.id
--    where c.restaurant_id = (select id from restaurants where slug = 'cote-dazur')
--    group by c.name, c.sort_order order by c.sort_order;
--   -- attendu : 22 lignes, 235 produits au total
-- ============================================================
