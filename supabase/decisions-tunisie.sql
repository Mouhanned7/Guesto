-- ===========================================================================
-- DÉCISIONS PAR DÉFAUT « PRATIQUE TUNISIENNE » — alignement du cloud sur la caisse
-- ===========================================================================
-- À jouer dans le SQL Editor de Supabase. Idempotent (create or replace).
--
-- ⚠️ ÉCRIT SANS ÊTRE EXÉCUTÉ (aucun Postgres disponible lors de la rédaction).
-- Jouez-le d'abord sur un projet de TEST.
--
-- ⚠️ CE PATCH REDÉFINIT DES FONCTIONS QUI EXISTENT DÉJÀ EN PLUSIEURS VERSIONS
-- (voir caisse_reference/INVENTAIRE-REGLES-SQL.md, §3). Avant de le jouer, lisez
-- les définitions en production (pg_get_functiondef) : si une fonction a évolué
-- depuis les fichiers du dépôt, reportez-y d'abord ces changements à la main.
--
-- ── Ce qu'il change, et pourquoi (les valeurs par défaut sont des HYPOTHÈSES à
--    faire valider par un expert-comptable tunisien) ────────────────────────
--   1. order_tva              — les frais de livraison entrent dans la TVA
--                               (trouvaille n° 1).
--   2. note_repartition       — les parts d'une note partagée somment EXACTEMENT
--                               le total, frais compris (n° 2).
--   3. distribute_loyalty_points — les points se calculent sur le montant PAYÉ,
--                               taux configurables par restaurant (n° 3).
--   4. annuler_encaissement   — refusé sur une note payée : on rembourse (n° 4).
--   5. caisse_changer_quantite — la remise de ligne suit la quantité (n° 5).
--   6. remise_happy_hour      — le jour d'une plage qui franchit minuit est celui
--                               de son DÉBUT (n° 9).
-- Le code Dart de la caisse (packages/guesto_core) applique déjà ces règles :
-- ce patch met le cloud et le back-office d'accord avec elle.
-- ===========================================================================


-- ---------------------------------------------------------------------------
-- 0. TAUX DE COMMISSION CONFIGURABLES
-- ---------------------------------------------------------------------------
-- CLAUDE.md : « 8 % (50 % client / 25 % serveur / 25 % Guesto) : hypothèses
-- configurables, jamais en dur ». Les trois parts, en pourcentage du total payé.
alter table restaurants
  add column if not exists points_client_pct          numeric(5,2) not null default 4,
  add column if not exists points_serveur_pct         numeric(5,2) not null default 2,
  add column if not exists commission_plateforme_pct  numeric(5,2) not null default 2;

comment on column restaurants.points_client_pct is
  'Part du montant PAYÉ reversée en points aux convives connectés (4 % par défaut).';
comment on column restaurants.points_serveur_pct is
  'Part du montant payé reversée en points au serveur (2 % par défaut).';
comment on column restaurants.commission_plateforme_pct is
  'Part du montant payé qui revient à la plateforme (2 % par défaut).';


-- ---------------------------------------------------------------------------
-- 1. TVA : LES FRAIS DE LIVRAISON SONT VENTILÉS
-- ---------------------------------------------------------------------------
-- Base : la version avec prorata de remises-et-annulations.sql. Les frais
-- s'ajoutent APRÈS la remise (elle ne porte que sur les lignes, comme dans
-- recalculer_total_commande), au taux par défaut du restaurant (19 % : une
-- prestation de service). La ventilation somme donc le total de la commande.
create or replace function order_tva(p_order uuid)
returns table (
  taux        numeric(5,2),
  base_ht     numeric(12,3),
  montant_tva numeric(12,3),
  total_ttc   numeric(12,3)
)
language sql
stable
security definer
set search_path = public
as $$
  with lignes as (
    select coalesce(i.tva_taux, 19) as taux,
           sum(case when coalesce(i.offert, false) then 0
                    else greatest(i.unit_price * i.qty - coalesce(i.remise_montant, 0), 0)
               end) as ttc
      from order_items i
     where i.order_id = p_order
       and coalesce(to_jsonb(i) ->> 'item_status', 'accepted') <> 'rejected'
     group by coalesce(i.tva_taux, 19)
  ),
  brut as (select coalesce(sum(ttc), 0) as s from lignes),
  remise as (select coalesce(remise_montant, 0) as r from orders where id = p_order),
  proratees as (
    select l.taux,
           case when b.s > 0
                then round(l.ttc - rm.r * l.ttc / b.s, 3)
                else 0 end as ttc,
           row_number() over (order by l.ttc desc, l.taux) as rang
      from lignes l cross join brut b cross join remise rm
  ),
  du as (select greatest(b.s - rm.r, 0) as montant from brut b cross join remise rm),
  ajustees as (
    select p.taux,
           case when p.rang = 1
                then p.ttc + ((select montant from du) - (select coalesce(sum(ttc), 0) from proratees))
                else p.ttc
           end as ttc
      from proratees p
  ),
  frais as (
    select coalesce(o.frais_livraison, 0) as montant,
           coalesce((to_jsonb(r) ->> 'tva_taux_defaut')::numeric, 19) as taux
      from orders o
      join restaurants r on r.id = o.restaurant_id
     where o.id = p_order
  ),
  groupes as (
    select x.taux, sum(x.ttc) as ttc
      from (
        select taux, ttc from ajustees
        union all
        select taux, montant from frais where montant > 0
      ) x
     group by x.taux
  )
  select taux::numeric(5,2),
         round(ttc / (1 + taux / 100), 3)       as base_ht,
         ttc - round(ttc / (1 + taux / 100), 3) as montant_tva,
         ttc                                    as total_ttc
    from groupes
   where ttc > 0
   order by taux;
$$;

revoke all on function order_tva(uuid) from public;
grant execute on function order_tva(uuid) to anon, authenticated;


-- ---------------------------------------------------------------------------
-- 2. NOTE PARTAGÉE : LA SOMME DES PARTS VAUT EXACTEMENT LE TOTAL
-- ---------------------------------------------------------------------------
-- Méthode du PLUS FORT RESTE, en millimes : chaque convive reçoit la partie
-- entière de sa part, puis le(s) millime(s) qui restent vont à ceux dont la
-- fraction perdue est la plus grande. Le total réparti est
--   max(Σ lignes − remise de note, 0) + frais de livraison.
create or replace function note_repartition(p_order uuid)
returns table (
  participant_id uuid,
  nom            text,
  du             numeric(12,3),
  regle          numeric(12,3),
  restant        numeric(12,3)
)
language sql
stable
security definer
set search_path = public
as $$
  with lignes as (
    select i.participant_id,
           sum(case when coalesce(i.offert, false) then 0
                    else greatest(i.unit_price * i.qty - coalesce(i.remise_montant, 0), 0)
               end) as brut
      from order_items i
     where i.order_id = p_order
       and coalesce(to_jsonb(i) ->> 'item_status', 'accepted') <> 'rejected'
     group by i.participant_id
  ),
  tot as (select coalesce(sum(brut), 0) as s from lignes),
  cible as (
    select (greatest((select s from tot) - coalesce(o.remise_montant, 0), 0)
            + coalesce(o.frais_livraison, 0)) * 1000 as millimes
      from orders o where o.id = p_order
  ),
  base as (
    select l.participant_id,
           case when tt.s > 0 then floor(c.millimes * l.brut / tt.s) else 0 end as plancher,
           case when tt.s > 0
                then (c.millimes * l.brut / tt.s) - floor(c.millimes * l.brut / tt.s)
                else 0 end as fraction
      from lignes l cross join tot tt cross join cible c
  ),
  rang as (
    select b.participant_id, b.plancher,
           row_number() over (order by b.fraction desc, b.participant_id nulls last) as rn,
           (select millimes from cible) - sum(b.plancher) over () as reste_total
      from base b
  ),
  parts as (
    select participant_id,
           (plancher + case when rn <= reste_total then 1 else 0 end) / 1000.0 as du
      from rang
  ),
  regles as (
    select p.participant_id, coalesce(sum(p.amount), 0) as regle
      from payments p
     where p.order_id = p_order and p.state = 'succeeded'
     group by p.participant_id
  )
  select parts.participant_id,
         coalesce(op.display_name, 'Sans convive') as nom,
         parts.du::numeric(12,3),
         coalesce(r.regle, 0)::numeric(12,3) as regle,
         greatest(parts.du - coalesce(r.regle, 0), 0)::numeric(12,3) as restant
    from parts
    left join order_participants op on op.id = parts.participant_id
    left join regles r on r.participant_id is not distinct from parts.participant_id
   order by (parts.participant_id is null), nom;
$$;

revoke all on function note_repartition(uuid) from public;
grant execute on function note_repartition(uuid) to anon, authenticated;


-- ---------------------------------------------------------------------------
-- 3. POINTS DE FIDÉLITÉ SUR LE MONTANT PAYÉ
-- ---------------------------------------------------------------------------
-- Avant : les convives touchaient 4 % du prix PLEIN de leurs lignes (remises et
-- offerts ignorés) tandis que le serveur touchait 2 % du prix payé. Désormais
-- tout part du montant PAYÉ (`total_amount`, remises déduites, frais compris) :
-- chaque convive reçoit sa part de ce montant, au prorata de ses lignes nettes.
-- Les taux viennent des colonnes de `restaurants` (voir section 0).
create or replace function distribute_loyalty_points()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  p            record;
  v_total      numeric := new.total_amount;
  v_somme      numeric;
  v_pct_client numeric;
  v_pct_serveur numeric;
  v_pct_plateforme numeric;
begin
  if new.status <> 'paid' or old.status = 'paid' or v_total <= 0 then
    return new;
  end if;

  select coalesce(points_client_pct, 4),
         coalesce(points_serveur_pct, 2),
         coalesce(commission_plateforme_pct, 2)
    into v_pct_client, v_pct_serveur, v_pct_plateforme
    from restaurants where id = new.restaurant_id;

  select coalesce(sum(case when coalesce(oi.offert, false) then 0
                           else greatest(oi.unit_price * oi.qty - coalesce(oi.remise_montant, 0), 0) end), 0)
    into v_somme
    from order_items oi
   where oi.order_id = new.id
     and coalesce(to_jsonb(oi) ->> 'item_status', 'accepted') <> 'rejected';

  -- Part client : le montant payé, réparti entre les convives CONNECTÉS au
  -- prorata de leurs lignes nettes ; les invités sans compte ne cumulent pas.
  if v_somme > 0 then
    for p in
      select op.client_id,
             sum(case when coalesce(oi.offert, false) then 0
                      else greatest(oi.unit_price * oi.qty - coalesce(oi.remise_montant, 0), 0) end) as net
        from order_participants op
        join order_items oi on oi.participant_id = op.id
       where op.order_id = new.id
         and op.client_id is not null
         and coalesce(to_jsonb(oi) ->> 'item_status', 'accepted') <> 'rejected'
       group by op.client_id
    loop
      if round(v_total * (p.net / v_somme) * v_pct_client) <> 0 then
        insert into points_transactions (profile_id, restaurant_id, order_id, type, points, label)
        values (p.client_id, new.restaurant_id, new.id, 'earned',
                round(v_total * (p.net / v_somme) * v_pct_client)::int,
                'Points fidélité — commande #' || coalesce(new.order_number::text, '—'));
      end if;
    end loop;
  end if;

  -- Part serveur.
  if new.server_id is not null and round(v_total * v_pct_serveur) <> 0 then
    insert into points_transactions (profile_id, restaurant_id, order_id, type, points, label)
    values (new.server_id, new.restaurant_id, new.id, 'earned',
            round(v_total * v_pct_serveur)::int,
            'Commission service — commande #' || coalesce(new.order_number::text, '—'));
  end if;

  -- Part plateforme.
  insert into platform_revenues (restaurant_id, order_id, kind, amount)
  values (new.restaurant_id, new.id, 'commission', round(v_total * v_pct_plateforme / 100, 3));

  return new;
end $$;

-- (le trigger orders_distribute_points existe déjà : create or replace suffit)


-- ---------------------------------------------------------------------------
-- 4. UNE NOTE PAYÉE SE REMBOURSE, ELLE NE SE DÉFAIT PAS
-- ---------------------------------------------------------------------------
-- Base : la version de paiements-multiples.sql, plus le garde-fou.
create or replace function annuler_encaissement(
  p_payment uuid,
  p_motif   text,
  p_server  uuid default null,
  p_nom     text default null
)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto   uuid;
  v_order   uuid;
  v_montant numeric(12,3);
  v_restant numeric(12,3);
begin
  if p_motif is null or btrim(p_motif) = '' then
    raise exception 'Le motif est obligatoire pour annuler un règlement.';
  end if;

  select restaurant_id, order_id, amount into v_resto, v_order, v_montant
    from payments where id = p_payment and state = 'succeeded';

  if v_resto is null then
    raise exception 'Règlement introuvable, ou déjà annulé.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''annuler ce règlement.';
  end if;
  if (select status::text from orders where id = v_order) = 'paid' then
    raise exception 'Cette note est payée : faites un remboursement.';
  end if;

  update payments set state = 'refunded' where id = p_payment;

  v_restant := montant_restant(v_order);
  update orders
     set payment_status = case when v_restant <= 0 then 'paid'
                               when v_restant < total_amount then 'partial'
                               else 'unpaid' end
   where id = v_order;

  perform _journaliser(v_resto, 'annulation', v_order, v_montant,
                       format('règlement annulé : %s', btrim(p_motif)), p_server, p_nom);
  return v_restant;
end $$;

revoke all on function annuler_encaissement(uuid, text, uuid, text) from public;
grant execute on function annuler_encaissement(uuid, text, uuid, text) to authenticated;


-- ---------------------------------------------------------------------------
-- 5. LA REMISE DE LIGNE SUIT LA QUANTITÉ
-- ---------------------------------------------------------------------------
-- Base : edition-lignes-caisse.sql. Une remise de 2,500 sur 3 articles devient
-- 1,667 sur 2 au lieu de rester à 2,500 (et de dépasser le brut).
create or replace function caisse_changer_quantite(
  p_item   uuid,
  p_qty    int,
  p_server uuid default null,
  p_nom    text default null
)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto   uuid;
  v_order   uuid;
  v_statut  text;
  v_nom     text;
  v_avant   int;
begin
  if p_qty is null or p_qty < 1 then
    raise exception 'Pour retirer un plat, utilisez « Annuler la ligne » — un motif est obligatoire.';
  end if;

  select o.restaurant_id, o.id, o.status::text, i.product_name, i.qty
    into v_resto, v_order, v_statut, v_nom, v_avant
    from order_items i
    join orders o on o.id = i.order_id
   where i.id = p_item;

  if v_resto is null then
    raise exception 'Ligne introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit de modifier cette ligne.';
  end if;
  if v_statut in ('paid', 'cancelled') then
    raise exception 'Cette note est close : ses lignes ne changent plus.';
  end if;
  if v_avant = p_qty then
    return p_qty;
  end if;

  update order_items
     set qty = p_qty,
         remise_montant = case when qty > 0 then round(remise_montant * p_qty / qty, 3) else 0 end
   where id = p_item;

  perform _journaliser(
    v_resto, 'quantite', v_order, null,
    format('%s : %s → %s', v_nom, v_avant, p_qty),
    p_server, p_nom);
  return p_qty;
end $$;

revoke all on function caisse_changer_quantite(uuid, int, uuid, text) from public;
grant execute on function caisse_changer_quantite(uuid, int, uuid, text) to authenticated;


-- ---------------------------------------------------------------------------
-- 6. HAPPY HOUR : LE JOUR EST CELUI DU DÉBUT DE LA PLAGE
-- ---------------------------------------------------------------------------
-- « Dimanche 22:00-02:00 » continue le lundi à 01:30. Avant, le jour était testé
-- sur l'instant courant et la plage s'arrêtait à minuit.
create or replace function remise_happy_hour(p_restaurant uuid, p_category uuid)
returns numeric
language sql
stable
security definer
set search_path = public
as $$
  with maintenant as (
    select (now() at time zone r.fuseau) as t
      from restaurants r
     where r.id = p_restaurant
  )
  select coalesce(max(h.remise_pourcent), 0)
    from happy_hours h
    cross join maintenant m
   where h.restaurant_id = p_restaurant
     and h.actif
     and (cardinality(h.category_ids) = 0 or p_category = any (h.category_ids))
     and (
       case
         when h.debut <= h.fin then
           m.t::time between h.debut and h.fin
           and (cardinality(h.jours) = 0
                or extract(dow from m.t)::smallint = any (h.jours))
         else
           -- Franchit minuit : la soirée (après le début) compte pour le jour
           -- COURANT ; le petit matin (avant la fin) compte pour la VEILLE.
           (m.t::time >= h.debut
            and (cardinality(h.jours) = 0
                 or extract(dow from m.t)::smallint = any (h.jours)))
           or
           (m.t::time <= h.fin
            and (cardinality(h.jours) = 0
                 or extract(dow from (m.t - interval '1 day'))::smallint = any (h.jours)))
       end
     );
$$;

revoke all on function remise_happy_hour(uuid, uuid) from public;
grant execute on function remise_happy_hour(uuid, uuid) to anon, authenticated;

notify pgrst, 'reload schema';


-- ===========================================================================
-- VÉRIFICATION — lancez ces requêtes après le patch.
-- ===========================================================================
-- 1. Les colonnes de commission existent (3 lignes attendues).
select column_name, column_default
  from information_schema.columns
 where table_name = 'restaurants'
   and column_name in ('points_client_pct', 'points_serveur_pct', 'commission_plateforme_pct');

-- 2. order_tva ventile les frais : sur une commande de livraison, la somme des
--    total_ttc doit être égale à total_amount.
--    select o.id, o.total_amount, (select sum(total_ttc) from order_tva(o.id))
--      from orders o where o.frais_livraison > 0 limit 5;

-- 3. note_repartition : la somme des parts doit être égale à total_amount.
--    select o.id, o.total_amount, (select sum(du) from note_repartition(o.id))
--      from orders o where o.status = 'paid' limit 10;

-- 4. Les fonctions redéfinies portent bien les nouvelles règles.
select 'order_tva (frais)' as controle, prosrc ilike '%frais%' as ok
  from pg_proc where proname = 'order_tva'
union all select 'note_repartition (plus fort reste)', prosrc ilike '%fraction%'
  from pg_proc where proname = 'note_repartition'
union all select 'points sur le montant payé', prosrc ilike '%points_client_pct%'
  from pg_proc where proname = 'distribute_loyalty_points'
union all select 'annuler_encaissement (note payée)', prosrc ilike '%faites un remboursement%'
  from pg_proc where proname = 'annuler_encaissement'
union all select 'remise suit la quantité', prosrc ilike '%remise_montant * p_qty%'
  from pg_proc where proname = 'caisse_changer_quantite'
union all select 'happy hour (jour de début)', prosrc ilike '%interval ''1 day''%'
  from pg_proc where proname = 'remise_happy_hour';
