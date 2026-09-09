-- ===========================================================================
-- HAPPY HOUR — une remise qui s'ouvre et se ferme toute seule
-- ===========================================================================
-- Idempotent. Aucun prérequis autre que le schéma de base.
--
-- ── Le vrai problème n'est pas la remise, c'est OÙ le prix se décide ──────
-- Un prix est lu à quatre endroits dans ce projet : l'app client, l'app
-- serveur, la caisse, et le passe-plat QR. Ajouter une remise horaire dans
-- trois d'entre eux et l'oublier dans le quatrième donne le pire résultat
-- possible — le convive voit 9 DT et se fait facturer 12.
--
-- Ce patch pose donc UNE fonction, `prix_effectif`, qui devient le seul
-- endroit où un prix se décide. Tout le reste l'appelle.
--
-- ── ⚠️ LE FUSEAU HORAIRE, sinon tout est faux d'une heure ────────────────
-- `now()` est en UTC dans Postgres ; le restaurant est en UTC+1. Comparer
-- `now()::time` à « 17 h — 19 h » ouvrirait le happy hour à 18 h et le
-- fermerait à 20 h. On convertit donc explicitement, avec un fuseau
-- CONFIGURABLE par restaurant — jamais en dur, c'est la règle du projet.
--
-- ── Happy hour et prix d'offre ne se CUMULENT PAS ────────────────────────
-- On retient le PLUS BAS des deux, jamais l'un appliqué sur l'autre. Un
-- pourcentage posé sur un prix déjà promotionnel donne une double remise que
-- personne n'a décidée, et qu'on ne découvre qu'au rapport Z.
-- ===========================================================================

alter table restaurants
  add column if not exists fuseau text not null default 'Africa/Tunis';

comment on column restaurants.fuseau is
  'Fuseau du restaurant, pour les plages horaires (happy hour). Postgres travaille en UTC.';

-- ---------------------------------------------------------------------------
-- 1. Les plages
-- ---------------------------------------------------------------------------
create table if not exists happy_hours (
  id              uuid primary key default gen_random_uuid(),
  restaurant_id   uuid not null references restaurants(id) on delete cascade,
  nom             text not null,
  -- 0 = dimanche … 6 = samedi, comme `extract(dow …)`. VIDE = tous les jours,
  -- même convention que `category_ids` et `assigned_tables` ailleurs dans ce
  -- schéma : un tableau vide ne restreint rien.
  jours           smallint[] not null default '{}',
  debut           time not null,
  fin             time not null,
  remise_pourcent numeric(5,2) not null,
  -- VIDE = toute la carte.
  category_ids    uuid[] not null default '{}',
  actif           boolean not null default true,
  created_at      timestamptz not null default now()
);

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'happy_hours_remise_bornee') then
    alter table happy_hours
      -- Plafond à 90 % : au-delà, ce n'est plus une remise mais un plat
      -- offert, et ce geste-là porte un autre nom et une autre statistique.
      add constraint happy_hours_remise_bornee
        check (remise_pourcent > 0 and remise_pourcent <= 90);
  end if;
end $$;

create index if not exists happy_hours_resto_idx on happy_hours(restaurant_id, actif);

comment on table happy_hours is
  'Plages de remise automatique. La remise s''ouvre et se ferme à l''heure, sans geste.';
comment on column happy_hours.jours is
  '0=dimanche … 6=samedi. Tableau VIDE = tous les jours.';
comment on column happy_hours.debut is
  'Une plage qui FRANCHIT MINUIT est permise : debut 22:00, fin 02:00.';

alter table happy_hours enable row level security;

drop policy if exists "happy hours : owner gere" on happy_hours;
create policy "happy hours : owner gere" on happy_hours
  for all using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id));

-- Le CONVIVE doit pouvoir lire les plages : c'est ce qui lui permet de voir le
-- prix barré sur la carte. Il n'y a rien de confidentiel dans une promotion —
-- elle est faite pour être vue.
drop policy if exists "happy hours : tout le monde lit" on happy_hours;
create policy "happy hours : tout le monde lit" on happy_hours
  for select using (true);

drop policy if exists "happy hours : admin" on happy_hours;
create policy "happy hours : admin" on happy_hours
  for all using (is_admin()) with check (is_admin());

-- ---------------------------------------------------------------------------
-- 2. La remise active, à l'instant, pour une catégorie donnée
-- ---------------------------------------------------------------------------
-- Renvoie le pourcentage LE PLUS FORT parmi les plages qui s'appliquent. Deux
-- plages qui se chevauchent ne s'additionnent pas : le convive a droit à la
-- meilleure, pas à leur somme.
create or replace function remise_happy_hour(p_restaurant uuid, p_category uuid)
returns numeric
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(max(h.remise_pourcent), 0)
    from happy_hours h
    join restaurants r on r.id = h.restaurant_id
   where h.restaurant_id = p_restaurant
     and h.actif
     -- Tableau VIDE = toute la carte.
     and (cardinality(h.category_ids) = 0 or p_category = any (h.category_ids))
     -- Tableau VIDE = tous les jours. `dow` : 0 = dimanche.
     and (
       cardinality(h.jours) = 0
       or extract(dow from (now() at time zone r.fuseau))::smallint = any (h.jours)
     )
     and (
       case
         when h.debut <= h.fin then
           (now() at time zone r.fuseau)::time between h.debut and h.fin
         -- PLAGE QUI FRANCHIT MINUIT (22 h → 2 h) : deux intervalles, pas un.
         else
           (now() at time zone r.fuseau)::time >= h.debut
           or (now() at time zone r.fuseau)::time <= h.fin
       end
     );
$$;

-- ---------------------------------------------------------------------------
-- 3. LE PRIX. Un seul endroit où il se décide.
-- ---------------------------------------------------------------------------
create or replace function prix_effectif(p_product uuid)
returns numeric
language sql
stable
security definer
set search_path = public
as $$
  select round(
           least(
             -- Prix d'offre s'il existe ET s'il est inférieur. Le back-office
             -- refuse déjà une « offre » plus chère, mais une écriture SQL
             -- directe ne le sait pas — et on ne facture jamais plus que le
             -- prix affiché.
             case
               when p.promo_price is not null
                and p.promo_price > 0
                and p.promo_price < p.price
               then p.promo_price
               else p.price
             end,
             -- Happy hour, calculé sur le prix CARTE. Les deux ne se cumulent
             -- pas : `least` retient le plus bas, jamais l'un sur l'autre.
             p.price * (1 - remise_happy_hour(p.restaurant_id, p.category_id) / 100)
           ), 3)
    from products p
   where p.id = p_product;
$$;

comment on function prix_effectif(uuid) is
  'LE prix facturé d''un produit à cet instant : carte, offre ou happy hour — le plus bas.';

-- ---------------------------------------------------------------------------
-- 4. Résolution en LOT — pour afficher une carte entière
-- ---------------------------------------------------------------------------
-- Appeler `prix_effectif` 600 fois pour rendre un menu serait absurde. Cette
-- version résout toute la carte d'un restaurant en une requête.
create or replace function prix_carte(p_restaurant uuid)
returns table (
  product_id     uuid,
  prix_carte     numeric,
  prix_effectif  numeric,
  happy_hour     boolean
)
language sql
stable
security definer
set search_path = public
as $$
  with base as (
    select p.id,
           p.price,
           case
             when p.promo_price is not null
              and p.promo_price > 0
              and p.promo_price < p.price
             then p.promo_price
             else p.price
           end as apres_offre,
           remise_happy_hour(p.restaurant_id, p.category_id) as hh
      from products p
     where p.restaurant_id = p_restaurant
  )
  select id,
         price,
         round(least(apres_offre, price * (1 - hh / 100)), 3),
         -- « en happy hour » = la remise horaire est CELLE QUI GAGNE. Une
         -- plage active mais moins avantageuse qu'une offre permanente ne doit
         -- pas afficher le badge : le convive chercherait une remise qu'il n'a
         -- pas.
         hh > 0 and price * (1 - hh / 100) < apres_offre
    from base;
$$;

revoke all on function remise_happy_hour(uuid, uuid) from public;
grant execute on function remise_happy_hour(uuid, uuid) to anon, authenticated;

revoke all on function prix_effectif(uuid) from public;
grant execute on function prix_effectif(uuid) to anon, authenticated;

revoke all on function prix_carte(uuid) from public;
grant execute on function prix_carte(uuid) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 5. La caisse facture le prix effectif
-- ---------------------------------------------------------------------------
-- `caisse_ajouter_article` calculait le prix d'offre lui-même. Elle délègue
-- maintenant à `prix_effectif` : une deuxième copie de cette règle aurait
-- divergé au premier changement — c'est exactement ce qu'on cherche à éviter.
create or replace function caisse_ajouter_article(
  p_order   uuid,
  p_product uuid,
  p_qty     int  default 1,
  p_note    text default null,
  p_server  uuid default null,
  p_nom     text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto   uuid;
  v_statut  text;
  v_p       record;
  v_prix    numeric(10,3);
  v_note    text := nullif(btrim(coalesce(p_note, '')), '');
  v_id      uuid;
  v_qty     int  := greatest(coalesce(p_qty, 1), 1);
begin
  select restaurant_id, status::text into v_resto, v_statut
    from orders where id = p_order;

  if v_resto is null then
    raise exception 'Commande introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''ajouter un article ici.';
  end if;
  if v_statut in ('paid', 'cancelled') then
    raise exception 'Cette note est close : on n''y ajoute plus rien.';
  end if;

  -- LE PRODUIT DOIT ÊTRE DU RESTAURANT. Sans ce contrôle, un identifiant
  -- copié d'un autre établissement entrerait sur la note, au prix du voisin.
  select id, name, image_url
    into v_p
    from products
   where id = p_product
     and restaurant_id = v_resto;

  if v_p.id is null then
    raise exception 'Produit introuvable dans votre carte.';
  end if;

  -- LE PRIX EST RELU ICI, par la fonction qui fait autorité.
  v_prix := prix_effectif(p_product);

  -- CONSOLIDATION : une ligne du même produit avec la MÊME note existe déjà ?
  -- On l'augmente. Deux lignes identiques sur une note se lisent comme une
  -- erreur de saisie, et compliquent l'encaissement par article.
  select id into v_id
    from order_items
   where order_id = p_order
     and product_id = p_product
     and coalesce(nullif(btrim(note), ''), '') is not distinct from coalesce(v_note, '')
     and coalesce(to_jsonb(order_items) ->> 'item_status', 'accepted') <> 'rejected'
     -- MÊME PRIX, aussi : deux cafés à deux tarifs différents (avant et après
     -- le happy hour) sont deux lignes, pas une. Les fusionner facturerait les
     -- deux au prix de la première.
     and unit_price = v_prix
   limit 1;

  if v_id is not null then
    update order_items set qty = qty + v_qty where id = v_id;
  else
    insert into order_items
      (order_id, product_id, product_name, unit_price, image_url, qty, note)
    values
      (p_order, v_p.id, v_p.name, v_prix, v_p.image_url, v_qty, v_note)
    returning id into v_id;
  end if;

  perform _journaliser(
    v_resto, 'ajout', p_order, v_prix * v_qty,
    format('%s × %s ajouté depuis la caisse', v_qty, v_p.name),
    p_server, p_nom);

  return v_id;
end $$;

revoke all on function caisse_ajouter_article(uuid, uuid, int, text, uuid, text) from public;
grant execute on function caisse_ajouter_article(uuid, uuid, int, text, uuid, text) to authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'happy_hours' as objet,
       case when to_regclass('public.happy_hours') is not null
            then 'présente' else 'ABSENTE' end as etat
union all
select 'restaurants.fuseau',
       case when exists (select 1 from information_schema.columns
                          where table_name='restaurants' and column_name='fuseau')
            then 'présente' else 'ABSENTE' end
union all
select 'prix_effectif',
       case when exists (select 1 from pg_proc where proname='prix_effectif')
            then 'présente' else 'ABSENTE' end
union all
select 'prix_carte',
       case when exists (select 1 from pg_proc where proname='prix_carte')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE — le fuseau.
--   1. créez une plage qui commence DANS UNE MINUTE, heure de Tunis :
-- insert into happy_hours (restaurant_id, nom, debut, fin, remise_pourcent)
-- values ('<resto>', 'Test',
--         ((now() at time zone 'Africa/Tunis') + interval '1 minute')::time,
--         ((now() at time zone 'Africa/Tunis') + interval '2 hours')::time,
--         20);
--   2. attendez la minute, puis :
-- select remise_happy_hour('<resto>', null);   -- doit valoir 20.00
--   Si elle vaut 0 pendant une heure puis 20, le fuseau du restaurant est faux.
--
-- ET LE SECOND : offre et happy hour ne se cumulent pas.
--   Un produit à 10 DT avec promo_price 8 et un happy hour à 30 % :
--   `prix_effectif` doit renvoyer 7,000 (le plus bas), jamais 5,600.
