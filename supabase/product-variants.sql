-- =============================================================================
--  TYPES AU CHOIX SUR UN PRODUIT (parfums, déclinaisons)
-- =============================================================================
--  À exécuter dans le SQL Editor de Supabase. Idempotent.
--
--  Cas réel (restaurant Canari) : « Milkshake aux choix (fraise / chocolat /
--  Oréo…) », « 2 boules » de glace, jus… Le parfum était écrit dans le NOM du
--  produit, et le client ne pouvait pas dire lequel il voulait — le serveur
--  devait repasser à la table pour demander.
--
--  Le choix retenu : une simple liste de libellés sur le produit.
--    products.variants = ['Fraise', 'Chocolat', 'Oréo']
--
--  Le client choisit AVANT d'ajouter au panier ; son choix est écrit dans
--  `order_items.note` (colonne existante) — il voyage donc déjà jusqu'à
--  l'app serveur et au back-office sans aucun autre changement de schéma.
--  Pas de prix par type : une déclinaison qui change le prix est un autre
--  produit (c'est déjà le cas chez Canari : « 2 boules » ≠ « 3 boules »).
-- =============================================================================

alter table products
  add column if not exists variants text[];

comment on column products.variants is
  'Types au choix présentés au client (parfums…). NULL ou vide = produit sans déclinaison. Le choix est écrit dans order_items.note.';

-- =============================================================================
--  Vérification
-- =============================================================================
--  update products set variants = array['Fraise','Chocolat','Oréo']
--   where name ilike '%milkshake%' and restaurant_id = '<uuid canari>';
--  select name, variants from products where variants is not null;
-- =============================================================================
