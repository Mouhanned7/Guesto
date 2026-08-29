-- ============================================================
-- Guesto — ORDRE DES OFFRES (quelle promo passe en premier chez le client)
-- ------------------------------------------------------------
-- Jusqu'ici, l'ordre des offres était celui du menu (`sort_order`), et une
-- seule promo pouvait être distinguée : celle marquée `featured`
-- (offre-a-la-une.sql). Impossible de dire « d'abord le Menu complet, ensuite
-- le cocktail Tunisia » — or c'est exactement ce qu'un restaurateur veut
-- régler : la première offre est celle que le convive voit sur l'accueil.
--
-- `offer_rank` porte cet ordre : 0 = la première, celle de l'accueil.
-- NULL = jamais rangée à la main → placée après les offres ordonnées.
--
-- Le back-office écrit des rangs contigus (0, 1, 2, …) à chaque déplacement,
-- et pose `featured = true` sur le rang 0 : les deux notions restent une
-- seule et même chose, il n'y a plus deux réglages qui peuvent se contredire.
--
-- IDEMPOTENT : relançable sans risque.
-- ============================================================

alter table products
  add column if not exists offer_rank integer;

comment on column products.offer_rank is
  'Ordre des offres chez le client (0 = accueil). NULL = non rangée.';

-- L''app client lit les offres par (offer_rank, sort_order) : l''index évite un
-- tri complet du menu à chaque ouverture.
create index if not exists idx_products_offer_rank
  on products (restaurant_id, offer_rank)
  where offer_rank is not null;

-- ---------------------------------------------------------------------------
-- Reprise de l'existant : les offres déjà en place reçoivent un rang, la promo
-- « À la une » en tête. Sans cela, le premier déplacement dans le back-office
-- semblerait réordonner toute la liste d'un coup.
-- ---------------------------------------------------------------------------
with classees as (
  select id,
         row_number() over (
           partition by restaurant_id
           order by featured desc, sort_order, name
         ) - 1 as rang
    from products
   where offer_rank is null
     and is_available
     and (badge is not null or promo_price is not null)
)
update products p
   set offer_rank = c.rang
  from classees c
 where c.id = p.id;

-- ============================================================
-- Vérification
-- ============================================================
--   -- La colonne est-elle là ?
--   select column_name from information_schema.columns
--    where table_name = 'products' and column_name = 'offer_rank';
--
--   -- L'ordre des offres, restaurant par restaurant :
--   select r.name as restaurant, p.offer_rank, p.name, p.badge, p.featured
--     from products p join restaurants r on r.id = p.restaurant_id
--    where p.is_available and (p.badge is not null or p.promo_price is not null)
--    order by r.name, p.offer_rank nulls last, p.sort_order;
--
--   -- Le rang 0 est-il bien la promo « À la une » ?
--   select restaurant_id, count(*) filter (where featured) as a_la_une,
--          count(*) filter (where offer_rank = 0)          as rang_zero
--     from products group by restaurant_id;
-- ============================================================
