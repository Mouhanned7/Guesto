-- =============================================================================
--  CANARI — NETTOYAGE DES NOMS DE PRODUITS + TYPES AU CHOIX
-- =============================================================================
--  Généré depuis l'export du menu réel (102 produits, 26 noms à corriger).
--  À exécuter dans le SQL Editor de Supabase, APRÈS supabase/product-variants.sql
--  (la colonne `products.variants` doit exister).
--
--  Deux corrections distinctes :
--    1. OPTIONS  — le choix vivait dans le nom (« Milkshake aux choix
--       (fraise / chocolat / Oréo…) ») : nom raccourci + `variants` remplis.
--       Le client choisira son type dans l'app, le choix partira dans
--       order_items.note jusqu'à la cuisine.
--    2. INGRÉDIENTS — la recette vivait dans le nom (« Cheese-me Burger
--       (steak de bœuf, sauce fromage, …) ») : nom raccourci, recette déplacée
--       en description et en ingrédients — SANS écraser une description ou des
--       ingrédients déjà saisis.
--
--  Chaque UPDATE cible l'id exact du produit ET le restaurant Canari :
--  rejouable sans risque, inoffensif sur les autres restaurants.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 1. OPTIONS → types au choix (variants)
-- ---------------------------------------------------------------------------
-- « Milkshake aux choix (fraise / chocolat / Oréo…) »
-- Le « … » du nom d'origine suggère d'autres parfums : complétez la liste.
update products set
  name = 'Milkshake',
  variants = array['Fraise', 'Chocolat', 'Oréo']
where id = 'e658e330-f02b-426a-a404-62be805ce614' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Pancakes aux choix »
-- Parfums PRÉSUMÉS (le nom d'origine ne les listait pas) — À AJUSTER.
update products set
  name = 'Pancakes',
  variants = array['Nutella', 'Chocolat', 'Caramel', 'Spéculoos']
where id = 'cbdaa9cd-8b22-4497-948b-49dd5f7a2a03' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Chicha Normal (pomme, sheikh money, love, menthe…) »
-- Goûts repris du nom d'origine ; complétez si besoin (« … »).
update products set
  name = 'Chicha Normal',
  variants = array['Pomme', 'Sheikh money', 'Love', 'Menthe']
where id = '5d89bd6a-a9df-4a1e-b76f-54dd709f3946' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Noisette / Nutella / Spéculoos / Caramel »
-- Le nom ÉTAIT la liste des choix.
update products set
  name = 'Supplément au choix',
  variants = array['Noisette', 'Nutella', 'Spéculoos', 'Caramel']
where id = '4efd2ff1-bc6d-402e-9cb0-daa495747444' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Pizza thon ou jambon »
-- Menu Kids — le « ou » du nom devient un vrai choix.
update products set
  name = 'Pizza',
  variants = array['Thon', 'Jambon']
where id = 'bd011ba3-6423-4ffe-99e1-121d1af1cf7e' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Autres candidats aux types au choix — goûts/parfums NON listés dans le menu
-- d'origine : décommentez et complétez avec les vrais choix du restaurant.
-- Parfums de glace — ex. Vanille, Chocolat, Fraise, Pistache
-- update products set variants = array['…'] where id = '3bbd61ec-eda4-4573-8eb4-c359335e80f6' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';  -- 1 boule
-- Parfums de glace (les DEUX lignes « 2 boules » : Glace et Glace à l'italienne)
-- update products set variants = array['…'] where id = '25e9f2f7-1c34-439f-aa97-6e04f0e7f124' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';  -- 2 boules
-- Parfums de glace (les DEUX lignes « 2 boules » : Glace et Glace à l'italienne)
-- update products set variants = array['…'] where id = 'ce7d67bb-6a40-4740-a992-dd17db94a585' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';  -- 2 boules
-- Parfums de glace
-- update products set variants = array['…'] where id = '3e3e67ab-80b4-4118-86e0-4b033d30ff55' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';  -- 3 boules
-- Parfums de glace
-- update products set variants = array['…'] where id = '517d10e7-dae5-4b2c-890d-346702c3c517' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';  -- 3 boules
-- Ex. Coca-Cola, Fanta, Boga, Apla
-- update products set variants = array['…'] where id = 'd7777b3c-5d36-45a6-bac4-d506d67460df' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';  -- soda
-- Ex. Red Bull, Monster
-- update products set variants = array['…'] where id = '2462046a-194c-48a4-983a-595fa5382f6a' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';  -- Boissons énergitique
-- Goûts de chicha
-- update products set variants = array['…'] where id = '814b027f-9f08-4789-85dc-e6f82ce2ebff' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';  -- Chicha Kaloud
-- Goûts de chicha
-- update products set variants = array['…'] where id = '8098c03e-104c-4eb9-b524-d0b62620d262' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';  -- Chicha Quasar
-- Goûts de chicha
-- update products set variants = array['…'] where id = 'cbf1831e-4d83-4aeb-9326-575328e87bda' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';  -- Chicha Glaçon
-- Goûts de chicha
-- update products set variants = array['…'] where id = 'd67da334-066b-428a-a66b-3d9e75657032' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';  -- Chicha Turque

-- ---------------------------------------------------------------------------
-- 2. INGRÉDIENTS sortis du nom
--    Nom raccourci ; la recette rejoint `description` (si vide) et
--    `ingredients` (si vide) — l'app client les affiche déjà joliment.
-- ---------------------------------------------------------------------------
-- « À la crème (sauce blanche, escalope marinée, oignons caramélisés, mozzarella artisanale) »
update products set
  name = 'À la crème',
  description = coalesce(nullif(description, ''), 'Sauce blanche, escalope marinée, oignons caramélisés, mozzarella artisanale'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Sauce blanche', 'Escalope marinée', 'Oignons caramélisés', 'Mozzarella artisanale'] else ingredients end
where id = '6e074d23-a158-4086-a42d-d184f7e87721' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Blueberry (jus de fraise, banane, fruits de bois, yaourt, menthe) »
update products set
  name = 'Blueberry',
  description = coalesce(nullif(description, ''), 'Jus de fraise, banane, fruits de bois, yaourt, menthe'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Jus de fraise', 'Banane', 'Fruits de bois', 'Yaourt', 'Menthe'] else ingredients end
where id = 'c60b3017-05c5-494e-bbdb-3a741469f405' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Cheese-me Burger (steak de bœuf, sauce fromage, sauce burger, cheddar, emental, gruyère, laitue, tomate, oignons caramélisés, crème parmesan, frites) »
update products set
  name = 'Cheese-me Burger',
  description = coalesce(nullif(description, ''), 'Steak de bœuf, sauce fromage, sauce burger, cheddar, emental, gruyère, laitue, tomate, oignons caramélisés, crème parmesan, frites'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Steak de bœuf', 'Sauce fromage', 'Sauce burger', 'Cheddar', 'Emental', 'Gruyère', 'Laitue', 'Tomate', 'Oignons caramélisés', 'Crème parmesan', 'Frites'] else ingredients end
where id = '391915f4-47c8-49ea-b64d-1a8ad33719ec' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Chicken Burger (escalope de poulet panné, sauce burger, sauce fromage, ketchup, frites) »
update products set
  name = 'Chicken Burger',
  description = coalesce(nullif(description, ''), 'Escalope de poulet panné, sauce burger, sauce fromage, ketchup, frites'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Escalope de poulet panné', 'Sauce burger', 'Sauce fromage', 'Ketchup', 'Frites'] else ingredients end
where id = '69ed062b-946f-4784-907f-712bd0f46b33' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Classique (sauces au choix, escalope, jambon, champignon, mozzarella artisanale) »
update products set
  name = 'Classique',
  description = coalesce(nullif(description, ''), 'Sauces au choix, escalope, jambon, champignon, mozzarella artisanale'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Sauces au choix', 'Escalope', 'Jambon', 'Champignon', 'Mozzarella artisanale'] else ingredients end
where id = '028f2ed6-fc59-4ad4-a60f-1aa195805f7f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Crêpe Chikina (fromage, escalope marinée, oignons caramélisés, sauce blanche) »
update products set
  name = 'Crêpe Chikina',
  description = coalesce(nullif(description, ''), 'Fromage, escalope marinée, oignons caramélisés, sauce blanche'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Fromage', 'Escalope marinée', 'Oignons caramélisés', 'Sauce blanche'] else ingredients end
where id = 'cc5b2031-9ea6-465e-a730-13fb39275925' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Crêpe Chocolat Dubai (pistache, kunafa, chocolat noisette, pâte pistache) »
update products set
  name = 'Crêpe Chocolat Dubai',
  description = coalesce(nullif(description, ''), 'Pistache, kunafa, chocolat noisette, pâte pistache'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Pistache', 'Kunafa', 'Chocolat noisette', 'Pâte pistache'] else ingredients end
where id = '02327491-46e0-4fb3-af90-5d38051bfb73' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Crêpe Ferrero Rocher (chocolat Ferrero, noisette concassée, pâte noisette) »
update products set
  name = 'Crêpe Ferrero Rocher',
  description = coalesce(nullif(description, ''), 'Chocolat ferrero, noisette concassée, pâte noisette'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Chocolat ferrero', 'Noisette concassée', 'Pâte noisette'] else ingredients end
where id = 'b3230635-47fd-4688-9d1d-5cc9e679234f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Crêpe Jambon (sauce béchamel, jambon, fromage, laitue, tomate) »
update products set
  name = 'Crêpe Jambon',
  description = coalesce(nullif(description, ''), 'Sauce béchamel, jambon, fromage, laitue, tomate'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Sauce béchamel', 'Jambon', 'Fromage', 'Laitue', 'Tomate'] else ingredients end
where id = 'c6020759-382d-46fb-a297-55ee6f1a65ac' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Crêpe Lasagne (fromage, viande hachée, sauce béchamel, sauce rouge) »
update products set
  name = 'Crêpe Lasagne',
  description = coalesce(nullif(description, ''), 'Fromage, viande hachée, sauce béchamel, sauce rouge'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Fromage', 'Viande hachée', 'Sauce béchamel', 'Sauce rouge'] else ingredients end
where id = '4c9ca364-0e1e-46aa-9420-9b74c65aff57' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Crêpe Pistache (Nutella, crème pistache, pistaches concassées, crème mousseline) »
update products set
  name = 'Crêpe Pistache',
  description = coalesce(nullif(description, ''), 'Nutella, crème pistache, pistaches concassées, crème mousseline'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Nutella', 'Crème pistache', 'Pistaches concassées', 'Crème mousseline'] else ingredients end
where id = '14971e8e-bca9-4443-84b1-6096fc949190' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Crêpe Pizza (thon, mozzarella, sauce tomate, basilic, olive) »
update products set
  name = 'Crêpe Pizza',
  description = coalesce(nullif(description, ''), 'Thon, mozzarella, sauce tomate, basilic, olive'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Thon', 'Mozzarella', 'Sauce tomate', 'Basilic', 'Olive'] else ingredients end
where id = 'ec356506-8644-47de-b781-4118b4c7c9dc' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Crêpe Tunisienne (fromage, thon, œuf, harissa) »
update products set
  name = 'Crêpe Tunisienne',
  description = coalesce(nullif(description, ''), 'Fromage, thon, œuf, harissa'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Fromage', 'Thon', 'Œuf', 'Harissa'] else ingredients end
where id = '2f442b16-c626-4b68-95af-f2d7cf82da64' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Crêpe Whity (Crunchy) (chocolat blanc, crème crunchy, noisette) »
update products set
  name = 'Crêpe Whity (Crunchy)',
  description = coalesce(nullif(description, ''), 'Chocolat blanc, crème crunchy, noisette'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Chocolat blanc', 'Crème crunchy', 'Noisette'] else ingredients end
where id = 'd0113c4e-7e2d-4781-b287-a8d8d9e33e03' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Delicious Smoothie (banane, kiwi, dattes, fraise, yaourt) »
update products set
  name = 'Delicious Smoothie',
  description = coalesce(nullif(description, ''), 'Banane, kiwi, dattes, fraise, yaourt'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Banane', 'Kiwi', 'Dattes', 'Fraise', 'Yaourt'] else ingredients end
where id = '29880294-0224-4ef2-aff0-cdc8004f9cbe' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Gaufre Glacée (boule de glace vanille, chocolat noisette, caramel, noisettes concassées) »
update products set
  name = 'Gaufre Glacée',
  description = coalesce(nullif(description, ''), 'Boule de glace vanille, chocolat noisette, caramel, noisettes concassées'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Boule de glace vanille', 'Chocolat noisette', 'Caramel', 'Noisettes concassées'] else ingredients end
where id = '08495142-57aa-46a8-949b-8b7ee578f329' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Gaufre Jambon (laitue, jambon, fromage, tomate, harissa) »
update products set
  name = 'Gaufre Jambon',
  description = coalesce(nullif(description, ''), 'Laitue, jambon, fromage, tomate, harissa'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Laitue', 'Jambon', 'Fromage', 'Tomate', 'Harissa'] else ingredients end
where id = '56872f16-6ffa-4e40-b6e9-c2080f25c4ae' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Gaufre Oreo (Nutella, biscuit Oréo, chocolat blanc) »
update products set
  name = 'Gaufre Oreo',
  description = coalesce(nullif(description, ''), 'Nutella, biscuit oréo, chocolat blanc'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Nutella', 'Biscuit oréo', 'Chocolat blanc'] else ingredients end
where id = 'b27d0b62-1b4d-41f6-88d2-32050a170258' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Gaufre Snickers (pâte Snickers, chocolat Snickers, cacahuète, caramel »
update products set
  name = 'Gaufre Snickers',
  description = coalesce(nullif(description, ''), 'Pâte snickers, chocolat snickers, cacahuète, caramel'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Pâte snickers', 'Chocolat snickers', 'Cacahuète', 'Caramel'] else ingredients end
where id = '00191d57-c074-45af-95b6-53a630a493d9' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Jwejem (fruits de saison, fruits secs, miel bio, yaourt crème chantilly) »
update products set
  name = 'Jwejem',
  description = coalesce(nullif(description, ''), 'Fruits de saison, fruits secs, miel bio, yaourt crème chantilly'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Fruits de saison', 'Fruits secs', 'Miel bio', 'Yaourt crème chantilly'] else ingredients end
where id = '21e3aaa0-3150-4c20-9134-808b9a118161' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Mexicaine (sauces au choix, légumes grillés, champignon, escalope, mozzarella artisanale) »
update products set
  name = 'Mexicaine',
  description = coalesce(nullif(description, ''), 'Sauces au choix, légumes grillés, champignon, escalope, mozzarella artisanale'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Sauces au choix', 'Légumes grillés', 'Champignon', 'Escalope', 'Mozzarella artisanale'] else ingredients end
where id = '84d82fd2-8e23-4b43-9616-a5043914c984' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Steak Burger (steak de bœuf, sauce fromage, ketchup, sauce burger, tomate, laitue, frites) »
update products set
  name = 'Steak Burger',
  description = coalesce(nullif(description, ''), 'Steak de bœuf, sauce fromage, ketchup, sauce burger, tomate, laitue, frites'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Steak de bœuf', 'Sauce fromage', 'Ketchup', 'Sauce burger', 'Tomate', 'Laitue', 'Frites'] else ingredients end
where id = '9b4c08d8-ca7b-4f46-9a96-4bf06e8c5e2f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- « Sunshine Smoothie (pêche, banane, melon, jus d'orange, yaourt) »
update products set
  name = 'Sunshine Smoothie',
  description = coalesce(nullif(description, ''), 'Pêche, banane, melon, jus d''orange, yaourt'),
  ingredients = case when ingredients is null or cardinality(ingredients) = 0
                     then array['Pêche', 'Banane', 'Melon', 'Jus d''orange', 'Yaourt'] else ingredients end
where id = 'abe7a081-011e-40bb-81c3-7a0db79eac5a' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- =============================================================================
--  Vérification
-- =============================================================================
--  Plus aucun nom à parenthèses-liste, et les types en place :
--    select name, variants, left(coalesce(description,''), 40) as description
--      from products
--     where restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
--       and (variants is not null or name like '%(%')
--     order by name;
--
--  Rien d'autre n'a bougé :
--    select count(*) from products
--     where restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';   -- doit rester 102
-- =============================================================================
