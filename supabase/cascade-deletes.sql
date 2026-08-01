-- ============================================================
-- Guesto — Suppressions réparées : produit & restaurant
-- ------------------------------------------------------------
-- Deux suppressions échouaient à cause de clés étrangères sans action :
--
--   • PRODUIT : `order_items.product_id` bloquait dès que le produit figurait
--     dans une commande — il n'était que masqué. L'historique des commandes ne
--     dépend PAS du produit (snapshots product_name / unit_price / image_url) :
--     on passe la clé en ON DELETE SET NULL, le produit devient supprimable et
--     les commandes passées restent fidèles.
--
--   • RESTAURANT (superadmin) : `orders.restaurant_id`, `payments`,
--     `points_transactions`, `platform_revenues`, `chat_threads.table_id`
--     bloquaient la suppression dès la première commande. Les données du
--     restaurant partent en cascade ; les écritures comptables de la
--     plateforme (`platform_revenues`) et l'historique de points des clients
--     sont CONSERVÉS (référence mise à null), car ils n'appartiennent pas au
--     restaurant.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- 1. Produit supprimable — l'historique vit sur ses snapshots.
alter table order_items drop constraint if exists order_items_product_id_fkey;
alter table order_items add constraint order_items_product_id_fkey
  foreign key (product_id) references products (id) on delete set null;

-- 2. Restaurant supprimable — commandes et paiements suivent.
alter table orders drop constraint if exists orders_restaurant_id_fkey;
alter table orders add constraint orders_restaurant_id_fkey
  foreign key (restaurant_id) references restaurants (id) on delete cascade;
-- NB : orders.table_id reste SANS cascade — supprimer une TABLE seule ne doit
-- jamais emporter son historique de commandes (le back-office la désactive).

alter table payments drop constraint if exists payments_order_id_fkey;
alter table payments add constraint payments_order_id_fkey
  foreign key (order_id) references orders (id) on delete cascade;

alter table payments drop constraint if exists payments_restaurant_id_fkey;
alter table payments add constraint payments_restaurant_id_fkey
  foreign key (restaurant_id) references restaurants (id) on delete cascade;

-- 3. Références conservées mais déliées (l'historique survit à la commande).
alter table ratings drop constraint if exists ratings_order_id_fkey;
alter table ratings add constraint ratings_order_id_fkey
  foreign key (order_id) references orders (id) on delete set null;

alter table points_transactions drop constraint if exists points_transactions_restaurant_id_fkey;
alter table points_transactions add constraint points_transactions_restaurant_id_fkey
  foreign key (restaurant_id) references restaurants (id) on delete set null;

alter table points_transactions drop constraint if exists points_transactions_order_id_fkey;
alter table points_transactions add constraint points_transactions_order_id_fkey
  foreign key (order_id) references orders (id) on delete set null;

alter table platform_revenues drop constraint if exists platform_revenues_restaurant_id_fkey;
alter table platform_revenues add constraint platform_revenues_restaurant_id_fkey
  foreign key (restaurant_id) references restaurants (id) on delete set null;

alter table platform_revenues drop constraint if exists platform_revenues_order_id_fkey;
alter table platform_revenues add constraint platform_revenues_order_id_fkey
  foreign key (order_id) references orders (id) on delete set null;

alter table chat_threads drop constraint if exists chat_threads_table_id_fkey;
alter table chat_threads add constraint chat_threads_table_id_fkey
  foreign key (table_id) references tables (id) on delete set null;
