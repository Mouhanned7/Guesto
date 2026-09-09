-- ============================================================
-- Guesto — STATIONS DE PRODUCTION (imprimantes et écrans de poste)
-- ------------------------------------------------------------
-- Une commande confirmée ne concerne pas tout le monde de la même façon : le
-- bar n'a rien à faire des desserts, la pâtisserie rien à faire des boissons.
-- Une STATION est un poste de travail : un ensemble de CATÉGORIES du menu, et
-- une sortie — une imprimante à tickets, ou un écran posé au passe.
--
-- À la confirmation d'une commande, chaque station ne reçoit QUE ses lignes.
--
--   station « Bar »        → Boissons, Cocktails      → imprimante USB
--   station « Cuisine »    → Entrées, Plats, Pizzas   → imprimante USB
--   station « Pâtisserie » → Desserts                 → écran (téléphone)
--
-- ── CONVENTION IMPORTANTE ──────────────────────────────────────────────────
-- `category_ids` VIDE = la station prend TOUT le menu. C'est la même règle que
-- `server_restaurant_links.assigned_tables` (cf. CLAUDE.md) : un tableau vide
-- ne veut pas dire « rien », il veut dire « aucune restriction ». C'est le cas
-- le plus fréquent au démarrage — une seule imprimante pour tout le
-- restaurant — et l'oublier ferait sortir des tickets vides.
--
-- IDEMPOTENT : relançable sans risque.
-- ============================================================

create table if not exists stations (
  id            uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references restaurants(id) on delete cascade,
  name          text not null,

  -- 'printer' = ticket papier (App Windows) · 'display' = écran (App Cuisine)
  kind          text not null default 'printer' check (kind in ('printer', 'display')),

  -- Catégories couvertes. VIDE = tout le menu (cf. ci-dessus).
  category_ids  uuid[] not null default '{}',

  -- Nom de l'imprimante TEL QUE WINDOWS LA VOIT (« EPSON TM-T20III Receipt »).
  -- Indicatif seulement : l'association réelle vit sur le POSTE, dans les
  -- réglages de la caisse — c'est le PC qui connaît ses imprimantes, et deux
  -- caisses du même restaurant peuvent être branchées différemment.
  printer_name  text,

  -- Code d'APPAIRAGE d'un écran de poste. C'est le seul identifiant de l'App
  -- Cuisine : elle n'a pas de compte, exactement comme le QR d'une table n'en
  -- a pas. Court, lisible, saisi une fois à l'installation du téléphone.
  pairing_code  text unique,

  is_active     boolean not null default true,
  sort_order    int not null default 0,
  created_at    timestamptz not null default now()
);

create index if not exists stations_restaurant_idx on stations(restaurant_id);
create index if not exists stations_pairing_idx    on stations(pairing_code);

comment on table stations is
  'Postes de production : un ensemble de catégories + une sortie (imprimante ou écran).';
comment on column stations.category_ids is
  'Catégories couvertes. TABLEAU VIDE = tout le menu (même convention que assigned_tables).';
comment on column stations.pairing_code is
  'Code d''appairage d''un écran — seul identifiant de l''App Cuisine, comme le qr_token d''une table.';

-- ---------------------------------------------------------------------------
-- Ce qu'un poste a déjà préparé
-- ---------------------------------------------------------------------------
-- « Fait » retire la commande de CET écran, et de lui seul. Si le bar a la
-- même commande, elle reste chez lui tant qu'il n'a pas servi ses boissons —
-- c'est tout l'intérêt du découpage. Un statut global sur `orders` ne saurait
-- pas exprimer cela.
-- ⚠️ LE MARQUAGE PORTE SUR L'ARTICLE, PAS SUR LA COMMANDE.
--
-- Une commande de six plats ne se termine pas d'un coup : le cuisinier sort
-- l'entrée, puis le plat, puis le dessert. Un bouton unique par commande
-- l'obligerait à attendre d'avoir TOUT fini pour la faire disparaître — donc à
-- garder à l'écran des lignes déjà servies, ce qui est exactement ce qu'un
-- ticket papier ne fait pas : on le raye ligne par ligne.
--
-- Deux lignes du MÊME plat restent distinctes : ce sont deux `order_items`
-- séparés dès que la note diffère (« sans oignons » d'un côté, rien de
-- l'autre), et les confondre ferait rayer la mauvaise.
create table if not exists station_articles_faits (
  station_id uuid     not null references stations(id)     on delete cascade,
  item_id    uuid     not null references order_items(id)  on delete cascade,
  unite      smallint not null default 1,
  done_at    timestamptz not null default now(),
  primary key (station_id, item_id, unite)
);

comment on column station_articles_faits.unite is
  'Rang de l''assiette dans sa ligne (1..qty). Une ligne « 3 × Margherita » en produit trois.';

create index if not exists station_articles_faits_date_idx
  on station_articles_faits(station_id, done_at desc);

comment on table station_articles_faits is
  'Marquage « fait » par POSTE et par ASSIETTE : on raye plat par plat, comme sur un ticket.';

-- L'ancienne table, au grain de la commande, n'a plus d'emploi. Elle est
-- retirée plutôt que laissée en place : un schéma qui garde des tables mortes
-- finit par voir quelqu'un écrire dedans.
drop table if exists station_done cascade;

-- ---------------------------------------------------------------------------
-- Génération d'un code d'appairage lisible
-- ---------------------------------------------------------------------------
-- Six caractères, sans les ambigus (0/O, 1/I/L) : ce code est LU sur un écran
-- de bureau et RETAPÉ sur un téléphone, au passe, souvent mal éclairé. Un
-- « 0 » pris pour un « O » coûte un appel au support.
create or replace function generate_pairing_code()
returns text
language plpgsql
as $$
declare
  v_alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  v_code text;
  v_essais int := 0;
begin
  loop
    v_code := '';
    for i in 1..6 loop
      v_code := v_code || substr(v_alphabet, 1 + floor(random() * length(v_alphabet))::int, 1);
    end loop;
    exit when not exists (select 1 from stations where pairing_code = v_code);
    v_essais := v_essais + 1;
    -- 31^6 ≈ 887 millions de combinaisons : dix collisions d'affilée
    -- signaleraient un problème, pas de la malchance.
    if v_essais > 10 then
      raise exception 'Impossible de générer un code d''appairage unique.';
    end if;
  end loop;
  return v_code;
end $$;

-- Un écran reçoit son code à la création ; une imprimante n'en a pas besoin,
-- elle est pilotée par la caisse, déjà authentifiée.
create or replace function stations_set_pairing_code()
returns trigger
language plpgsql
as $$
begin
  if new.kind = 'display' and (new.pairing_code is null or new.pairing_code = '') then
    new.pairing_code := generate_pairing_code();
  end if;
  return new;
end $$;

drop trigger if exists trg_stations_pairing on stations;
create trigger trg_stations_pairing
  before insert or update on stations
  for each row execute function stations_set_pairing_code();

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
alter table stations enable row level security;
alter table station_articles_faits enable row level security;

drop policy if exists "stations : owner gere" on stations;
create policy "stations : owner gere" on stations
  for all using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id));

-- Le serveur en salle les lit (savoir où part chaque plat), sans y toucher.
drop policy if exists "stations : serveur lit" on stations;
create policy "stations : serveur lit" on stations
  for select using (is_active_server_of(restaurant_id));

drop policy if exists "stations : admin" on stations;
create policy "stations : admin" on stations
  for all using (is_admin()) with check (is_admin());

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
-- Ce qu'un ÉCRAN DE POSTE a le droit de voir
-- ---------------------------------------------------------------------------
-- L'App Cuisine n'a pas de compte : elle ne présente qu'un code d'appairage.
-- On ne peut donc pas s'en remettre à la RLS — d'où cette fonction
-- `security definer`, seul chemin d'accès, qui ne renvoie QUE :
--   · les commandes du restaurant de CETTE station,
--   · confirmées ou en préparation (ni les paniers, ni les payées),
--   · limitées aux catégories de la station,
--   · pas encore marquées « faites » par ce poste.
--
-- Aucune donnée personnelle du convive n'en sort : le nom vient de
-- `order_participants`, déjà l'instantané prévu pour le personnel.
-- ⚠️ SIGNATURE CHANGÉE (ajout de `p_inclure_faites`). On DROP d'abord : avec
-- un paramètre par défaut, garder l'ancienne version à un argument rendrait
-- tout appel `station_orders('CODE')` ambigu, et PostgreSQL le refuserait.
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
-- Le bouton « Fait » de l'App Cuisine
-- ---------------------------------------------------------------------------
-- Même logique que la lecture : le code d'appairage fait foi, et l'écriture
-- est bornée à ce que ce poste peut marquer. Idempotent — un double appui ne
-- doit pas produire d'erreur au passe.
-- Le marquage porte désormais sur l'ARTICLE : l'ancienne fonction, au grain de
-- la commande, disparaît avec la table qu'elle utilisait.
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


-- ============================================================
-- Vérification
-- ============================================================
--   -- 1. Tables et trigger en place ?
--   select column_name, data_type from information_schema.columns
--    where table_name = 'stations' order by ordinal_position;
--
--   -- 2. Créer une station de test (remplacez le slug) :
--   --   insert into stations (restaurant_id, name, kind)
--   --   select id, 'Cuisine', 'display' from restaurants where slug = '...'
--   --   returning name, pairing_code;
--
--   -- 3. Le code est-il généré, et sans caractères ambigus ?
--   select name, kind, pairing_code, cardinality(category_ids) as nb_categories
--     from stations order by created_at desc limit 10;
--
--   -- 4. Ce que verrait l'écran de poste :
--   select * from station_orders('ABC234');            -- a preparer
--   select * from station_orders('ABC234', true);      -- terminees aujourd'hui
--
--   -- 5. « Fait » : l'ARTICLE disparaît de CE poste seulement.
--   select station_article_fait('ABC234', '<uuid-article>');
--   select count(*) from station_orders('ABC234');  -- une commande de moins
--
--   -- 6. Un code inconnu ne renvoie RIEN (0 ligne, pas d'erreur) :
--   select count(*) from station_orders('ZZZZZZ');
-- ============================================================
