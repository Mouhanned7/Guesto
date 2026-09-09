-- ===========================================================================
-- Remises, plats offerts, annulations de lignes — TRACÉS
-- ===========================================================================
-- À jouer dans le SQL Editor de Supabase. Idempotent.
--
-- ── Pourquoi la trace n'est pas une option ─────────────────────────────────
-- Un restaurant accorde des remises tous les jours, offre un dessert, annule
-- un plat renvoyé. Sans ces gestes, la caisse est inutilisable. Mais une
-- remise non tracée, c'est de la caisse qui disparaît : c'est le PREMIER
-- vecteur de fraude en restauration.
--
-- D'où la règle appliquée ici : **aucune de ces quatre fonctions n'écrit sans
-- journaliser**. Le journal (`caisse_operations`, caisse-pin.sql) enregistre
-- qui, quand, combien, pourquoi — dans la même transaction que le geste. On ne
-- peut pas accorder une remise sans laisser de trace, même en se trompant.
--
-- ── Ce que change ce patch dans le calcul ──────────────────────────────────
-- `orders.total_amount` devient LE MONTANT DÛ, et non plus la somme des
-- lignes :
--
--     total = Σ (prix × qté − remise_ligne)   sur les lignes ni refusées ni
--                                             offertes
--           − remise_commande
--
-- C'est le seul sens qui reste vrai partout : le back-office, le ticket, le
-- rapport Z et l'encaissement lisent tous ce champ, et ils doivent tous parler
-- du même chiffre — celui que le client sort de sa poche.
--
-- ⚠️ Conséquence assumée : une remise réduit le chiffre d'affaires et donc la
-- commission. C'est correct — une remise EST une baisse de recette.
--
-- ── Annulation : on réutilise `item_status = 'rejected'` ───────────────────
-- Pas de nouveau statut. `rejected` est déjà exclu du total, de la TVA et de
-- l'écran de cuisine (`station_orders`) : inventer une seconde valeur aurait
-- obligé à modifier ces trois chemins, avec la certitude d'en oublier un.
-- Le MOTIF, lui, est nouveau, et il est obligatoire.
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- 1. Les colonnes
-- ---------------------------------------------------------------------------
alter table order_items
  add column if not exists remise_montant numeric(10,3) not null default 0,
  add column if not exists offert         boolean       not null default false,
  add column if not exists annule_motif   text;

do $$
begin
  if not exists (
    select 1 from pg_constraint
     where conname = 'order_items_remise_positive'
  ) then
    alter table order_items
      add constraint order_items_remise_positive check (remise_montant >= 0);
  end if;
end $$;

alter table orders
  add column if not exists remise_montant numeric(10,3) not null default 0,
  add column if not exists remise_motif   text;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'orders_remise_positive'
  ) then
    alter table orders
      add constraint orders_remise_positive check (remise_montant >= 0);
  end if;
end $$;

comment on column order_items.remise_montant is
  'Remise en valeur sur CETTE ligne (déjà multipliée par la quantité).';
comment on column order_items.offert is
  'Plat offert — geste commercial. DISTINCT d''une remise à 100 % : la statistique n''est pas la même.';
comment on column order_items.annule_motif is
  'Pourquoi la ligne a été annulée après envoi. Obligatoire à l''annulation.';
comment on column orders.remise_montant is
  'Remise en valeur sur la NOTE entière, après les remises de ligne.';

-- ---------------------------------------------------------------------------
-- 2. Le calcul du montant dû — un seul endroit
-- ---------------------------------------------------------------------------
-- Extrait du trigger pour être appelable directement : une remise posée sur la
-- commande ne passe pas par `order_items`, et devait pourtant recalculer le
-- total. Deux copies de cette formule auraient divergé au premier changement.
create or replace function recalculer_total_commande(p_order uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_lignes numeric(12,3);
  v_remise numeric(12,3);
begin
  select coalesce(sum(
           case
             when coalesce(i.offert, false) then 0
             -- `greatest(..., 0)` : une remise supérieure au prix ne crée pas
             -- une ligne négative qui rembourserait le reste de la note.
             else greatest(i.unit_price * i.qty - coalesce(i.remise_montant, 0), 0)
           end), 0)
    into v_lignes
    from order_items i
   where i.order_id = p_order
     and coalesce(to_jsonb(i) ->> 'item_status', 'accepted') <> 'rejected';

  select coalesce(remise_montant, 0) into v_remise from orders where id = p_order;

  update orders
     set total_amount = greatest(v_lignes - v_remise, 0)
   where id = p_order;
end $$;

create or replace function refresh_order_total()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  perform recalculer_total_commande(coalesce(new.order_id, old.order_id));
  return null;
end $$;

-- Le trigger existe déjà (schema.sql) et pointe sur la fonction qu'on vient de
-- remplacer : rien à recréer. On le recrée quand même, au cas où une base
-- l'aurait perdu — c'est le genre de chose qui ne se remarque qu'au moment où
-- un total reste à zéro.
drop trigger if exists order_items_refresh_total on order_items;
create trigger order_items_refresh_total
  after insert or update or delete on order_items
  for each row execute function refresh_order_total();

-- ---------------------------------------------------------------------------
-- 3. Qui a le droit, et comment on journalise
-- ---------------------------------------------------------------------------
-- Le personnel du restaurant : l'owner, ou un serveur actif. Le convive, non —
-- il ne s'accorde pas ses propres remises.
create or replace function _peut_geste_caisse(p_restaurant uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select is_owner_of(p_restaurant)
      or is_active_server_of(p_restaurant)
      or is_admin();
$$;

-- Écrit la trace. Rattachée à la session de caisse ouverte s'il y en a une :
-- c'est ce qui fait apparaître la remise dans le rapport Z du service, et non
-- dans un journal que personne ne relit.
create or replace function _journaliser(
  p_restaurant uuid,
  p_type       text,
  p_order      uuid,
  p_montant    numeric,
  p_motif      text,
  p_server     uuid,
  p_nom        text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_session uuid;
begin
  select id into v_session
    from caisse_sessions
   where restaurant_id = p_restaurant
     and fermee_le is null
   limit 1;

  insert into caisse_operations
    (restaurant_id, session_id, type, server_id, profile_id, nom_affiche,
     order_id, montant, motif)
  values
    (p_restaurant, v_session, p_type, p_server, auth.uid(),
     coalesce(p_nom, 'Compte du restaurant'), p_order, p_montant, p_motif);
end $$;

-- ---------------------------------------------------------------------------
-- 4. Remise sur UNE LIGNE
-- ---------------------------------------------------------------------------
-- En valeur OU en pourcentage — le pourcentage est converti ici, jamais dans
-- l'interface : c'est le serveur qui doit décider du millime, sinon deux
-- écrans arrondissent différemment et la note ne tombe plus juste.
create or replace function remise_ligne(
  p_item      uuid,
  p_montant   numeric default null,
  p_pourcent  numeric default null,
  p_motif     text    default null,
  p_server    uuid    default null,
  p_nom       text    default null
)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto  uuid;
  v_order  uuid;
  v_statut text;
  v_brut   numeric(12,3);
  v_remise numeric(12,3);
begin
  select o.restaurant_id, o.id, o.status::text, i.unit_price * i.qty
    into v_resto, v_order, v_statut, v_brut
    from order_items i
    join orders o on o.id = i.order_id
   where i.id = p_item;

  if v_resto is null then
    raise exception 'Ligne introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''accorder une remise ici.';
  end if;
  -- UNE NOTE CLOSE NE BOUGE PLUS. Modifier une ligne payée recalculerait
  -- `total_amount` à la baisse pendant que le règlement, lui, resterait : la
  -- note passerait en trop-perçu, et le rapport Z déjà édité deviendrait faux.
  if v_statut in ('paid', 'cancelled') then
    raise exception 'Cette note est close : ses lignes ne changent plus.';
  end if;

  if p_pourcent is not null then
    if p_pourcent < 0 or p_pourcent > 100 then
      raise exception 'Le pourcentage doit être compris entre 0 et 100.';
    end if;
    v_remise := round(v_brut * p_pourcent / 100, 3);
  else
    v_remise := round(coalesce(p_montant, 0), 3);
  end if;

  if v_remise < 0 then
    raise exception 'Une remise ne peut pas être négative.';
  end if;
  -- Plafonnée au prix de la ligne : au-delà, ce n'est plus une remise, c'est
  -- un plat offert — et ce geste-là porte un autre nom et une autre statistique.
  if v_remise > v_brut then
    v_remise := v_brut;
  end if;

  update order_items set remise_montant = v_remise where id = p_item;
  perform recalculer_total_commande(v_order);

  perform _journaliser(v_resto, 'remise', v_order, v_remise,
                       coalesce(p_motif, 'remise sur une ligne'), p_server, p_nom);
  return v_remise;
end $$;

-- ---------------------------------------------------------------------------
-- 5. Plat OFFERT
-- ---------------------------------------------------------------------------
-- Distinct d'une remise à 100 % : un geste commercial ne se compte pas comme
-- une baisse de prix. Le plat reste sur la note, à zéro, et la cuisine l'a bien
-- préparé — c'est une perte de marge, pas une vente manquée.
create or replace function offrir_ligne(
  p_item   uuid,
  p_offert boolean default true,
  p_motif  text    default null,
  p_server uuid    default null,
  p_nom    text    default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto  uuid;
  v_order  uuid;
  v_statut text;
  v_brut   numeric(12,3);
begin
  select o.restaurant_id, o.id, o.status::text, i.unit_price * i.qty
    into v_resto, v_order, v_statut, v_brut
    from order_items i
    join orders o on o.id = i.order_id
   where i.id = p_item;

  if v_resto is null then
    raise exception 'Ligne introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''offrir un plat ici.';
  end if;
  if v_statut in ('paid', 'cancelled') then
    raise exception 'Cette note est close : ses lignes ne changent plus.';
  end if;

  update order_items set offert = p_offert where id = p_item;
  perform recalculer_total_commande(v_order);

  perform _journaliser(
    v_resto, 'offert', v_order,
    case when p_offert then v_brut else 0 end,
    coalesce(p_motif, case when p_offert then 'plat offert' else 'offert annulé' end),
    p_server, p_nom);
  return p_offert;
end $$;

-- ---------------------------------------------------------------------------
-- 6. ANNULER une ligne déjà envoyée
-- ---------------------------------------------------------------------------
-- MOTIF OBLIGATOIRE. C'est le geste par lequel un plat disparaît d'une note
-- après avoir été préparé : sans raison écrite, il est indistinguable d'un vol.
create or replace function annuler_ligne(
  p_item   uuid,
  p_motif  text,
  p_server uuid default null,
  p_nom    text default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto  uuid;
  v_order  uuid;
  v_statut text;
  v_brut   numeric(12,3);
begin
  if p_motif is null or btrim(p_motif) = '' then
    raise exception 'Le motif d''annulation est obligatoire.';
  end if;

  select o.restaurant_id, o.id, o.status::text, i.unit_price * i.qty
    into v_resto, v_order, v_statut, v_brut
    from order_items i
    join orders o on o.id = i.order_id
   where i.id = p_item;

  if v_resto is null then
    raise exception 'Ligne introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''annuler une ligne ici.';
  end if;
  -- Une note PAYÉE ne se corrige pas en retirant un plat : le règlement est
  -- déjà encaissé. C'est un remboursement (`annuler_encaissement`), pas une
  -- annulation de ligne.
  if v_statut in ('paid', 'cancelled') then
    raise exception 'Cette note est close : annulez plutôt le règlement.';
  end if;

  -- `rejected` est déjà exclu partout : total, TVA, écran de cuisine. On
  -- réutilise plutôt que d'inventer un statut qu'il faudrait câbler ailleurs.
  update order_items
     set item_status  = 'rejected',
         annule_motif = btrim(p_motif)
   where id = p_item;

  perform recalculer_total_commande(v_order);
  perform _journaliser(v_resto, 'annulation', v_order, v_brut,
                       btrim(p_motif), p_server, p_nom);
  return true;
end $$;

-- ---------------------------------------------------------------------------
-- 7. Remise sur LA NOTE
-- ---------------------------------------------------------------------------
create or replace function remise_commande(
  p_order    uuid,
  p_montant  numeric default null,
  p_pourcent numeric default null,
  p_motif    text    default null,
  p_server   uuid    default null,
  p_nom      text    default null
)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto  uuid;
  v_statut text;
  v_lignes numeric(12,3);
  v_remise numeric(12,3);
begin
  select restaurant_id, status::text into v_resto, v_statut
    from orders where id = p_order;

  if v_resto is null then
    raise exception 'Commande introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''accorder une remise ici.';
  end if;
  -- Une note payée est close. La rouvrir pour y poser une remise ferait
  -- diverger la caisse comptée du rapport déjà édité.
  if v_statut in ('paid', 'cancelled') then
    raise exception 'Cette note est close : la remise n''est plus possible.';
  end if;

  -- Base = les lignes APRÈS remises de ligne et offerts. Un pourcentage
  -- s'applique à ce qui reste dû, pas au prix catalogue.
  select coalesce(sum(
           case when coalesce(i.offert, false) then 0
                else greatest(i.unit_price * i.qty - coalesce(i.remise_montant, 0), 0)
           end), 0)
    into v_lignes
    from order_items i
   where i.order_id = p_order
     and coalesce(to_jsonb(i) ->> 'item_status', 'accepted') <> 'rejected';

  if p_pourcent is not null then
    if p_pourcent < 0 or p_pourcent > 100 then
      raise exception 'Le pourcentage doit être compris entre 0 et 100.';
    end if;
    v_remise := round(v_lignes * p_pourcent / 100, 3);
  else
    v_remise := round(coalesce(p_montant, 0), 3);
  end if;

  if v_remise < 0 then
    raise exception 'Une remise ne peut pas être négative.';
  end if;
  if v_remise > v_lignes then
    v_remise := v_lignes;
  end if;

  update orders
     set remise_montant = v_remise,
         remise_motif   = nullif(btrim(coalesce(p_motif, '')), '')
   where id = p_order;

  perform recalculer_total_commande(p_order);
  perform _journaliser(v_resto, 'remise', p_order, v_remise,
                       coalesce(p_motif, 'remise sur la note'), p_server, p_nom);
  return v_remise;
end $$;

-- ---------------------------------------------------------------------------
-- 8. La TVA suit les remises — sinon le ticket est faux
-- ---------------------------------------------------------------------------
-- Une remise de note ne porte sur aucun taux en particulier : elle se répartit
-- au PRORATA du poids de chaque taux. Sans cela, un ticket mêlant 13 % et 19 %
-- afficherait une ventilation dont la somme ne tombe pas sur le montant payé —
-- et c'est exactement ce qu'un contrôle fiscal regarde.
--
-- ⚠️ LE RÉSIDU D'ARRONDI. Répartir 3,000 DT sur deux taux donne deux montants
-- arrondis au millime dont la somme peut manquer d'un millime. On l'absorbe sur
-- le taux le PLUS LOURD, celui où il pèse le moins relativement. Sans cet
-- ajustement, « bases + TVA = TTC » finirait par être faux d'un millime, et
-- c'est le genre d'écart qui coûte une journée à retrouver.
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
  )
  select taux,
         round(ttc / (1 + taux / 100), 3)       as base_ht,
         ttc - round(ttc / (1 + taux / 100), 3) as montant_tva,
         ttc                                    as total_ttc
    from ajustees
   where ttc > 0
   order by taux;
$$;

revoke all on function order_tva(uuid) from public;
grant execute on function order_tva(uuid) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 9. Droits d'exécution
-- ---------------------------------------------------------------------------
-- `authenticated` seulement : ces gestes appartiennent au personnel, et chaque
-- fonction revérifie le périmètre. Jamais `anon` — un convive ne s'accorde pas
-- de remise.
revoke all on function remise_ligne(uuid, numeric, numeric, text, uuid, text) from public;
grant execute on function remise_ligne(uuid, numeric, numeric, text, uuid, text) to authenticated;

revoke all on function offrir_ligne(uuid, boolean, text, uuid, text) from public;
grant execute on function offrir_ligne(uuid, boolean, text, uuid, text) to authenticated;

revoke all on function annuler_ligne(uuid, text, uuid, text) from public;
grant execute on function annuler_ligne(uuid, text, uuid, text) to authenticated;

revoke all on function remise_commande(uuid, numeric, numeric, text, uuid, text) from public;
grant execute on function remise_commande(uuid, numeric, numeric, text, uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 10. Rattrapage des totaux existants
-- ---------------------------------------------------------------------------
-- Les commandes en cours ont été calculées par l'ancienne formule. Sans ce
-- passage, elles garderaient leur total jusqu'à la prochaine modification de
-- ligne — et personne ne comprendrait pourquoi certaines notes ignorent les
-- remises. Bornée aux commandes VIVANTES : réécrire l'historique payé
-- fausserait des rapports Z déjà édités.
update orders o
   set total_amount = greatest(calcul.lignes - coalesce(o.remise_montant, 0), 0)
  from (
    select oo.id,
           coalesce(sum(
             case when coalesce(i.offert, false) then 0
                  else greatest(i.unit_price * i.qty - coalesce(i.remise_montant, 0), 0)
             end), 0) as lignes
      from orders oo
      left join order_items i
        on i.order_id = oo.id
       and coalesce(to_jsonb(i) ->> 'item_status', 'accepted') <> 'rejected'
     where oo.status not in ('paid', 'cancelled')
     group by oo.id
  ) as calcul
 where calcul.id = o.id;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
-- 1) Les colonnes et les quatre fonctions.
select 'order_items.remise_montant' as objet,
       case when exists (select 1 from information_schema.columns
                          where table_name='order_items' and column_name='remise_montant')
            then 'présente' else 'ABSENTE' end as etat
union all select 'order_items.offert',
       case when exists (select 1 from information_schema.columns
                          where table_name='order_items' and column_name='offert')
            then 'présente' else 'ABSENTE' end
union all select 'orders.remise_montant',
       case when exists (select 1 from information_schema.columns
                          where table_name='orders' and column_name='remise_montant')
            then 'présente' else 'ABSENTE' end
union all select 'remise_ligne',
       case when exists (select 1 from pg_proc where proname='remise_ligne')
            then 'présente' else 'ABSENTE' end
union all select 'offrir_ligne',
       case when exists (select 1 from pg_proc where proname='offrir_ligne')
            then 'présente' else 'ABSENTE' end
union all select 'annuler_ligne',
       case when exists (select 1 from pg_proc where proname='annuler_ligne')
            then 'présente' else 'ABSENTE' end
union all select 'remise_commande',
       case when exists (select 1 from pg_proc where proname='remise_commande')
            then 'présente' else 'ABSENTE' end;

-- 2) LA VÉRIFICATION QUI COMPTE. Sur une commande réelle mêlant deux taux,
--    posez une remise de note, puis contrôlez que la ventilation retombe
--    EXACTEMENT sur le montant dû — au millime près, pas « à peu près ».
--
-- select o.total_amount as du,
--        (select sum(total_ttc) from order_tva(o.id)) as somme_ventilation,
--        o.total_amount - (select sum(total_ttc) from order_tva(o.id)) as ecart
--   from orders o where o.id = '<uuid>';
--   -- `ecart` DOIT valoir 0.000
--
-- 3) La trace existe-t-elle ? Chaque geste doit avoir sa ligne, nominative.
-- select created_at, type, nom_affiche, montant, motif
--   from caisse_operations
--  where order_id = '<uuid>' order by created_at;
