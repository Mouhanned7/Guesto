-- =============================================================================
--  CANARI — IMAGES DES 26 CATÉGORIES DU MENU
-- =============================================================================
--  Aucune catégorie n'avait d'image : l'accueil client affichait une pastille
--  avec l'initiale. Chaque catégorie reçoit ici la photo — DÉJÀ VÉRIFIÉE
--  VISUELLEMENT par le pipeline produits (canari-photos.sql) — d'un de ses
--  propres plats, recadrée au CARRÉ 800×800 : le format des tuiles de
--  catégories de l'app client.
--
--  SEUL `image_url` change — le nom, l'ordre et l'emoji restent intacts.
--  Chaque UPDATE cible l'id exact + le restaurant Canari : rejouable,
--  sans effet ailleurs.
-- =============================================================================

-- Baguette farcie — photo du produit « Classique »
update categories set
  image_url = 'https://images.unsplash.com/photo-1550507992-eb63ffee0847?w=800&h=800&fit=crop&q=80&auto=format'
where id = '29989fd2-97d4-458d-828f-f0c1288bb866' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Crêpes — photo du produit « Crêpe Jambon »
update categories set
  image_url = 'https://images.pexels.com/photos/11094175/pexels-photo-11094175.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=800&h=800'
where id = 'd7ca3529-ba85-46d1-a8e5-9cc1799ec7ed' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Crêpes Sucrées — photo du produit « Crêpe Chocolat »
update categories set
  image_url = 'https://images.unsplash.com/photo-1565087170449-fa23854a6100?w=800&h=800&fit=crop&q=80&auto=format'
where id = 'de734269-eb0d-421a-94f0-9dce8a42c562' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Desserts — photo du produit « Tiramisu »
update categories set
  image_url = 'https://images.unsplash.com/photo-1571877227200-a0d98ea607e9?w=800&h=800&fit=crop&q=80&auto=format'
where id = 'b161d833-154a-44d8-b2f3-3aefe93c6e45' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Douceurs & Glaces — photo du produit « Banana Split »
update categories set
  image_url = 'https://images.unsplash.com/photo-1657225953401-5f95007fc8e0?w=800&h=800&fit=crop&q=80&auto=format'
where id = 'd4019174-fe49-4851-8817-e6747159be1e' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Frappucino — photo du produit « Classic »
update categories set
  image_url = 'https://images.unsplash.com/photo-1637178035222-a08f2d4dd1a3?w=800&h=800&fit=crop&q=80&auto=format'
where id = '5775ac4d-fe59-4e36-a4f6-d9247b1fdeb2' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Gaufres — photo du produit « Gaufre Jambon »
update categories set
  image_url = 'https://images.pexels.com/photos/31823002/pexels-photo-31823002.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=800&h=800'
where id = 'f1795662-35a5-49ab-942b-3c9beeb0d1b1' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Gaufres Sucrées — photo du produit « Gaufre Glacée »
update categories set
  image_url = 'https://images.unsplash.com/photo-1562513872-634b8fae6dbe?w=800&h=800&fit=crop&q=80&auto=format'
where id = 'a4f8d3aa-eac7-4f59-b8b4-0bf0b0ac42ac' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Glace — photo du produit « 2 boules »
update categories set
  image_url = 'https://images.unsplash.com/photo-1597249536924-b226b1a1259d?w=800&h=800&fit=crop&q=80&auto=format'
where id = '170c0d7f-5255-4d0d-8998-e3d398183f1b' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Glace à l'italienne — photo du produit « 1 boule »
update categories set
  image_url = 'https://images.unsplash.com/photo-1588195539297-f0b4efdb5472?w=800&h=800&fit=crop&q=80&auto=format'
where id = '9a9d801f-4fa2-4619-ad38-d856084bd84f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Hamburger — photo du produit « Cheese-me Burger »
update categories set
  image_url = 'https://images.unsplash.com/photo-1607013251379-e6eecfffe234?w=800&h=800&fit=crop&q=80&auto=format'
where id = '1edad40e-c6a4-4a3d-a63e-b1252fe6301f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Iced Coffee Latte — photo du produit « Iced coffee latte »
update categories set
  image_url = 'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?w=800&h=800&fit=crop&q=80&auto=format'
where id = '5c969bf3-cbb1-4fa0-ae9b-5375d4f4237e' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Les Boissons Chaudes — photo du produit « Cappuccino »
update categories set
  image_url = 'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=800&h=800&fit=crop&q=80&auto=format'
where id = 'fdf745f9-704c-4272-af61-15f5818d69ba' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Les Boissons Fraiches — photo du produit « soda »
update categories set
  image_url = 'https://images.unsplash.com/photo-1554866585-cd94860890b7?w=800&h=800&fit=crop&q=80&auto=format'
where id = 'ac7d255b-1f2d-4152-8ee9-3508f4e5311c' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Les Fraicheurs — photo du produit « Jus d'orange »
update categories set
  image_url = 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=800&h=800&fit=crop&q=80&auto=format'
where id = '4af7ae0e-c31a-4ce6-9663-f3718a0b520b' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Menu Chicha — photo du produit « Chicha Quasar »
update categories set
  image_url = 'https://images.unsplash.com/photo-1630175772812-3368aad7982d?w=800&h=800&fit=crop&q=80&auto=format'
where id = 'd0312b50-d8a4-4a75-8ffa-34f7101949a1' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Menu Kids — photo du produit « Mixed Chicken »
update categories set
  image_url = 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=800&h=800&fit=crop&q=80&auto=format'
where id = '69b3f0d0-498f-4148-9501-61989e518486' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- MilkShake — photo du produit « Milkshake »
update categories set
  image_url = 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=800&h=800&fit=crop&q=80&auto=format'
where id = 'c120b749-464d-4788-9393-6ccdefe38284' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Mojito — photo du produit « Mojito Virgin »
update categories set
  image_url = 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=800&h=800&fit=crop&q=80&auto=format'
where id = '2aa2c7dc-d7c1-4798-94e6-30aa2999ab59' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Omelettes — photo du produit « Omelette aux fromages »
update categories set
  image_url = 'https://images.unsplash.com/photo-1510693206972-df098062cb71?w=800&h=800&fit=crop&q=80&auto=format'
where id = '83b098ec-9111-41d7-af15-baa6fdba4aa9' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Pancake — photo du produit « Pancakes »
update categories set
  image_url = 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=800&h=800&fit=crop&q=80&auto=format'
where id = 'd5b707a4-70e9-421b-9c19-9378807f7c08' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Pizza (format familial) — photo du produit « Pepperoni »
update categories set
  image_url = 'https://images.unsplash.com/photo-1605478371310-a9f1e96b4ff4?w=800&h=800&fit=crop&q=80&auto=format'
where id = 'edf13814-0218-4d80-b3b8-bb0f69a35270' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Smoothies — photo du produit « Blueberry »
update categories set
  image_url = 'https://images.unsplash.com/photo-1615478503562-ec2d8aa0e24e?w=800&h=800&fit=crop&q=80&auto=format'
where id = '4362b286-4272-4af4-b2fa-d400daa87dac' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Viennoiseries — photo du produit « Croissant »
update categories set
  image_url = 'https://images.unsplash.com/photo-1623334044303-241021148842?w=800&h=800&fit=crop&q=80&auto=format'
where id = 'ef759fc6-db9f-43e2-8eaa-865ce05e901e' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- cafe liegeoise — photo du produit « Café liégeois »
update categories set
  image_url = 'https://images.unsplash.com/photo-1719953107038-da34352e407e?w=800&h=800&fit=crop&q=80&auto=format'
where id = 'b8bdca64-9720-47d0-9552-95d9eaa4a519' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ➕ Suppléments — photo du produit « Supplément Nutella »
update categories set
  image_url = 'https://images.unsplash.com/photo-1584053386451-f078fff801ae?w=800&h=800&fit=crop&q=80&auto=format'
where id = '36a47b01-a75a-4afa-9dac-dcf6bfc935e0' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- =============================================================================
--  Vérification
-- =============================================================================
--    select name, image_url is not null as avec_image
--      from categories
--     where restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
--     order by name;
--    -- attendu : avec_image = true sur les 26 lignes
-- =============================================================================
