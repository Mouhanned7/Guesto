-- ===========================================================================
-- Marquage « fait » à l'ASSIETTE — rattrapage + découpage des quantités
-- ===========================================================================
-- À jouer dans le SQL Editor de Supabase.
--
-- ── Pourquoi ce fichier existe ─────────────────────────────────────────────
-- `stations.sql` a été rejoué, mais dans une version antérieure au dernier
-- amendement : la base porte déjà `station_orders(p_code, p_inclure_faites)`
-- et pourtant toujours l'ancienne table `station_done` et l'ancienne fonction
-- `station_marquer_fait`. L'App Cuisine, elle, appelle `station_article_fait`
-- — d'où le `PGRST202` sur le bouton FAIT.
--
-- ── L'UNITÉ DE TRAVAIL EST L'ASSIETTE, PAS LA LIGNE ────────────────────────
-- Une ligne « 3 × Margherita » n'est pas un travail : ce sont TROIS assiettes,
-- qui sortent l'une après l'autre, parfois à plusieurs minutes d'écart. Un
-- « ×3 » sur une seule carte oblige le cuisinier à retenir combien il en a
-- déjà passé — exactement ce que le ticket papier ne demande jamais, puisqu'on
-- y raye les plats un par un.
--
-- Le découpage se fait donc ICI, en SQL : `station_orders` renvoie une ligne
-- PAR ASSIETTE (`generate_series` sur la quantité), et le marquage porte sur
-- le couple (article, numéro d'assiette). L'App Cuisine n'a plus qu'à afficher
-- ce qu'elle reçoit — elle ne calcule rien, et deux écrans branchés sur le
-- même poste voient rigoureusement la même chose.
--
-- Chaque carte porte son rang (« 2 / 3 ») : sans lui, trois cartes identiques
-- ne se distinguent pas, et on ne sait plus laquelle on vient de rayer.
--
-- Idempotent : rejouable sans dommage.
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- 1. La table : un marquage par (poste, article, assiette)
-- ---------------------------------------------------------------------------
create table if not exists station_articles_faits (
  station_id uuid     not null references stations(id)     on delete cascade,
  item_id    uuid     not null references order_items(id)  on delete cascade,
  unite      smallint not null default 1,
  done_at    timestamptz not null default now(),
  primary key (station_id, item_id, unite)
);

-- Rattrapage si une version précédente de la table (sans `unite`) existe déjà :
-- `create table if not exists` ne l'aurait pas modifiée, et le patch aurait
-- semblé passer alors que la clé primaire serait restée au grain de la ligne.
alter table station_articles_faits
  add column if not exists unite smallint not null default 1;

do $$
declare
  v_pk text;
begin
  select conname into v_pk
    from pg_constraint
   where conrelid = 'station_articles_faits'::regclass
     and contype  = 'p'
     and array_length(conkey, 1) = 2;   -- ancienne clé (station_id, item_id)

  if v_pk is not null then
    execute format('alter table station_articles_faits drop constraint %I', v_pk);
    execute 'alter table station_articles_faits
               add primary key (station_id, item_id, unite)';
  end if;
end $$;

create index if not exists station_articles_faits_date_idx
  on station_articles_faits(station_id, done_at desc);

comment on table station_articles_faits is
  'Marquage « fait » par POSTE et par ASSIETTE : on raye plat par plat, comme sur un ticket.';
comment on column station_articles_faits.unite is
  'Rang de l''assiette dans sa ligne (1..qty). Une ligne « 3 × Margherita » en produit trois.';

-- L'ancienne table, au grain de la commande, n'a plus d'emploi. Elle est
-- retirée plutôt que laissée en place : un schéma qui garde des tables mortes
-- finit par voir quelqu'un écrire dedans.
drop table if exists station_done cascade;

-- ---------------------------------------------------------------------------
-- 2. RLS — le personnel du restaurant, et lui seul
-- ---------------------------------------------------------------------------
-- L'App Cuisine, elle, n'a pas de compte : elle passe par les fonctions
-- `security definer` ci-dessous, jamais par cette table en direct.
alter table station_articles_faits enable row level security;

drop policy if exists "articles faits : personnel" on station_articles_faits;
create policy "articles faits : personnel" on station_articles_faits
  for all
  using (
    exists (
      select 1 from stations s
       where s.id = station_articles_faits.station_id
         and (is_owner_of(s.restaurant_id) or is_active_server_of(s.restaurant_id) or is_admin())
    )
  )
  with check (
    exists (
      select 1 from stations s
       where s.id = station_articles_faits.station_id
         and (is_owner_of(s.restaurant_id) or is_active_server_of(s.restaurant_id) or is_admin())
    )
  );

-- ---------------------------------------------------------------------------
-- 3. Ce qu'un ÉCRAN DE POSTE voit : UNE LIGNE PAR ASSIETTE
-- ---------------------------------------------------------------------------
-- ⚠️ SIGNATURE DE RETOUR CHANGÉE (`qty` disparaît au profit de `unite` et
-- `unites_total`). PostgreSQL refuse un `create or replace` qui modifie le
-- type de retour : on DROP d'abord.
drop function if exists station_orders(text);
drop function if exists station_orders(text, boolean);

create or replace function station_orders(
  p_code           text,
  p_inclure_faites boolean default false
)
returns table (
  order_id      uuid,
  order_number  int,
  status        text,
  table_label   text,
  confirmed_at  timestamptz,
  item_id       uuid,
  unite         int,          -- rang de cette assiette dans sa ligne (1..n)
  unites_total  int,          -- combien d'assiettes compte la ligne
  product_name  text,
  note          text,
  client_note   text,
  diner_name    text,
  image_url     text,
  fait          boolean
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_station stations%rowtype;
begin
  select * into v_station
    from stations
   where pairing_code = upper(btrim(p_code))
     and is_active;

  if not found then
    return; -- code inconnu : aucune ligne, aucune explication
  end if;

  return query
  select o.id,
         o.order_number,
         o.status::text,
         coalesce(t.label, '—'),
         o.confirmed_at,
         i.id,
         u.rang::int,
         greatest(coalesce(i.qty, 1), 1)::int,
         i.product_name,
         coalesce(i.note, ''),
         -- `client_note` n'existe que si order-item-client-note.sql est joué.
         coalesce(to_jsonb(i) ->> 'client_note', ''),
         coalesce(p.display_name, 'client_anonyme'),
         -- LA PHOTO. C'est elle qui remplace vraiment le ticket papier : un
         -- cuisinier reconnaît un plat d'un coup d'œil bien avant de lire son
         -- nom. Instantané pris à la commande, comme le prix et le libellé.
         coalesce(i.image_url, ''),
         (d.item_id is not null) as fait
    from orders o
    join order_items i on i.order_id = o.id
    -- LE DÉCOUPAGE. Une ligne de quantité 3 donne trois lignes, numérotées
    -- 1, 2, 3. `greatest(..., 1)` protège d'une quantité nulle ou absente :
    -- `generate_series(1, 0)` ne renvoie rien, et l'assiette disparaîtrait de
    -- l'écran sans que personne le remarque.
    join lateral generate_series(1, greatest(coalesce(i.qty, 1), 1)) as u(rang)
              on true
    left join tables t on t.id = o.table_id
    left join order_participants p on p.id = i.participant_id
    left join products pr on pr.id = i.product_id
    left join station_articles_faits d
           on d.station_id = v_station.id
          and d.item_id    = i.id
          and d.unite      = u.rang
   where o.restaurant_id = v_station.restaurant_id
     -- Tableau VIDE = tout le menu.
     and (
       cardinality(v_station.category_ids) = 0
       or pr.category_id = any (v_station.category_ids)
     )
     -- Un ajout refusé par le serveur ne doit jamais atteindre la production.
     and coalesce(to_jsonb(i) ->> 'item_status', 'accepted') <> 'rejected'
     and (
       case
         -- Mode NORMAL : ce qu'il reste à préparer, assiette par assiette.
         when not p_inclure_faites then
           o.status in ('confirmed', 'preparing') and d.item_id is null
         -- Mode HISTORIQUE : ce que ce poste a terminé AUJOURD'HUI. Borné à la
         -- journée — un écran de passe n'a rien à faire de la semaine dernière,
         -- et une requête non bornée finirait par ramener tout le service d'un
         -- restaurant qui tourne depuis un an.
         else
           d.item_id is not null and d.done_at >= date_trunc('day', now())
       end
     )
   order by o.confirmed_at nulls last, o.order_number, i.id, u.rang;
end $$;

revoke all on function station_orders(text, boolean) from public;
grant execute on function station_orders(text, boolean) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 4. Le bouton « Fait » de l'App Cuisine — une assiette à la fois
-- ---------------------------------------------------------------------------
-- Cette fonction appelle `station_production_terminee` et
-- `station_commande_prete`, définies plus bas (section 5). C'est légal :
-- plpgsql ne résout les appels qu'à l'exécution, jamais à la création — et
-- tout existe bien avant que le premier cuisinier n'appuie sur FAIT.
-- Même logique que la lecture : le code d'appairage fait foi, et l'écriture
-- est bornée à ce que ce poste peut marquer.
drop function if exists station_marquer_fait(text, uuid);
-- L'ancienne forme à deux arguments rendrait tout appel ambigu face à la
-- nouvelle, dont le troisième paramètre a une valeur par défaut.
drop function if exists station_article_fait(text, uuid);

create or replace function station_article_fait(
  p_code  text,
  p_item  uuid,
  p_unite int default 1
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_station stations%rowtype;
  v_order   uuid;
begin
  select * into v_station
    from stations
   where pairing_code = upper(btrim(p_code))
     and is_active;
  if not found then
    return false;
  end if;

  -- L'article appartient-il bien au restaurant de cette station, et cette
  -- assiette existe-t-elle vraiment dans la ligne ? Sans ces deux contrôles,
  -- un code valide permettrait de rayer les lignes d'un autre établissement,
  -- ou d'inventer une quatrième assiette sur une ligne qui n'en compte trois.
  if not exists (
    select 1
      from order_items i
      join orders o on o.id = i.order_id
     where i.id = p_item
       and o.restaurant_id = v_station.restaurant_id
       and p_unite between 1 and greatest(coalesce(i.qty, 1), 1)
  ) then
    return false;
  end if;

  -- Idempotent : au passe, un bouton se presse deux fois sans le vouloir.
  insert into station_articles_faits (station_id, item_id, unite)
  values (v_station.id, p_item, p_unite::smallint)
  on conflict (station_id, item_id, unite) do nothing;

  -- La dernière assiette de la commande ? Alors elle est prête.
  --
  -- Sous `exception` : le MARQUAGE PRIME. Une commande annulée entre-temps ou
  -- une transition refusée par le trigger feraient échouer le bouton FAIT
  -- alors que le plat est bel et bien sorti — et le cuisinier appuierait en
  -- boucle sur un bouton qui a déjà fait son travail.
  begin
    select i.order_id into v_order from order_items i where i.id = p_item;
    if station_production_terminee(v_order) then
      perform station_commande_prete(v_order);
    end if;
  exception when others then
    null;
  end;

  return true;
end $$;

revoke all on function station_article_fait(text, uuid, int) from public;
grant execute on function station_article_fait(text, uuid, int) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 5. « Toutes les assiettes sont sorties » -> la commande passe PRÊTE
-- ---------------------------------------------------------------------------
-- Ce qu'un passe fait naturellement : quand la dernière assiette part, la
-- commande est prête. Autant que le système le dise tout seul — sinon le
-- serveur doit surveiller un écran pour appuyer sur un bouton que la cuisine
-- vient déjà d'appuyer.
--
-- ⚠️ QUELS ARTICLES COMPTENT. Une commande peut être partagée entre plusieurs
-- postes (cuisine + bar) : elle n'est prête que lorsque TOUS ont fini, pas
-- seulement celui qui vient de rayer. On ne regarde donc pas la station
-- courante, mais l'ensemble de la commande.
--
-- Un article n'est compté que s'il est COUVERT par au moins un poste actif du
-- restaurant. Une catégorie qu'aucun poste ne prend en charge n'apparaît sur
-- aucun écran, donc personne ne peut la rayer : l'exiger empêcherait toute
-- commande de passer prête. Le revers doit être dit — si les boissons ne sont
-- rattachées à aucun poste, la commande peut être annoncée prête alors que le
-- bar n'a rien préparé. La parade n'est pas technique : rattacher chaque
-- catégorie à un poste.
--
-- Et si AUCUN article n'est couvert, on ne touche à rien : `count(*) > 0`.
create or replace function station_production_terminee(p_order uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  with couverts as (
    select i.id,
           greatest(coalesce(i.qty, 1), 1) as unites
      from orders o
      join order_items i on i.order_id = o.id
      left join products pr on pr.id = i.product_id
     where o.id = p_order
       -- Un ajout refusé par le serveur n'a jamais été produit.
       and coalesce(to_jsonb(i) ->> 'item_status', 'accepted') <> 'rejected'
       and exists (
         select 1
           from stations s
          where s.restaurant_id = o.restaurant_id
            and s.is_active
            -- Tableau VIDE = tout le menu.
            and (
              cardinality(s.category_ids) = 0
              or pr.category_id = any (s.category_ids)
            )
       )
  )
  select count(*) > 0
     and bool_and(
           (select count(distinct d.unite)
              from station_articles_faits d
             where d.item_id = c.id) >= c.unites
         )
    from couverts c;
$$;

comment on function station_production_terminee(uuid) is
  'Toutes les assiettes couvertes par un poste actif sont-elles rayées ? Sert au passage automatique en « Prête ».';

-- Le cycle de commande n'autorise AUCUN saut (`enforce_order_transition`) :
-- depuis `confirmed`, il faut passer par `preparing` avant `served`. On franchit
-- donc les étapes une à une, et c'est le trigger — pas cette fonction — qui
-- reste juge de la légalité.
--
-- `served` s'affiche « Prête » partout ; la valeur en base ne change pas.
create or replace function station_commande_prete(p_order uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_statut text;
begin
  select status::text into v_statut from orders where id = p_order;
  if v_statut is null then
    return false;
  end if;

  -- Les gardes `and status::text = ...` rendent l'opération sûre en
  -- concurrence : deux postes qui rayent leur dernière assiette en même temps
  -- ne se marchent pas dessus, le second ne trouve simplement rien à faire.
  if v_statut = 'confirmed' then
    update orders set status = 'preparing'
     where id = p_order and status::text = 'confirmed';
    v_statut := 'preparing';
  end if;

  if v_statut = 'preparing' then
    update orders set status = 'served'
     where id = p_order and status::text = 'preparing';
    return true;
  end if;

  -- Déjà servie, payée ou annulée : rien à faire, et surtout pas d'erreur.
  return false;
end $$;

-- ---------------------------------------------------------------------------
-- 6. Annuler un « fait » — depuis l'onglet « Terminées »
-- ---------------------------------------------------------------------------
-- Une assiette rayée par erreur, ou renvoyée par le serveur : le cuisinier
-- doit pouvoir la remettre en production. Sans cela, la seule issue est de
-- refaire le plat sans que l'écran le sache.
--
-- ⚠️ CE QUE ÇA NE FAIT PAS. Si la commande était déjà passée « Prête », elle y
-- RESTE : `enforce_order_transition` interdit tout retour en arrière dans le
-- cycle (`served` ne redevient pas `preparing`), et ce n'est pas un oubli —
-- une commande annoncée au client puis discrètement dé-annoncée serait pire
-- que le problème qu'on corrige. L'assiette réapparaît donc dans « À
-- préparer », mais le serveur doit être prévenu de vive voix. L'App Cuisine
-- le dit explicitement au moment de l'annulation.
create or replace function station_article_annuler(
  p_code  text,
  p_item  uuid,
  p_unite int default 1
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_station stations%rowtype;
begin
  select * into v_station
    from stations
   where pairing_code = upper(btrim(p_code))
     and is_active;
  if not found then
    return false;
  end if;

  -- Borné à `station_id` : un poste ne peut défaire que SES propres marquages.
  -- Celui du bar sur la même commande n'est pas touché.
  delete from station_articles_faits
   where station_id = v_station.id
     and item_id    = p_item
     and unite      = p_unite::smallint;

  -- Vrai même si la ligne n'existait plus : l'état voulu est atteint. Seul un
  -- code d'appairage invalide constitue un échec — au passe, un bouton qui
  -- signale une erreur alors que tout va bien se fait appuyer trois fois.
  return true;
end $$;

revoke all on function station_article_annuler(text, uuid, int) from public;
grant execute on function station_article_annuler(text, uuid, int) to anon, authenticated;


-- ---------------------------------------------------------------------------
-- 7. Réveiller le cache de PostgREST
-- ---------------------------------------------------------------------------
-- PostgREST garde le schéma en mémoire : sans cette notification, les nouvelles
-- signatures restent introuvables (PGRST202) pendant plusieurs minutes, et on
-- croit que le patch a échoué alors qu'il a pris.
notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
-- 1) Les quatre objets, dans l'état attendu.
select 'station_articles_faits' as objet, 'table' as genre,
       case when to_regclass('public.station_articles_faits') is not null
            then 'présente' else 'ABSENTE' end as etat
union all
select 'station_done', 'table',
       case when to_regclass('public.station_done') is not null
            then 'ENCORE LÀ (anormal)' else 'ABSENTE' end
union all
select 'station_article_fait(text,uuid,int)', 'fonction',
       case when exists (
              select 1 from pg_proc
               where proname = 'station_article_fait'
                 and pg_get_function_identity_arguments(oid) = 'text, uuid, integer')
            then 'présente' else 'ABSENTE' end
union all
select 'station_marquer_fait', 'fonction',
       case when exists (select 1 from pg_proc where proname = 'station_marquer_fait')
            then 'ENCORE LÀ (anormal)' else 'ABSENTE' end
union all
select 'station_production_terminee', 'fonction',
       case when exists (select 1 from pg_proc where proname = 'station_production_terminee')
            then 'présente' else 'ABSENTE' end
union all
select 'station_commande_prete', 'fonction',
       case when exists (select 1 from pg_proc where proname = 'station_commande_prete')
            then 'présente' else 'ABSENTE' end
union all
select 'station_article_annuler', 'fonction',
       case when exists (select 1 from pg_proc where proname = 'station_article_annuler')
            then 'présente' else 'ABSENTE' end;

-- 2) Le découpage fonctionne-t-il ? Remplacez le code par celui d'un poste
--    qui a une commande en cours : une ligne « 3 × » doit donner TROIS lignes,
--    numérotées 1, 2 et 3 dans `unite`, toutes avec `unites_total` = 3.
-- select order_number, product_name, unite, unites_total, fait
--   from station_orders('XXXXXX')
--  order by order_number, product_name, unite;
--
-- 3) Le passage automatique en « Prête ». Rayez la dernière assiette d'une
--    commande depuis l'App Cuisine, puis :
-- select status, served_at from orders where id = '<uuid de la commande>';
--    `status` doit valoir 'served' (affiché « Prête » partout) et `served_at`
--    porter l'heure. Si la commande a plusieurs postes, elle ne doit basculer
--    qu'au dernier — vérifiez-le en rayant d'abord la cuisine seule.
