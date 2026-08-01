-- ============================================================
-- Guesto — « Les plus populaires » : produits réellement commandés
-- ------------------------------------------------------------
-- L'accueil de l'App Client met en avant les produits COMMANDÉS AU MOINS UNE
-- FOIS, classés par nombre de commandes. Un client anonyme ne peut pas lire
-- `order_items` (RLS) : cette vue agrégée, exécutée avec les droits de son
-- propriétaire, n'expose que des COMPTEURS par produit — aucune donnée de
-- commande individuelle.
--
-- Lecture défensive côté app : tant que ce patch n'est pas exécuté, l'accueil
-- retombe sur les produits marqués « populaires » puis sur le menu existant.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

create or replace view product_order_counts as
select oi.product_id,
       count(distinct oi.order_id) as order_count
  from order_items oi
  join orders o on o.id = oi.order_id
 where o.status in ('pending_confirmation', 'confirmed', 'preparing', 'served', 'paid')
 group by oi.product_id;

-- Lisible par tous : ce ne sont que des compteurs agrégés.
grant select on product_order_counts to anon, authenticated;

-- Vérification :
--   select p.name, c.order_count
--     from product_order_counts c join products p on p.id = c.product_id
--    order by c.order_count desc;
