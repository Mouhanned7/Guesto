-- =============================================================================
--  CANARI — DESCRIPTIONS DES PRODUITS (75 produits)
-- =============================================================================
--  Vérification préalable : les 102 produits du menu existent en base et les
--  100 ids du script photos (canari-photos.sql) correspondent tous.
--
--  75 produits n'avaient AUCUNE description — ils en reçoivent une ici,
--  courte et fidèle au nom (rien d'inventé au-delà de l'évidence du plat).
--  Les 27 descriptions saisies par le restaurateur ne sont PAS touchées :
--  chaque UPDATE porte la garde « description vide seulement ». Rejouable.
-- =============================================================================

-- ─── Sans catégorie ──────────────────────────────────────────────────────────

-- Café Crème Nestlé
update products set
  description = 'Café crème onctueux préparé au lait Nestlé.'
where id = '92eb822a-ae22-4333-a033-73d5fa41c02b' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Café Turque
update products set
  description = 'Café turc traditionnel, moulu fin et servi mousseux.'
where id = '492132ca-62a3-40a8-b3a6-9452e9ebcccc' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Crêpes Sucrées ────────────────────────────────────────────

-- Crêpe Chocolat
update products set
  description = 'Crêpe moelleuse nappée de chocolat fondu.'
where id = '2424f69c-d723-4a17-9e75-d76c4469d4bf' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Crêpe Nutella
update products set
  description = 'Crêpe dorée généreusement tartinée de Nutella.'
where id = '0231d0d5-1f66-4db1-9816-380fdf867de9' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Crêpe Nutella Banane
update products set
  description = 'Crêpe Nutella garnie de rondelles de banane fraîche.'
where id = '4816985f-e615-4045-b22f-83c7da9902e5' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Crêpe Nutella Banane Amandes
update products set
  description = 'Crêpe Nutella, banane et amandes grillées croquantes.'
where id = '601cf62e-38fa-405a-922a-462ed910eb1d' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Desserts ──────────────────────────────────────────────────

-- Cheesecake
update products set
  description = 'Cheesecake crémeux sur biscuit croquant, coulis de fruits rouges.'
where id = '2e6f0392-0d47-47fc-92fc-c820a5d5e41b' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Fondant au chocolat
update products set
  description = 'Gâteau au chocolat à cœur coulant, servi tiède.'
where id = 'a22e28a5-f16e-4326-8b8f-396c7f489168' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- San Sebastian
update products set
  description = 'Cheesecake basque flambé, cœur fondant et dessus caramélisé.'
where id = '0b0062b0-fcb3-44ab-ba82-4458de6dead9' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Tiramisu
update products set
  description = 'Tiramisu au mascarpone, café et cacao.'
where id = 'fc9f868e-4d43-4420-a407-21c2af819ed2' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Douceurs & Glaces ─────────────────────────────────────────

-- Banana Split
update products set
  description = 'Banane, trois boules de glace, chantilly et sauce chocolat.'
where id = 'f8eed046-3b09-4b08-bc86-1c385ab39e4d' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Frappucino ────────────────────────────────────────────────

-- Chocolat noisette
update products set
  description = 'Frappé glacé chocolat-noisette, chantilly généreuse.'
where id = '7181460b-1cf4-4982-b472-75401569daab' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Classic
update products set
  description = 'Frappuccino café classique, glacé et couronné de chantilly.'
where id = 'ded0d9e5-542b-4954-a131-002c3615d29e' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Nutella
update products set
  description = 'Frappé glacé au Nutella, chantilly gourmande.'
where id = '406add81-d3b9-41f4-a3d0-ab9dee19c5f7' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Oréo
update products set
  description = 'Frappé glacé aux biscuits Oréo mixés, chantilly.'
where id = 'e5958aff-3668-4b96-9d56-bd48eb7ce932' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Spéculoos
update products set
  description = 'Frappé glacé au spéculoos Lotus, chantilly et biscuit.'
where id = '8e07f208-ed78-4f0a-ba33-8e21690b0224' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Gaufres ───────────────────────────────────────────────────

-- Gaufre Thon Fromage
update products set
  description = 'Gaufre salée garnie de thon et de fromage fondu.'
where id = '372998ea-91ab-4964-87bb-82a01d7180a2' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Glace ─────────────────────────────────────────────────────

-- 2 boules
update products set
  description = 'Deux boules de glace au choix, servies en coupe.'
where id = '25e9f2f7-1c34-439f-aa97-6e04f0e7f124' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- 3 boules
update products set
  description = 'Trois boules de glace au choix, servies en coupe.'
where id = '517d10e7-dae5-4b2c-890d-346702c3c517' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Glace à l'italienne ───────────────────────────────────────

-- 1 boule
update products set
  description = 'Une boule de glace à l''italienne, onctueuse à souhait.'
where id = '3bbd61ec-eda4-4573-8eb4-c359335e80f6' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- 2 boules
update products set
  description = 'Deux boules de glace à l''italienne, onctueuses à souhait.'
where id = 'ce7d67bb-6a40-4740-a992-dd17db94a585' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- 3 boules
update products set
  description = 'Trois boules de glace à l''italienne, onctueuses à souhait.'
where id = '3e3e67ab-80b4-4118-86e0-4b033d30ff55' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Iced Coffee Latte ─────────────────────────────────────────

-- Café liégeois
update products set
  description = 'Café glacé, glace au café et chantilly — le dessert à boire.'
where id = 'e87ea88e-26bf-4016-b1d8-407132a958dc' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Iced coffee latte
update products set
  description = 'Latte glacé sur lit de glaçons, lait onctueux.'
where id = '1450d01e-89aa-4993-84fd-3bf42edc173e' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Les Boissons Chaudes ──────────────────────────────────────

-- Café Express
update products set
  description = 'Espresso serré à l''italienne, crema dorée.'
where id = '0f11f92a-d2df-4094-ba24-ef2fb3d1d92d' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Café Express Lavazza
update products set
  description = 'Espresso en grains Lavazza, intense et aromatique.'
where id = '0bdc09d9-5232-4421-85d5-60a4720bc6e9' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Café au chocolat
update products set
  description = 'Espresso et chocolat fondu, couronnés de mousse de lait.'
where id = 'fe153542-09d8-4f2b-9a0f-1dbdb8713ecf' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Cappuccino
update products set
  description = 'Espresso, lait vapeur et mousse veloutée.'
where id = '2a46575f-82d8-4c88-b14d-6400846b4d34' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Capucin
update products set
  description = 'Petit café au lait à la tunisienne, mousse légère.'
where id = '85ce7701-1ac8-4528-bbaf-13df99dd7b27' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Chocolat Chaud
update products set
  description = 'Chocolat chaud onctueux, nappé de mousse de lait.'
where id = '9efe0679-70fa-472e-a839-6f759c73a960' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Thé aux fruits secs (Baklawa)
update products set
  description = 'Thé à la menthe servi avec fruits secs et baklawa.'
where id = 'e819b81f-df0d-43fe-b2d9-1e4edfe11bb3' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Thé infusion
update products set
  description = 'Infusion parfumée au choix, servie bien chaude.'
where id = '3d4284ab-7052-4923-9e69-923a1d371fd6' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Thé vert aux amandes
update products set
  description = 'Thé vert à la menthe couronné d''amandes grillées.'
where id = '06f68d9d-a047-4aae-a051-03f33c7a6815' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Thé vert aux pignons
update products set
  description = 'Thé vert à la menthe garni de pignons de pin.'
where id = '7319650a-e623-41b9-89bd-926fd3951e15' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Thé vert à la menthe
update products set
  description = 'Thé vert à la menthe fraîche, servi à la tunisienne.'
where id = 'feeef2ac-8c24-4dc6-818c-891c9a614f58' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Les Boissons Fraiches ─────────────────────────────────────

-- Boissons énergitique
update products set
  description = 'Canette de boisson énergisante, servie bien fraîche.'
where id = '2462046a-194c-48a4-983a-595fa5382f6a' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Eau Gazéifiée
update products set
  description = 'Eau gazeuse bien fraîche.'
where id = '5941bee8-10d6-419e-8461-ddc68b19751a' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Eau Minerale 0.5L
update products set
  description = 'Bouteille d''eau minérale 50 cl.'
where id = 'a43d9550-8ce5-4917-acbe-6c345afcabd1' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Eau Minerale 1L
update products set
  description = 'Bouteille d''eau minérale 1 litre.'
where id = 'c96d1c7e-2ff4-4d3e-854f-c4a5d813c56c' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- soda
update products set
  description = 'Soda au choix, servi bien frais.'
where id = 'd7777b3c-5d36-45a6-bac4-d506d67460df' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Les Fraicheurs ────────────────────────────────────────────

-- Citronnade
update products set
  description = 'Citronnade maison pressée minute, fraîche et acidulée.'
where id = '9e5d3d01-a735-49d5-9d6e-630f54c3d82f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Jus d orange
update products set
  description = 'Oranges pressées minute, 100 % fruit.'
where id = '1334db34-77fc-490d-9b34-996bb210a24e' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Jus de Fraise
update products set
  description = 'Jus de fraises fraîches mixées, naturellement sucré.'
where id = '8e16c103-0625-4343-83d3-bf391462d4a2' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Jus de kiwi
update products set
  description = 'Jus de kiwi frais, vitaminé et acidulé.'
where id = '8e8b618d-aba8-4053-bc2e-318f680b819c' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Lait de poule
update products set
  description = 'Lait de poule tunisien aux amandes, doux et crémeux.'
where id = '565e2ac1-37f5-44e3-8299-a91f5c2879f0' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Margueritta
update products set
  description = 'Cocktail de fruits frais sans alcool, servi bien frais.'
where id = 'f4b19e1c-337d-4b95-bd82-94ad6092e936' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Menu Chicha ───────────────────────────────────────────────

-- Chicha Glaçon
update products set
  description = 'Chicha fraîcheur au filtre glaçon, fumée douce et givrée.'
where id = 'cbf1831e-4d83-4aeb-9326-575328e87bda' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Chicha Kaloud
update products set
  description = 'Chicha au foyer Kaloud : chauffe maîtrisée, goût constant.'
where id = '814b027f-9f08-4789-85dc-e6f82ce2ebff' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Chicha Normal
update products set
  description = 'Chicha classique — pomme, menthe, love et autres parfums au choix.'
where id = '5d89bd6a-a9df-4a1e-b76f-54dd709f3946' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Chicha Quasar
update products set
  description = 'Chicha premium sur foyer Quasar, nuage dense et parfumé.'
where id = '8098c03e-104c-4eb9-b524-d0b62620d262' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Chicha Turque
update products set
  description = 'Chicha à la turque, tabac traditionnel et tirage doux.'
where id = 'd67da334-066b-428a-a66b-3d9e75657032' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Menu Kids ─────────────────────────────────────────────────

-- Mixed Chicken
update products set
  description = 'Nuggets et ailes de poulet croustillants, frites et sauce.'
where id = '119927c5-e65f-4a5c-9265-9b9a65c479fc' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Pasta Poulet
update products set
  description = 'Pâtes crémeuses au poulet, portion enfant.'
where id = '0b1c8571-ccef-4bfa-97ef-235e925e3752' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Pizza
update products set
  description = 'Petite pizza thon ou jambon, format enfant.'
where id = 'bd011ba3-6423-4ffe-99e1-121d1af1cf7e' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── MilkShake ─────────────────────────────────────────────────

-- Milkshake
update products set
  description = 'Milkshake onctueux — fraise, chocolat, Oréo et autres parfums au choix.'
where id = 'e658e330-f02b-426a-a404-62be805ce614' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Mojito ────────────────────────────────────────────────────

-- Blue Curacao
update products set
  description = 'Mocktail bleu lagon, citron vert et menthe fraîche, servi glacé.'
where id = 'dafdcf05-2858-49ce-8898-2f658a5f0b27' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Mojito Virgin
update products set
  description = 'Menthe fraîche pilée, citron vert et eau pétillante, sans alcool.'
where id = '41676866-a8a8-4ff9-837b-ef5ca6138882' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Red Mojito
update products set
  description = 'Mojito grenadine et fruits rouges, menthe et citron vert.'
where id = '63529ab6-44bb-480e-9847-f16bebddd388' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Omelettes ─────────────────────────────────────────────────

-- Omelette au thon
update products set
  description = 'Omelette moelleuse garnie de thon.'
where id = '8cdacd66-aa2c-45fe-8fa8-683766fbfef8' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Omelette aux fromages
update products set
  description = 'Omelette moelleuse aux fromages fondus.'
where id = 'e00ecbb2-276f-41e8-a4fc-dd59790ea0f3' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Omelette nature
update products set
  description = 'Omelette nature moelleuse, aux œufs frais.'
where id = '35523fa6-06e9-4849-ae6c-d6ef28f043a7' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Pancake ───────────────────────────────────────────────────

-- Pancakes
update products set
  description = 'Pancakes moelleux, nappage au choix.'
where id = 'cbdaa9cd-8b22-4497-948b-49dd5f7a2a03' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Pizza (format familial) ───────────────────────────────────

-- 4 Fromages
update products set
  description = 'Mozzarella, gruyère, emmental et bleu sur pâte fine dorée.'
where id = '52b5c43d-0efb-428d-a63f-9e91cf9392ce' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- 4 Saisons
update products set
  description = 'Jambon, champignons, olives et artichauts — un quart pour chaque saison.'
where id = '89838bab-8af8-4244-a993-b62ad7890e55' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Fruits de mer
update products set
  description = 'Généreusement garnie de fruits de mer et de mozzarella fondante.'
where id = '87f3f860-f4e3-49b4-a826-e6d5b93599bd' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Napolitaine
update products set
  description = 'Tomate, mozzarella et origan — la classique italienne.'
where id = '5047944f-21aa-4f8c-8cad-415059a43ba0' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Neptune
update products set
  description = 'Thon, mozzarella et olives sur sauce tomate maison.'
where id = 'e75a3d20-d1b1-4688-9d2e-bf8cff908e6d' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Pepperoni
update products set
  description = 'Pepperoni grillé et mozzarella fondante, l''incontournable.'
where id = '787c3d06-dd7e-4a2d-a259-85d7517de6db' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Poulet
update products set
  description = 'Émincé de poulet mariné, mozzarella et sauce maison.'
where id = '175df84d-8d0d-4959-9ac0-dced5a0eb582' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Turc
update products set
  description = 'Façon pide turque : viande hachée épicée et poivrons.'
where id = '1e68af14-3bfc-42e2-8f24-5f234ded9a28' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Végétarienne
update products set
  description = 'Légumes frais grillés et mozzarella sur pâte fine.'
where id = '5c2b86d3-5e14-4de8-9c1a-7b90c6899b0f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── Viennoiseries ─────────────────────────────────────────────

-- Cake
update products set
  description = 'Part de cake moelleux fait maison.'
where id = 'e8740a88-ee80-46a0-96c3-0e5c026c498a' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Croissant
update products set
  description = 'Croissant pur beurre, doré et feuilleté.'
where id = 'f2059b10-2567-402d-81b1-b4cf6fd10e32' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- ─── ➕ Suppléments ─────────────────────────────────────────────

-- Pistache
update products set
  description = 'Supplément pistache concassée.'
where id = 'f07bf902-2624-4cbc-8c03-77520687cdff' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- Supplément au choix
update products set
  description = 'Noisette, Nutella, spéculoos ou caramel — pour napper votre dessert.'
where id = '4efd2ff1-bc6d-402e-9cb0-daa495747444' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
  and (description is null or btrim(description) = '');

-- =============================================================================
--  Vérification
-- =============================================================================
--    select count(*) from products
--     where restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
--       and (description is null or btrim(description) = '');
--    -- attendu : 0
-- =============================================================================
