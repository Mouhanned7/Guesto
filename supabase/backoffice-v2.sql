-- ============================================================================
-- GUESTO — Back-office v2 : offres (prix promo) + réservation de tables.
-- À exécuter dans le SQL Editor Supabase (après schema.sql / backoffice.sql).
-- ============================================================================

-- Prix promotionnel optionnel : le produit rejoint la section « Offres » du
-- back-office et l'encart « À la une » de l'app client (badge -X% auto).
alter table products add column if not exists promo_price numeric(10,3)
  check (promo_price is null or promo_price >= 0);

-- Réservation manuelle d'une table depuis le back-office (état « Réservée »
-- tant qu'aucune commande active n'occupe la table).
alter table tables add column if not exists is_reserved boolean not null default false;

-- `select p.*` est figé à la création de la vue → drop + create pour exposer
-- promo_price à l'app client (menu_products).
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
