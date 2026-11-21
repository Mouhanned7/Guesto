-- ===========================================================================
-- DÉPLOIEMENT COMPLET — caisse, stations, paiements, mode hors ligne
-- ===========================================================================
-- Fichier GÉNÉRÉ : la concaténation, dans l'ordre exact, des 20 patchs de la
-- branche caisse-hors-ligne. Ne le modifiez pas ici : corrigez le patch
-- d'origine et régénérez-le.
--
-- Prérequis : schema.sql, prod-fixes.sql, backoffice.sql déjà joués.
-- Chaque patch est idempotent : le fichier entier est relançable sans risque.
--
-- À FAIRE AVANT, EN PRODUCTION : decisions-tunisie.sql (dernier bloc)
-- redéfinit six fonctions existantes. Sauvegardez leur version actuelle :
--   select pg_get_functiondef(p.oid) from pg_proc p
--   where proname in ('order_tva', 'note_repartition',
--     'distribute_loyalty_points', 'annuler_encaissement',
--     'caisse_changer_quantite', 'remise_happy_hour');
--
-- Comment le jouer : SQL Editor de Supabase → coller tout → Run.
-- Si une erreur s'affiche, notez le bloc concerné (« PATCH n/20 ») et
-- envoyez-la. Les patchs étant idempotents, on corrige puis on relance tout.
--
-- APRÈS, une seule ligne à adapter (connecté en propriétaire) :
--   select definir_pin_proprietaire('<uuid du restaurant>', '1234');
-- ===========================================================================



-- ###########################################################################
-- PATCH 1/20 : ajouts-a-valider.sql
-- ###########################################################################

-- ============================================================
-- Guesto — Les ajouts du CLIENT à une commande DÉJÀ CONFIRMÉE
-- passent par une VALIDATION du serveur.
-- ------------------------------------------------------------
-- Jusqu'ici (client-adds-to-open-order.sql), un produit ajouté par le client
-- après la confirmation rejoignait la commande directement — la cuisine
-- pouvait recevoir un article que personne n'avait validé en salle.
--
-- Désormais :
--   1. L'ajout du client sur une commande confirmée/en cuisine/servie est
--      marqué `pending` (à valider) — le serveur reçoit une notification.
--   2. Le serveur ACCEPTE → l'article rejoint la commande, MÊME état, même
--      addition ; le client est prévenu.
--   3. Le serveur REFUSE (avec motif) → l'article est marqué `rejected`,
--      sort du total, et le client reçoit une notification AVEC LA CAUSE.
--
-- Les ajouts faits PAR LE SERVEUR en salle restent immédiats (acceptés).
-- Le cycle des 6 statuts de commande n'est pas modifié.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- 1. État de l'article ------------------------------------------------------
alter table order_items
  add column if not exists item_status text not null default 'accepted'
    check (item_status in ('accepted', 'pending', 'rejected'));
alter table order_items
  add column if not exists reject_reason text;

-- 2. Total : les articles refusés n'entrent pas dans l'addition -------------
create or replace function refresh_order_total()
returns trigger language plpgsql security definer set search_path = public as $$
declare oid uuid := coalesce(new.order_id, old.order_id);
begin
  update orders set total_amount = coalesce(
    (select sum(unit_price * qty) from order_items
      where order_id = oid and item_status <> 'rejected'), 0)
  where id = oid;
  return null;
end $$;

-- 3. Ajout d'un CLIENT sur une commande déjà partie en salle → `pending` ----
--    (l'ajout du serveur actif du restaurant reste accepté d'office)
create or replace function flag_late_client_addition()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_status text; v_rid uuid;
begin
  select status, restaurant_id into v_status, v_rid
    from orders where id = new.order_id;
  if v_status in ('confirmed', 'preparing', 'served')
     and not is_active_server_of(v_rid) then
    new.item_status := 'pending';
  end if;
  return new;
end $$;

drop trigger if exists order_items_flag_late_addition on order_items;
create trigger order_items_flag_late_addition
  before insert on order_items
  for each row execute function flag_late_client_addition();

-- 4. Notification au SERVEUR : un ajout attend sa validation ----------------
create or replace function notify_pending_addition()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_server uuid; v_rid uuid; v_num int; v_table text; v_body text;
begin
  if new.item_status <> 'pending' then return null; end if;

  select o.server_id, o.restaurant_id, o.order_number, t.label
    into v_server, v_rid, v_num, v_table
    from orders o left join tables t on t.id = o.table_id
   where o.id = new.order_id;

  v_body := new.qty || '× ' || new.product_name ||
            ' — Table ' || coalesce(replace(v_table, 'T', ''), '?') ||
            coalesce(' · #' || v_num, '') ||
            '. Acceptez ou refusez depuis la commande.';

  if v_server is not null then
    insert into notifications (profile_id, kind, title, body, meta)
    values (v_server, 'order', 'Ajout à valider 🛎', v_body,
            jsonb_build_object('order_id', new.order_id::text));
  else
    -- Commande sans serveur assigné : tous les serveurs actifs du restaurant.
    insert into notifications (profile_id, kind, title, body, meta)
    select l.server_id, 'order', 'Ajout à valider 🛎', v_body,
           jsonb_build_object('order_id', new.order_id::text)
      from server_restaurant_links l
     where l.restaurant_id = v_rid and l.status = 'active';
  end if;
  return null;
end $$;

drop trigger if exists order_items_notify_pending on order_items;
create trigger order_items_notify_pending
  after insert on order_items
  for each row execute function notify_pending_addition();

-- 5. Notification au CLIENT : décision du serveur (avec la cause si refus) --
create or replace function notify_addition_decision()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_client uuid;
begin
  if old.item_status <> 'pending' or new.item_status = 'pending' then
    return null;
  end if;

  -- Le convive qui a demandé l'article, sinon le créateur de la commande.
  select coalesce(
    (select client_id from order_participants where id = new.participant_id),
    (select created_by from orders where id = new.order_id)
  ) into v_client;
  if v_client is null then return null; end if;

  if new.item_status = 'accepted' then
    insert into notifications (profile_id, kind, title, body, meta)
    values (v_client, 'order', 'Ajout validé ✔',
            new.qty || '× ' || new.product_name || ' a rejoint votre commande.',
            jsonb_build_object('order_id', new.order_id::text));
  else
    insert into notifications (profile_id, kind, title, body, meta)
    values (v_client, 'order', 'Ajout refusé',
            new.qty || '× ' || new.product_name || ' n''a pas pu être ajouté' ||
            coalesce(' : ' || nullif(trim(new.reject_reason), ''), '') || '.',
            jsonb_build_object('order_id', new.order_id::text));
  end if;
  return null;
end $$;

drop trigger if exists order_items_notify_decision on order_items;
create trigger order_items_notify_decision
  after update of item_status on order_items
  for each row execute function notify_addition_decision();

-- 6. RLS : le serveur actif du restaurant décide (accepter / refuser) -------
drop policy if exists "items : serveur décide des ajouts" on order_items;
create policy "items : serveur décide des ajouts"
  on order_items for update
  using (
    exists (select 1 from orders o
             where o.id = order_id and is_active_server_of(o.restaurant_id))
  )
  with check (
    exists (select 1 from orders o
             where o.id = order_id and is_active_server_of(o.restaurant_id))
  );

-- Vérification :
--   select column_name from information_schema.columns
--    where table_name = 'order_items' and column_name in ('item_status','reject_reason');



-- ###########################################################################
-- PATCH 2/20 : caisse-sessions.sql
-- ###########################################################################

-- ============================================================
-- Guesto — FOND DE CAISSE, RAPPORTS X ET Z
-- ------------------------------------------------------------
-- C'est le cœur d'une caisse, et il manquait entièrement. Aujourd'hui, un
-- restaurateur ne peut pas répondre à la seule question qui compte en fin de
-- service : « est-ce que l'argent dans le tiroir correspond aux ventes ? »
--
--   OUVERTURE  → on déclare le FOND DE CAISSE (la monnaie de départ)
--   RAPPORT X  → photographie en cours de service, SANS clôturer. Rejouable
--                autant de fois qu'on veut.
--   RAPPORT Z  → clôture. Numéroté, horodaté, NON REJOUABLE. C'est lui qui
--                fait foi.
--
-- ── POURQUOI LE Z EST FIGÉ, ET PAS RECALCULÉ ───────────────────────────────
-- Les totaux sont ÉCRITS dans la session à la clôture, pas recalculés à
-- l'affichage. Un Z qui se recalculerait changerait de valeur si une commande
-- était modifiée après coup — et un rapport de caisse qui bouge n'est pas un
-- rapport de caisse. Même raisonnement que `order_items.unit_price` : on fige
-- ce qui fait foi.
--
-- ── LES MOUVEMENTS D'ESPÈCES HORS VENTE ────────────────────────────────────
-- Achat de pain, pourboire retiré, appoint de monnaie : sans eux, l'écart
-- constaté au comptage est incompréhensible et on finit par ne plus le
-- regarder.
--
-- IDEMPOTENT : relançable sans risque.
-- ============================================================

create table if not exists caisse_sessions (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references restaurants(id) on delete cascade,

  -- Numéro de Z, séquentiel PAR RESTAURANT. Attribué à la clôture seulement :
  -- une session ouverte n'a pas encore de numéro.
  numero_z       integer,

  ouverte_le     timestamptz not null default now(),
  ouverte_par    uuid references profiles(id),
  fond_initial   numeric(10,3) not null default 0 check (fond_initial >= 0),

  fermee_le      timestamptz,
  fermee_par     uuid references profiles(id),

  -- Ce que le caissier a COMPTÉ dans le tiroir à la clôture.
  especes_comptees numeric(10,3),

  -- ---- Totaux FIGÉS à la clôture (voir en-tête) ----
  total_ventes     numeric(12,3),
  total_especes    numeric(12,3),
  total_autres     numeric(12,3),
  nb_commandes     integer,
  -- Ventilation TVA du service, une entrée par taux : [{taux, base_ht, tva, ttc}]
  ventilation_tva  jsonb,

  note           text,
  created_at     timestamptz not null default now()
);

create index if not exists caisse_sessions_resto_idx on caisse_sessions(restaurant_id, ouverte_le desc);

-- UNE SEULE session ouverte à la fois par restaurant.
--
-- Deux sessions ouvertes en parallèle, ce sont deux Z qui se disputent les
-- mêmes commandes — et un écart de caisse que personne ne saura expliquer.
create unique index if not exists caisse_sessions_une_seule_ouverte
  on caisse_sessions(restaurant_id)
  where fermee_le is null;

comment on table caisse_sessions is
  'Service de caisse : fond initial, clôture Z numérotée, totaux figés au moment de la clôture.';

-- ---------------------------------------------------------------------------
-- Mouvements d'espèces hors ventes
-- ---------------------------------------------------------------------------
create table if not exists caisse_mouvements (
  id           uuid primary key default gen_random_uuid(),
  session_id   uuid not null references caisse_sessions(id) on delete cascade,
  -- 'entree' = on met de l'argent dans le tiroir · 'sortie' = on en retire
  sens         text not null check (sens in ('entree', 'sortie')),
  montant      numeric(10,3) not null check (montant > 0),
  motif        text not null,
  cree_par     uuid references profiles(id),
  created_at   timestamptz not null default now()
);

create index if not exists caisse_mouvements_session_idx on caisse_mouvements(session_id);

comment on table caisse_mouvements is
  'Entrées/sorties d''espèces hors ventes (achat de pain, retrait de pourboire, appoint).';

-- ---------------------------------------------------------------------------
-- RLS — l'owner et l'équipe Guesto, personne d'autre
-- ---------------------------------------------------------------------------
alter table caisse_sessions enable row level security;
alter table caisse_mouvements enable row level security;

drop policy if exists "caisse : owner" on caisse_sessions;
create policy "caisse : owner" on caisse_sessions
  for all using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id));

drop policy if exists "caisse : admin" on caisse_sessions;
create policy "caisse : admin" on caisse_sessions
  for all using (is_admin()) with check (is_admin());

drop policy if exists "mouvements : owner" on caisse_mouvements;
create policy "mouvements : owner" on caisse_mouvements
  for all
  using (exists (select 1 from caisse_sessions s
                  where s.id = caisse_mouvements.session_id
                    and (is_owner_of(s.restaurant_id) or is_admin())))
  with check (exists (select 1 from caisse_sessions s
                       where s.id = caisse_mouvements.session_id
                         and (is_owner_of(s.restaurant_id) or is_admin())));

-- ---------------------------------------------------------------------------
-- Le rapport : X (en cours) comme Z (clôture)
-- ---------------------------------------------------------------------------
-- La MÊME fonction sert aux deux : un X est un Z qu'on ne fige pas. Deux
-- calculs distincts finiraient par diverger, et le X cesserait d'annoncer ce
-- que le Z va constater — c'est précisément ce qu'on lui demande.
--
-- Ne comptent que les commandes PAYÉES pendant la session. Une commande en
-- cours n'est pas une vente.
create or replace function caisse_rapport(p_session uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_s          caisse_sessions%rowtype;
  v_fin        timestamptz;
  v_ventes     numeric(12,3) := 0;
  v_especes    numeric(12,3) := 0;
  v_autres     numeric(12,3) := 0;
  v_nb         integer := 0;
  v_entrees    numeric(12,3) := 0;
  v_sorties    numeric(12,3) := 0;
  v_tva        jsonb := '[]'::jsonb;
begin
  select * into v_s from caisse_sessions where id = p_session;
  if not found then
    return null;
  end if;
  if not (is_owner_of(v_s.restaurant_id) or is_admin()) then
    return null;
  end if;

  -- Session ouverte : on arrête le décompte à MAINTENANT (rapport X).
  v_fin := coalesce(v_s.fermee_le, now());

  select coalesce(sum(o.total_amount), 0), count(*)
    into v_ventes, v_nb
    from orders o
   where o.restaurant_id = v_s.restaurant_id
     and o.status = 'paid'
     and o.paid_at >= v_s.ouverte_le
     and o.paid_at <= v_fin;

  -- Par moyen de paiement : c'est la ligne « espèces » qu'on comparera au
  -- comptage du tiroir. Le reste (carte…) ne s'y trouve pas.
  select
    coalesce(sum(p.amount) filter (where p.provider = 'cash'), 0),
    coalesce(sum(p.amount) filter (where p.provider <> 'cash'), 0)
    into v_especes, v_autres
    from payments p
    join orders o on o.id = p.order_id
   where o.restaurant_id = v_s.restaurant_id
     and p.state = 'succeeded'
     and p.created_at >= v_s.ouverte_le
     and p.created_at <= v_fin;

  select
    coalesce(sum(m.montant) filter (where m.sens = 'entree'), 0),
    coalesce(sum(m.montant) filter (where m.sens = 'sortie'), 0)
    into v_entrees, v_sorties
    from caisse_mouvements m
   where m.session_id = p_session;

  -- Ventilation TVA du service. `order_tva` (supabase/tva.sql) peut ne pas
  -- exister : le rapport sort quand même, sans son pied fiscal.
  begin
    select coalesce(jsonb_agg(t order by t->>'taux'), '[]'::jsonb)
      into v_tva
      from (
        select jsonb_build_object(
                 'taux', taux,
                 'base_ht', sum(base_ht),
                 'tva', sum(montant_tva),
                 'ttc', sum(total_ttc)
               ) as t
          from orders o
          cross join lateral order_tva(o.id)
         where o.restaurant_id = v_s.restaurant_id
           and o.status = 'paid'
           and o.paid_at >= v_s.ouverte_le
           and o.paid_at <= v_fin
         group by taux
      ) x;
  exception when others then
    v_tva := '[]'::jsonb;
  end;

  return jsonb_build_object(
    'session_id',      v_s.id,
    'numero_z',        v_s.numero_z,
    'ouverte_le',      v_s.ouverte_le,
    'fermee_le',       v_s.fermee_le,
    'cloturee',        v_s.fermee_le is not null,
    'fond_initial',    v_s.fond_initial,
    'total_ventes',    v_ventes,
    'total_especes',   v_especes,
    'total_autres',    v_autres,
    'nb_commandes',    v_nb,
    'entrees',         v_entrees,
    'sorties',         v_sorties,
    -- CE QUI DEVRAIT ÊTRE DANS LE TIROIR. C'est le seul chiffre que le
    -- caissier compare à ce qu'il compte.
    'especes_attendues', v_s.fond_initial + v_especes + v_entrees - v_sorties,
    'especes_comptees',  v_s.especes_comptees,
    'ecart',
      case when v_s.especes_comptees is null then null
           else v_s.especes_comptees - (v_s.fond_initial + v_especes + v_entrees - v_sorties)
      end,
    'ventilation_tva', v_tva
  );
end $$;

revoke all on function caisse_rapport(uuid) from public;
grant execute on function caisse_rapport(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- La clôture
-- ---------------------------------------------------------------------------
-- Le numéro de Z et les totaux sont posés ICI, en une transaction. Un Z ne se
-- rejoue pas : une session déjà fermée est refusée.
create or replace function caisse_cloturer(p_session uuid, p_comptees numeric, p_note text default null)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_s       caisse_sessions%rowtype;
  v_rapport jsonb;
  v_numero  integer;
begin
  select * into v_s from caisse_sessions where id = p_session for update;
  if not found then
    raise exception 'Session de caisse introuvable.';
  end if;
  if not is_owner_of(v_s.restaurant_id) then
    raise exception 'Clôture réservée au responsable du restaurant.';
  end if;
  if v_s.fermee_le is not null then
    raise exception 'Cette session est déjà clôturée (Z n°%).', v_s.numero_z;
  end if;

  -- Numéro séquentiel par restaurant. `for update` plus haut sérialise deux
  -- clôtures simultanées, qui prendraient sinon le même numéro.
  select coalesce(max(numero_z), 0) + 1 into v_numero
    from caisse_sessions where restaurant_id = v_s.restaurant_id;

  -- On calcule AVANT de fermer : `caisse_rapport` borne à `fermee_le` quand
  -- elle existe, et on veut le décompte jusqu'à maintenant.
  update caisse_sessions
     set fermee_le = now(),
         fermee_par = auth.uid(),
         especes_comptees = p_comptees,
         note = p_note,
         numero_z = v_numero
   where id = p_session;

  v_rapport := caisse_rapport(p_session);

  -- Les totaux sont FIGÉS : le Z ne doit pas changer si une commande est
  -- modifiée demain.
  update caisse_sessions
     set total_ventes    = (v_rapport->>'total_ventes')::numeric,
         total_especes   = (v_rapport->>'total_especes')::numeric,
         total_autres    = (v_rapport->>'total_autres')::numeric,
         nb_commandes    = (v_rapport->>'nb_commandes')::integer,
         ventilation_tva = v_rapport->'ventilation_tva'
   where id = p_session;

  return v_rapport;
end $$;

revoke all on function caisse_cloturer(uuid, numeric, text) from public;
grant execute on function caisse_cloturer(uuid, numeric, text) to authenticated;

-- ============================================================
-- Vérification
-- ============================================================
--   -- 1. Ouvrir un service (remplacez le slug) :
--   --   insert into caisse_sessions (restaurant_id, ouverte_par, fond_initial)
--   --   select id, auth.uid(), 100 from restaurants where slug = '...'
--   --   returning id, ouverte_le;
--
--   -- 2. Rapport X — rejouable autant qu'on veut, ne clôture rien :
--   select jsonb_pretty(caisse_rapport('<uuid-session>'));
--
--   -- 3. UNE SEULE session ouverte : ce second insert DOIT échouer.
--   --   insert into caisse_sessions (restaurant_id, fond_initial)
--   --   select id, 50 from restaurants where slug = '...';
--   --   → duplicate key value violates unique constraint
--
--   -- 4. Clôture (Z) :
--   select jsonb_pretty(caisse_cloturer('<uuid-session>', 342.500, 'RAS'));
--
--   -- 5. LE CONTRÔLE QUI COMPTE : l'écart.
--   --    especes_attendues = fond + encaissements espèces + entrées − sorties
--   --    ecart = comptées − attendues.  0 = la caisse tombe juste.
--
--   -- 6. Un Z ne se rejoue pas : ceci DOIT lever une exception.
--   --   select caisse_cloturer('<uuid-session>', 342.500);
--
--   -- 7. Les Z d'un restaurant, dans l'ordre :
--   select numero_z, fermee_le, total_ventes, total_especes, especes_comptees,
--          especes_comptees - (fond_initial + total_especes) as ecart_brut
--     from caisse_sessions
--    where fermee_le is not null
--    order by numero_z desc limit 20;
-- ============================================================



-- ###########################################################################
-- PATCH 3/20 : caisse-pin.sql
-- ###########################################################################

-- ============================================================
-- Guesto — CODE PIN DU PERSONNEL ET JOURNAL DES ACTES SENSIBLES
-- ------------------------------------------------------------
-- Aujourd'hui la caisse est connectée avec LE COMPTE DU PROPRIÉTAIRE : toutes
-- les actions lui sont attribuées. Un serveur qui annule une ligne à 22 h,
-- c'est le patron dans le journal. Tant que c'est le cas, le rapport Z et les
-- remises ne valent rien — on ne peut rien reprocher, ni rien vérifier.
--
-- ── UN PIN, PAS UN MOT DE PASSE ────────────────────────────────────────────
-- Quatre chiffres, tapés en deux secondes devant le tiroir. Un mot de passe
-- serait noté sur un post-it collé à l'écran — ce qui est pire que rien.
--
-- Le PIN n'ouvre AUCUN accès : la session Supabase reste celle de l'owner, et
-- c'est toujours la RLS qui autorise. Le PIN ne fait qu'une chose, mais elle
-- est décisive : il ATTRIBUE l'acte à une personne.
--
-- ── LE PIN EST HACHÉ ───────────────────────────────────────────────────────
-- Comme `servers.id_number_hash`, qui existe déjà. Un PIN en clair dans une
-- table lisible par le personnel, c'est un serveur qui signe à la place d'un
-- autre.
--
-- IDEMPOTENT : relançable sans risque.
-- ============================================================

create extension if not exists pgcrypto;

alter table servers
  add column if not exists pin_hash text;

comment on column servers.pin_hash is
  'PIN à 4 chiffres, haché (bcrypt). Sert à ATTRIBUER un acte, jamais à autoriser un accès.';

-- ---------------------------------------------------------------------------
-- Poser ou changer son PIN
-- ---------------------------------------------------------------------------
-- Réservé à l'owner du restaurant : c'est lui qui distribue les codes, et un
-- serveur ne doit pas pouvoir changer celui d'un autre.
create or replace function definir_pin_serveur(p_server uuid, p_pin text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto uuid;
begin
  if p_pin !~ '^[0-9]{4}$' then
    raise exception 'Le code doit contenir exactement quatre chiffres.';
  end if;

  select l.restaurant_id into v_resto
    from server_restaurant_links l
   where l.server_id = p_server
     and l.status = 'active'
   limit 1;

  if v_resto is null or not is_owner_of(v_resto) then
    raise exception 'Serveur introuvable dans votre établissement.';
  end if;

  -- DEUX PERSONNES NE PEUVENT PAS AVOIR LE MÊME CODE.
  --
  -- Sans ce contrôle, `identifier_par_pin` ferait un `limit 1` arbitraire
  -- entre deux serveurs, et les actes seraient attribués à la mauvaise
  -- personne — exactement ce que le PIN est censé empêcher. Un journal qui
  -- désigne le mauvais coupable est pire que pas de journal du tout.
  if exists (
    select 1
      from servers s2
      join server_restaurant_links l2
        on l2.server_id = s2.id and l2.status = 'active'
     where l2.restaurant_id = v_resto
       and s2.id <> p_server
       and s2.pin_hash is not null
       and s2.pin_hash = crypt(p_pin, s2.pin_hash)
  ) then
    raise exception 'Ce code est déjà utilisé par un autre membre de l''équipe.';
  end if;

  update servers set pin_hash = crypt(p_pin, gen_salt('bf')) where id = p_server;
  return true;
end $$;

revoke all on function definir_pin_serveur(uuid, text) from public;
grant execute on function definir_pin_serveur(uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- « Qui êtes-vous ? »
-- ---------------------------------------------------------------------------
-- Renvoie le serveur correspondant au PIN, ou NULL. Ne dit JAMAIS si le code
-- était proche : un message « ce code existe mais pas ici » transformerait
-- 10 000 combinaisons en jeu de devinettes.
create or replace function identifier_par_pin(p_restaurant uuid, p_pin text)
returns table (server_id uuid, nom text)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not (is_owner_of(p_restaurant) or is_admin()) then
    return;
  end if;
  if p_pin !~ '^[0-9]{4}$' then
    return;
  end if;

  return query
  select s.id, coalesce(p.full_name, 'Serveur')
    from servers s
    join server_restaurant_links l on l.server_id = s.id and l.status = 'active'
    -- `servers.id` EST l'identifiant de profil : la table est definie
    -- `id uuid primary key references profiles(id)`. Il n'y a pas de colonne
    -- `profile_id` — la supposer donnait "column s.profile_id does not exist".
    left join profiles p on p.id = s.id
   where l.restaurant_id = p_restaurant
     and s.pin_hash is not null
     and s.pin_hash = crypt(p_pin, s.pin_hash)
   limit 1;
end $$;

revoke all on function identifier_par_pin(uuid, text) from public;
grant execute on function identifier_par_pin(uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Journal des actes sensibles
-- ---------------------------------------------------------------------------
-- Ouverture du tiroir, annulation d'une commande partie en cuisine, remise,
-- clôture Z. Ce sont les quatre gestes par lesquels de l'argent peut
-- disparaître d'une caisse.
--
-- Sans trace nominative, ces fonctionnalités sont un risque pour le
-- restaurateur. Avec elle, ce sont des outils — et un argument de vente : il
-- sait qui a ouvert son tiroir, et à quelle heure.
create table if not exists caisse_operations (
  id            uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references restaurants(id) on delete cascade,
  session_id    uuid references caisse_sessions(id) on delete set null,

  -- 'tiroir' · 'annulation' · 'remise' · 'cloture' · 'reimpression'
  type          text not null,

  -- QUI. `server_id` quand la personne s'est identifiée au PIN ; `profile_id`
  -- est le compte réellement connecté (l'owner, en pratique). Les deux, parce
  -- que l'un dit qui a fait le geste et l'autre depuis quel poste.
  server_id     uuid references servers(id) on delete set null,
  profile_id    uuid references profiles(id) on delete set null,
  nom_affiche   text,

  order_id      uuid references orders(id) on delete set null,
  montant       numeric(10,3),
  motif         text,
  created_at    timestamptz not null default now()
);

create index if not exists caisse_operations_resto_idx
  on caisse_operations(restaurant_id, created_at desc);

comment on table caisse_operations is
  'Journal nominatif des actes sensibles : tiroir, annulation, remise, clôture.';

alter table caisse_operations enable row level security;

drop policy if exists "operations : owner" on caisse_operations;
create policy "operations : owner" on caisse_operations
  for all using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id));

drop policy if exists "operations : admin" on caisse_operations;
create policy "operations : admin" on caisse_operations
  for all using (is_admin()) with check (is_admin());

-- ============================================================
-- Vérification
-- ============================================================
--   -- 1. Poser un PIN (remplacez l'uuid du serveur) :
--   select definir_pin_serveur('<uuid-serveur>', '1234');
--
--   -- 2. Le PIN est-il bien HACHÉ ? (doit commencer par $2a$ ou $2b$)
--   select id, left(pin_hash, 7) as debut from servers where pin_hash is not null;
--
--   -- 3. Identification (remplacez l'uuid du restaurant) :
--   select * from identifier_par_pin('<uuid-restaurant>', '1234');  -- 1 ligne
--   select * from identifier_par_pin('<uuid-restaurant>', '9999');  -- 0 ligne
--
--   -- 4. Un code mal formé ne renvoie rien, sans erreur :
--   select count(*) from identifier_par_pin('<uuid-restaurant>', 'abcd');  -- 0
--
--   -- 5. Le journal, du plus récent au plus ancien :
--   select created_at, type, nom_affiche, montant, motif
--     from caisse_operations
--    where restaurant_id = '<uuid-restaurant>'
--    order by created_at desc limit 30;
-- ============================================================



-- ###########################################################################
-- PATCH 4/20 : tva.sql
-- ###########################################################################

-- ============================================================
-- Guesto — TVA ET MENTIONS FISCALES
-- ------------------------------------------------------------
-- Sans ventilation HT / TVA / TTC ni matricule fiscal, un ticket Guesto n'est
-- pas un justificatif valable : le restaurant doit tenir sa comptabilité avec
-- un autre outil à côté. C'est le seul manque qui empêche d'utiliser Guesto
-- comme caisse, quoi qu'on fasse par ailleurs.
--
-- ── LES PRIX RESTENT TTC ────────────────────────────────────────────────────
-- `products.price` est, et reste, le prix que le convive voit et paie. La TVA
-- s'en DÉDUIT, elle ne s'y ajoute pas :
--
--     HT  = TTC / (1 + taux/100)      arrondi au millime
--     TVA = TTC − HT                  ← par différence, JAMAIS recalculé
--
-- Calculer la TVA séparément puis l'additionner ferait dériver le total de
-- quelques millimes sur une note de vingt lignes — et une addition qui ne
-- tombe pas juste est un ticket qu'on ne peut pas donner au client. En
-- déduisant la TVA par différence, la somme des bases plus la somme des taxes
-- égale TOUJOURS le total, à l'unité près.
--
-- ── LE TAUX EST FIGÉ À L'AJOUT ──────────────────────────────────────────────
-- `order_items` fige déjà `product_name`, `unit_price` et `image_url` : le taux
-- suit le même idiome. Une commande de la semaine dernière garde le taux qui
-- s'appliquait ce jour-là, même si l'owner l'a changé depuis. Recalculer une
-- note passée à partir du menu actuel produirait des rapports faux.
--
-- ── LES TAUX NE SONT PAS EN DUR ─────────────────────────────────────────────
-- La Tunisie applique 7, 13 et 19 %, et le taux qui s'applique dépend du
-- classement de l'établissement. Le défaut du restaurant est donc paramétrable,
-- et chaque produit peut le surcharger (une bouteille d'eau et un plat cuisiné
-- ne relèvent pas forcément du même taux).
--
-- IDEMPOTENT : relançable sans risque.
-- ============================================================

-- ---------------------------------------------------------------------------
-- 1. Identité fiscale du restaurant
-- ---------------------------------------------------------------------------
alter table restaurants
  add column if not exists matricule_fiscal text,
  add column if not exists raison_sociale   text,
  add column if not exists adresse_fiscale  text,
  add column if not exists tva_taux_defaut  numeric(5,2) not null default 19
    check (tva_taux_defaut >= 0 and tva_taux_defaut <= 100);

comment on column restaurants.matricule_fiscal is
  'Matricule fiscal imprimé en pied de ticket. Sans lui, le ticket n''est pas un justificatif.';
comment on column restaurants.raison_sociale is
  'Dénomination légale, si elle diffère du nom commercial affiché aux convives.';
comment on column restaurants.tva_taux_defaut is
  'Taux appliqué aux produits qui n''en fixent pas (Tunisie : 7, 13 ou 19 selon le classement).';

-- ---------------------------------------------------------------------------
-- 2. Taux par produit — NULL = on prend celui du restaurant
-- ---------------------------------------------------------------------------
alter table products
  add column if not exists tva_taux numeric(5,2)
    check (tva_taux is null or (tva_taux >= 0 and tva_taux <= 100));

comment on column products.tva_taux is
  'Taux de TVA propre à ce produit. NULL = celui du restaurant (restaurants.tva_taux_defaut).';

-- ---------------------------------------------------------------------------
-- 3. Taux FIGÉ sur la ligne de commande
-- ---------------------------------------------------------------------------
alter table order_items
  add column if not exists tva_taux numeric(5,2)
    check (tva_taux is null or (tva_taux >= 0 and tva_taux <= 100));

comment on column order_items.tva_taux is
  'Taux au moment de l''ajout — instantané, comme unit_price. Ne se recalcule jamais.';

-- Le taux est posé PAR LA BASE, pas par l'application.
--
-- Trois applications écrivent dans `order_items` : l'App Client, l'App Serveur
-- et le back-office. Leur demander à toutes de renseigner le taux, c'est
-- accepter qu'une l'oublie un jour — et une ligne sans taux fausse
-- silencieusement un rapport Z. Le trigger le garantit pour tout le monde.
create or replace function set_order_item_tva()
returns trigger
language plpgsql
as $$
declare
  v_taux numeric(5,2);
begin
  -- Un taux explicitement fourni est respecté (reprise de données, correction).
  if new.tva_taux is not null then
    return new;
  end if;

  select coalesce(p.tva_taux, r.tva_taux_defaut)
    into v_taux
    from orders o
    join restaurants r on r.id = o.restaurant_id
    left join products p on p.id = new.product_id
   where o.id = new.order_id;

  -- Repli à 19 % : mieux vaut un taux standard qu'une ligne sans taux, qui
  -- disparaîtrait de la ventilation sans que personne le voie.
  new.tva_taux := coalesce(v_taux, 19);
  return new;
end $$;

drop trigger if exists trg_order_item_tva on order_items;
create trigger trg_order_item_tva
  before insert on order_items
  for each row execute function set_order_item_tva();

-- Lignes déjà en base : on leur pose le taux courant. Les commandes passées
-- avant ce patch n'en avaient aucun ; sans ce rattrapage elles seraient
-- absentes de toute ventilation.
--
-- ⚠️ Le calcul passe par une SOUS-REQUÊTE, et ce n'est pas un choix de style.
-- Dans un `update ... from`, PostgreSQL REFUSE qu'une condition de jointure
-- référence la table mise à jour :
--
--     update order_items i ... from orders o
--       left join products p on p.id = i.product_id   ← 42P01
--
-- « invalid reference to FROM-clause entry for table "i" ». La table cible
-- n'est visible que dans le `set` et le `where`, jamais dans les jointures du
-- `from`. On calcule donc tout dans un sous-ensemble autonome, puis on le
-- raccroche par l'identifiant de ligne.
update order_items i
   set tva_taux = calcul.taux
  from (
    select oi.id,
           coalesce(p.tva_taux, r.tva_taux_defaut, 19) as taux
      from order_items oi
      join orders o       on o.id = oi.order_id
      join restaurants r  on r.id = o.restaurant_id
      left join products p on p.id = oi.product_id
     where oi.tva_taux is null
  ) as calcul
 where calcul.id = i.id;

-- ---------------------------------------------------------------------------
-- 4. Ventilation d'une commande
-- ---------------------------------------------------------------------------
-- Une ligne par taux présent dans la commande. C'est ce qu'imprime le pied de
-- ticket et ce qu'additionne le rapport Z.
--
-- `security definer` : lisible par le personnel via les mêmes droits que la
-- commande elle-même — la fonction ne fait que réagréger des lignes déjà
-- visibles.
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
           sum(i.unit_price * i.qty) as ttc
      from order_items i
     where i.order_id = p_order
       -- Un ajout refusé par le serveur n'est pas vendu : il ne doit apparaître
       -- ni sur la note, ni dans la TVA collectée.
       and coalesce(to_jsonb(i) ->> 'item_status', 'accepted') <> 'rejected'
     group by coalesce(i.tva_taux, 19)
  )
  select taux,
         round(ttc / (1 + taux / 100), 3)                as base_ht,
         ttc - round(ttc / (1 + taux / 100), 3)          as montant_tva,
         ttc                                             as total_ttc
    from lignes
   order by taux;
$$;

revoke all on function order_tva(uuid) from public;
grant execute on function order_tva(uuid) to anon, authenticated;

-- ============================================================
-- Vérification
-- ============================================================
--   -- 1. Les colonnes sont-elles en place ?
--   select table_name, column_name, data_type
--     from information_schema.columns
--    where (table_name = 'restaurants' and column_name like '%tva%' or column_name = 'matricule_fiscal')
--       or (table_name = 'products'    and column_name = 'tva_taux')
--       or (table_name = 'order_items' and column_name = 'tva_taux')
--    order by table_name, column_name;
--
--   -- 2. Reste-t-il des lignes SANS taux ? (doit renvoyer 0)
--   select count(*) from order_items where tva_taux is null;
--
--   -- 3. Le trigger pose-t-il le taux tout seul ?
--   --    (ajouter un article depuis l'app, puis :)
--   select id, product_name, unit_price, tva_taux
--     from order_items order by id desc limit 5;
--
--   -- 4. LA VÉRIFICATION QUI COMPTE : la ventilation tombe-t-elle juste ?
--   --    La somme des TTC par taux doit égaler EXACTEMENT le total de la
--   --    commande. Un écart, même d'un millime, invalide le ticket.
--   with v as (select * from order_tva('<uuid-commande>'))
--   select sum(base_ht)     as total_ht,
--          sum(montant_tva) as total_tva,
--          sum(total_ttc)   as total_ttc,
--          sum(base_ht) + sum(montant_tva) - sum(total_ttc) as ecart  -- doit être 0
--     from v;
--
--   -- 5. Régler l'identité fiscale d'un restaurant :
--   --   update restaurants
--   --      set matricule_fiscal = '1234567/A/M/000',
--   --          raison_sociale   = 'SARL ...',
--   --          tva_taux_defaut  = 19
--   --    where slug = '...';
-- ============================================================



-- ###########################################################################
-- PATCH 5/20 : remises-et-annulations.sql
-- ###########################################################################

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



-- ###########################################################################
-- PATCH 6/20 : paiements-multiples.sql
-- ###########################################################################

-- ===========================================================================
-- Moyens de paiement multiples et PARTAGE DE NOTE
-- ===========================================================================
-- À jouer dans le SQL Editor de Supabase. Idempotent.
--
-- ⚠️ SI LA PREMIÈRE SECTION ÉCHOUE avec « ALTER TYPE ... cannot run inside a
-- transaction block », exécutez SEULEMENT les trois `alter type` ci-dessous,
-- puis relancez le fichier entier. PostgreSQL 12+ les accepte dans une
-- transaction, mais certains clients SQL enveloppent tout le script.
--
-- ── Ce qui manquait ────────────────────────────────────────────────────────
-- `payments` portait déjà `provider`, `amount` et `state` : le modèle était à
-- moitié là. Il manquait trois choses, et ce sont elles qui font le quotidien
-- d'un service :
--   · les MOYENS réels d'un restaurant tunisien — carte au TPE, chèque
--     restaurant, virement — là où l'enum s'arrêtait aux paiements en ligne ;
--   · le RÈGLEMENT PARTIEL, donc plusieurs paiements sur une même note ;
--   · le PARTAGE : qui paie quoi, quand six personnes se répartissent l'addition.
--
-- ── L'invariant qui compte ─────────────────────────────────────────────────
-- **Le montant dû se recalcule EN BASE à chaque encaissement.** Jamais une
-- accumulation venue de l'interface : deux caissiers sur deux postes, ou le
-- même caissier qui double-clique, encaisseraient deux fois la même table. La
-- fonction `encaisser` relit le total et la somme des règlements dans la même
-- transaction, puis refuse tout dépassement.
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- 1. Les moyens de paiement réels
-- ---------------------------------------------------------------------------
-- `cash` existait déjà. On ajoute ce qu'un restaurant encaisse vraiment au
-- comptoir. Les valeurs ne sont PAS utilisées plus bas dans ce script (les
-- fonctions les reçoivent en `text` et castent à l'exécution) : c'est ce qui
-- rend l'ajout et l'usage compatibles dans un même fichier.
alter type payment_provider add value if not exists 'card';
alter type payment_provider add value if not exists 'cheque_resto';
alter type payment_provider add value if not exists 'virement';

-- ---------------------------------------------------------------------------
-- 2. Qui a payé, qui a encaissé
-- ---------------------------------------------------------------------------
alter table payments
  add column if not exists participant_id uuid references order_participants(id) on delete set null,
  add column if not exists encaisse_par   uuid references servers(id) on delete set null,
  add column if not exists nom_encaisseur text,
  add column if not exists note           text;

comment on column payments.participant_id is
  'Le CONVIVE qui règle cette part, quand la note est partagée. Null = règlement de la note entière.';
comment on column payments.encaisse_par is
  'Le membre du personnel identifié au PIN. Sans lui, tout est attribué au compte connecté — le patron.';

create index if not exists payments_order_idx on payments(order_id, state);

-- ---------------------------------------------------------------------------
-- 3. Ce qui reste dû — la seule source de vérité
-- ---------------------------------------------------------------------------
-- Seuls les règlements `succeeded` sont déduits. Un paiement en ligne
-- `pending` n'est PAS de l'argent reçu : le déduire laisserait partir un
-- client dont la transaction échoue ensuite.
create or replace function montant_restant(p_order uuid)
returns numeric
language sql
stable
security definer
set search_path = public
as $$
  select greatest(
           coalesce((select total_amount from orders where id = p_order), 0)
           - coalesce((select sum(amount) from payments
                        where order_id = p_order and state = 'succeeded'), 0),
           0);
$$;

-- ---------------------------------------------------------------------------
-- 4. La RÉPARTITION de la note, convive par convive
-- ---------------------------------------------------------------------------
-- C'est ce qui rend le partage utilisable : chacun voit SA part, calculée sur
-- SES plats. `order_participants` porte déjà le nom saisi à table — on s'en
-- sert plutôt que de demander au caissier de refaire l'addition de tête.
--
-- Les lignes sans convive (saisies par le serveur, ou commandées avant que
-- quiconque se nomme) forment un lot à part, `participant_id` à null. Les
-- ignorer ferait une somme des parts inférieure à la note, et le partage ne
-- tomberait jamais juste.
--
-- La remise de note se répartit AU PRORATA des parts : une remise de 10 DT sur
-- une note de 100 allège chaque convive de 10 % de sa part, ce qui est la seule
-- répartition que personne ne conteste à table.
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
  total as (select coalesce(sum(brut), 0) as s from lignes),
  remise as (select coalesce(remise_montant, 0) as r from orders where id = p_order),
  parts as (
    select l.participant_id,
           case when t.s > 0 then round(l.brut - rm.r * l.brut / t.s, 3) else 0 end as du
      from lignes l cross join total t cross join remise rm
  ),
  regles as (
    select p.participant_id, coalesce(sum(p.amount), 0) as regle
      from payments p
     where p.order_id = p_order and p.state = 'succeeded'
     group by p.participant_id
  )
  select parts.participant_id,
         coalesce(op.display_name, 'Sans convive') as nom,
         parts.du,
         coalesce(r.regle, 0) as regle,
         greatest(parts.du - coalesce(r.regle, 0), 0) as restant
    from parts
    left join order_participants op on op.id = parts.participant_id
    left join regles r on r.participant_id is not distinct from parts.participant_id
   order by (parts.participant_id is null), nom;
$$;

-- ---------------------------------------------------------------------------
-- 5. ENCAISSER
-- ---------------------------------------------------------------------------
-- Renvoie ce qu'il RESTE après ce règlement — la seule valeur dont l'interface
-- a besoin, et la seule qui ne puisse pas être périmée.
create or replace function encaisser(
  p_order       uuid,
  p_moyen       text,
  p_montant     numeric default null,
  p_participant uuid    default null,
  p_note        text    default null,
  p_server      uuid    default null,
  p_nom         text    default null
)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto   uuid;
  v_statut  text;
  v_restant numeric(12,3);
  v_montant numeric(12,3);
begin
  select restaurant_id, status::text into v_resto, v_statut
    from orders where id = p_order;

  if v_resto is null then
    raise exception 'Commande introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''encaisser cette note.';
  end if;
  if v_statut = 'cancelled' then
    raise exception 'Cette commande est annulée.';
  end if;

  -- RELECTURE EN BASE, dans la transaction. C'est tout l'intérêt de la
  -- fonction : le montant restant n'est jamais celui qu'affichait l'écran il y
  -- a trente secondes.
  v_restant := montant_restant(p_order);
  if v_restant <= 0 then
    raise exception 'Cette note est déjà réglée.';
  end if;

  -- Sans montant : on solde. C'est le cas courant, et le geste le plus rapide.
  v_montant := round(coalesce(p_montant, v_restant), 3);

  if v_montant <= 0 then
    raise exception 'Le montant doit être supérieur à zéro.';
  end if;
  -- On REFUSE de dépasser plutôt que d'absorber la différence : un excédent
  -- silencieux est un écart de caisse que personne ne retrouve le soir. Le
  -- pourboire, lui, n'est pas un règlement — il ne passe pas par ici.
  if v_montant > v_restant then
    raise exception 'Le montant dépasse ce qui reste dû (% DT).', v_restant;
  end if;

  insert into payments
    (order_id, restaurant_id, provider, state, amount, settled_at,
     participant_id, encaisse_par, nom_encaisseur, note)
  values
    (p_order, v_resto, p_moyen::payment_provider, 'succeeded', v_montant, now(),
     p_participant, p_server, p_nom, nullif(btrim(coalesce(p_note, '')), ''));

  v_restant := montant_restant(p_order);

  if v_restant <= 0 then
    -- SOLDÉE. Le cycle n'autorise `paid` que depuis `served` : quand la note
    -- est réglée avant d'être servie (paiement d'avance, table « en ligne »),
    -- on marque le PAIEMENT sans forcer le statut — le service continue, et la
    -- commande basculera normalement.
    if v_statut = 'served' then
      update orders set status = 'paid' where id = p_order and status::text = 'served';
    else
      update orders set payment_status = 'paid' where id = p_order;
    end if;
  else
    update orders set payment_status = 'partial' where id = p_order;
  end if;

  perform _journaliser(
    v_resto, 'encaissement', p_order, v_montant,
    format('%s%s', p_moyen, case when p_participant is null then '' else ' · part d''un convive' end),
    p_server, p_nom);

  return v_restant;
end $$;

-- ---------------------------------------------------------------------------
-- 6. ANNULER un règlement saisi par erreur
-- ---------------------------------------------------------------------------
-- Indispensable, précisément PARCE QUE `encaisser` refuse tout dépassement :
-- sans marche arrière, une erreur de saisie bloquerait la note. Le règlement
-- n'est pas supprimé — il passe en `refunded` et reste au journal. Effacer une
-- ligne de caisse, même fausse, c'est ce qu'on ne fait jamais.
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

-- ---------------------------------------------------------------------------
-- 7. Droits
-- ---------------------------------------------------------------------------
revoke all on function montant_restant(uuid) from public;
grant execute on function montant_restant(uuid) to anon, authenticated;

revoke all on function note_repartition(uuid) from public;
grant execute on function note_repartition(uuid) to anon, authenticated;

revoke all on function encaisser(uuid, text, numeric, uuid, text, uuid, text) from public;
grant execute on function encaisser(uuid, text, numeric, uuid, text, uuid, text) to authenticated;

revoke all on function annuler_encaissement(uuid, text, uuid, text) from public;
grant execute on function annuler_encaissement(uuid, text, uuid, text) to authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'payments.participant_id' as objet,
       case when exists (select 1 from information_schema.columns
                          where table_name='payments' and column_name='participant_id')
            then 'présente' else 'ABSENTE' end as etat
union all select 'montant_restant',
       case when exists (select 1 from pg_proc where proname='montant_restant')
            then 'présente' else 'ABSENTE' end
union all select 'note_repartition',
       case when exists (select 1 from pg_proc where proname='note_repartition')
            then 'présente' else 'ABSENTE' end
union all select 'encaisser',
       case when exists (select 1 from pg_proc where proname='encaisser')
            then 'présente' else 'ABSENTE' end
union all select 'annuler_encaissement',
       case when exists (select 1 from pg_proc where proname='annuler_encaissement')
            then 'présente' else 'ABSENTE' end;

-- Les moyens disponibles (doit contenir card, cheque_resto, virement) :
select enumlabel from pg_enum
 where enumtypid = 'payment_provider'::regtype order by enumsortorder;

-- LE TEST QUI COMPTE — le double encaissement.
--   1. sur une note de 100 DT, encaisser 60 en carte ;
--   2. depuis un SECOND onglet resté sur l'ancien affichage, tenter d'encaisser
--      100 en espèces → doit être REFUSÉ (« dépasse ce qui reste dû »), et non
--      accepté en portant le total encaissé à 160.
-- select montant_restant('<uuid>');



-- ###########################################################################
-- PATCH 7/20 : pourboires.sql
-- ###########################################################################

-- ===========================================================================
-- POURBOIRES
-- ===========================================================================
-- À jouer APRÈS paiements-multiples.sql. Idempotent.
--
-- ── Pourquoi ils n'avaient aucun chemin ───────────────────────────────────
-- `encaisser` REFUSE tout dépassement du montant dû — c'est ce qui empêche
-- d'encaisser deux fois la même table. Conséquence : un client qui laisse
-- 50 DT sur une note de 46 ne pouvait pas être servi. Le caissier n'avait que
-- de mauvaises options : rendre la monnaie qu'on ne lui demandait pas, ou
-- gonfler une remise à l'envers.
--
-- ── Un pourboire n'est PAS un règlement ───────────────────────────────────
-- Il ne solde rien : la note reste due à hauteur de son total. Il vit donc
-- dans une colonne à part, et `montant_restant` ne le voit jamais. C'est ce
-- qui garantit que l'ajout des pourboires ne peut pas dérégler l'encaissement.
--
-- Il n'entre pas non plus dans le chiffre d'affaires : pas de TVA dessus, pas
-- de commission. Comme `orders.total_amount` l'ignore, c'est automatique — il
-- n'y avait rien à retrancher, seulement à ne rien ajouter.
--
-- ── ⚠️ LE DÉTAIL QUI FAIT TOMBER LA CAISSE JUSTE ──────────────────────────
-- Un pourboire EN ESPÈCES entre physiquement dans le tiroir. S'il ne comptait
-- pas dans « espèces attendues », le comptage du soir afficherait un excédent
-- tous les jours — et un écart qu'on voit tous les soirs est un écart que
-- personne ne regarde plus. Les pourboires par carte, eux, n'y sont pas.
-- ===========================================================================

alter table payments
  add column if not exists pourboire numeric(10,3) not null default 0;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'payments_pourboire_positif'
  ) then
    alter table payments
      add constraint payments_pourboire_positif check (pourboire >= 0);
  end if;
end $$;

comment on column payments.pourboire is
  'Pourboire reçu AVEC ce règlement. Hors chiffre d''affaires, hors TVA — il ne solde rien.';

-- ---------------------------------------------------------------------------
-- Encaisser, pourboire compris
-- ---------------------------------------------------------------------------
create or replace function encaisser(
  p_order       uuid,
  p_moyen       text,
  p_montant     numeric default null,
  p_participant uuid    default null,
  p_note        text    default null,
  p_server      uuid    default null,
  p_nom         text    default null,
  p_pourboire   numeric default 0
)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto     uuid;
  v_statut    text;
  v_restant   numeric(12,3);
  v_montant   numeric(12,3);
  v_pourboire numeric(12,3);
begin
  select restaurant_id, status::text into v_resto, v_statut
    from orders where id = p_order;

  if v_resto is null then
    raise exception 'Commande introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''encaisser cette note.';
  end if;
  if v_statut = 'cancelled' then
    raise exception 'Cette commande est annulée.';
  end if;

  -- RELECTURE EN BASE, dans la transaction. C'est tout l'intérêt de la
  -- fonction : le montant restant n'est jamais celui qu'affichait l'écran il y
  -- a trente secondes.
  v_restant := montant_restant(p_order);
  if v_restant <= 0 then
    raise exception 'Cette note est déjà réglée.';
  end if;

  -- Sans montant : on solde. C'est le cas courant, et le geste le plus rapide.
  v_montant := round(coalesce(p_montant, v_restant), 3);
  v_pourboire := round(greatest(coalesce(p_pourboire, 0), 0), 3);

  if v_montant <= 0 then
    raise exception 'Le montant doit être supérieur à zéro.';
  end if;
  -- On REFUSE de dépasser plutôt que d'absorber la différence : un excédent
  -- silencieux est un écart de caisse que personne ne retrouve le soir. Le
  -- pourboire, lui, passe par `p_pourboire` — pas par le montant réglé.
  if v_montant > v_restant then
    raise exception 'Le montant dépasse ce qui reste dû (% DT). Un surplus se saisit en pourboire.', v_restant;
  end if;

  insert into payments
    (order_id, restaurant_id, provider, state, amount, settled_at,
     participant_id, encaisse_par, nom_encaisseur, note, pourboire)
  values
    (p_order, v_resto, p_moyen::payment_provider, 'succeeded', v_montant, now(),
     p_participant, p_server, p_nom, nullif(btrim(coalesce(p_note, '')), ''),
     v_pourboire);

  v_restant := montant_restant(p_order);

  if v_restant <= 0 then
    -- SOLDÉE. Le cycle n'autorise `paid` que depuis `served` : quand la note
    -- est réglée avant d'être servie (paiement d'avance, table « en ligne »),
    -- on marque le PAIEMENT sans forcer le statut — le service continue, et la
    -- commande basculera normalement.
    if v_statut = 'served' then
      update orders set status = 'paid' where id = p_order and status::text = 'served';
    else
      update orders set payment_status = 'paid' where id = p_order;
    end if;
  else
    update orders set payment_status = 'partial' where id = p_order;
  end if;

  perform _journaliser(
    v_resto, 'encaissement', p_order, v_montant,
    format('%s%s%s', p_moyen,
           case when p_participant is null then '' else ' · part d''un convive' end,
           case when v_pourboire > 0 then format(' · pourboire %s', v_pourboire) else '' end),
    p_server, p_nom);

  return v_restant;
end $$;

revoke all on function encaisser(uuid, text, numeric, uuid, text, uuid, text, numeric) from public;
grant execute on function encaisser(uuid, text, numeric, uuid, text, uuid, text, numeric) to authenticated;

-- L'ancienne signature à sept arguments deviendrait ambiguë face à celle-ci,
-- dont le huitième paramètre a une valeur par défaut.
drop function if exists encaisser(uuid, text, numeric, uuid, text, uuid, text);

-- ---------------------------------------------------------------------------
-- Qui a reçu combien — le partage de fin de service
-- ---------------------------------------------------------------------------
-- Les pourboires se répartissent, et la répartition se discute. Elle se
-- discute mieux avec un chiffre qu'avec des souvenirs.
create or replace function pourboires_par_serveur(p_session uuid)
returns table (
  server_id uuid,
  nom       text,
  especes   numeric(12,3),
  autres    numeric(12,3),
  total     numeric(12,3)
)
language sql
stable
security definer
set search_path = public
as $$
  with s as (select * from caisse_sessions where id = p_session)
  select p.encaisse_par,
         coalesce(max(p.nom_encaisseur), 'Non identifié'),
         coalesce(sum(p.pourboire) filter (where p.provider = 'cash'), 0),
         coalesce(sum(p.pourboire) filter (where p.provider <> 'cash'), 0),
         coalesce(sum(p.pourboire), 0)
    from payments p
    join orders o on o.id = p.order_id
    cross join s
   where o.restaurant_id = s.restaurant_id
     and p.state = 'succeeded'
     and p.pourboire > 0
     and p.created_at >= s.ouverte_le
     and p.created_at <= coalesce(s.fermee_le, now())
   group by p.encaisse_par
   having coalesce(sum(p.pourboire), 0) > 0
   order by 5 desc;
$$;

revoke all on function pourboires_par_serveur(uuid) from public;
grant execute on function pourboires_par_serveur(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Le rapport X / Z compte les pourboires — et le tiroir avec
-- ---------------------------------------------------------------------------
create or replace function caisse_rapport(p_session uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_s          caisse_sessions%rowtype;
  v_fin        timestamptz;
  v_ventes     numeric(12,3) := 0;
  v_especes    numeric(12,3) := 0;
  v_autres     numeric(12,3) := 0;
  v_pb_especes numeric(12,3) := 0;
  v_pb_autres  numeric(12,3) := 0;
  v_nb         integer := 0;
  v_entrees    numeric(12,3) := 0;
  v_sorties    numeric(12,3) := 0;
  v_tva        jsonb := '[]'::jsonb;
  v_attendues  numeric(12,3);
begin
  select * into v_s from caisse_sessions where id = p_session;
  if not found then
    return null;
  end if;
  if not (is_owner_of(v_s.restaurant_id) or is_admin()) then
    return null;
  end if;

  -- Session ouverte : on arrête le décompte à MAINTENANT (rapport X).
  v_fin := coalesce(v_s.fermee_le, now());

  select coalesce(sum(o.total_amount), 0), count(*)
    into v_ventes, v_nb
    from orders o
   where o.restaurant_id = v_s.restaurant_id
     and o.status = 'paid'
     and o.paid_at >= v_s.ouverte_le
     and o.paid_at <= v_fin;

  -- Par moyen de paiement, ET les pourboires du même mouvement. La colonne
  -- `pourboire` peut manquer si ce patch n'est pas joué : on la lit
  -- séparément, en repli silencieux.
  select
    coalesce(sum(p.amount) filter (where p.provider = 'cash'), 0),
    coalesce(sum(p.amount) filter (where p.provider <> 'cash'), 0)
    into v_especes, v_autres
    from payments p
    join orders o on o.id = p.order_id
   where o.restaurant_id = v_s.restaurant_id
     and p.state = 'succeeded'
     and p.created_at >= v_s.ouverte_le
     and p.created_at <= v_fin;

  begin
    select
      coalesce(sum(p.pourboire) filter (where p.provider = 'cash'), 0),
      coalesce(sum(p.pourboire) filter (where p.provider <> 'cash'), 0)
      into v_pb_especes, v_pb_autres
      from payments p
      join orders o on o.id = p.order_id
     where o.restaurant_id = v_s.restaurant_id
       and p.state = 'succeeded'
       and p.created_at >= v_s.ouverte_le
       and p.created_at <= v_fin;
  exception when others then
    v_pb_especes := 0;
    v_pb_autres := 0;
  end;

  select
    coalesce(sum(m.montant) filter (where m.sens = 'entree'), 0),
    coalesce(sum(m.montant) filter (where m.sens = 'sortie'), 0)
    into v_entrees, v_sorties
    from caisse_mouvements m
   where m.session_id = p_session;

  -- Ventilation TVA du service. `order_tva` (supabase/tva.sql) peut ne pas
  -- exister : le rapport sort quand même, sans son pied fiscal.
  begin
    select coalesce(jsonb_agg(t order by t->>'taux'), '[]'::jsonb)
      into v_tva
      from (
        select jsonb_build_object(
                 'taux', taux,
                 'base_ht', sum(base_ht),
                 'tva', sum(montant_tva),
                 'ttc', sum(total_ttc)
               ) as t
          from orders o
          cross join lateral order_tva(o.id)
         where o.restaurant_id = v_s.restaurant_id
           and o.status = 'paid'
           and o.paid_at >= v_s.ouverte_le
           and o.paid_at <= v_fin
         group by taux
      ) x;
  exception when others then
    v_tva := '[]'::jsonb;
  end;

  -- CE QUI DEVRAIT ÊTRE DANS LE TIROIR. Les pourboires EN ESPÈCES y sont
  -- physiquement : les omettre ferait apparaître un excédent tous les soirs.
  -- Ceux par carte n'y sont pas.
  v_attendues := v_s.fond_initial + v_especes + v_pb_especes + v_entrees - v_sorties;

  return jsonb_build_object(
    'session_id',      v_s.id,
    'numero_z',        v_s.numero_z,
    'ouverte_le',      v_s.ouverte_le,
    'fermee_le',       v_s.fermee_le,
    'cloturee',        v_s.fermee_le is not null,
    'fond_initial',    v_s.fond_initial,
    'total_ventes',    v_ventes,
    'total_especes',   v_especes,
    'total_autres',    v_autres,
    'nb_commandes',    v_nb,
    'entrees',         v_entrees,
    'sorties',         v_sorties,
    -- POURBOIRES — hors chiffre d'affaires, donc affichés à part et jamais
    -- additionnés aux ventes.
    'pourboires_especes', v_pb_especes,
    'pourboires_autres',  v_pb_autres,
    'pourboires_total',   v_pb_especes + v_pb_autres,
    'especes_attendues', v_attendues,
    'especes_comptees',  v_s.especes_comptees,
    'ecart',
      case when v_s.especes_comptees is null then null
           else v_s.especes_comptees - v_attendues
      end,
    'ventilation_tva', v_tva
  );
end $$;

revoke all on function caisse_rapport(uuid) from public;
grant execute on function caisse_rapport(uuid) to authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'payments.pourboire' as objet,
       case when exists (select 1 from information_schema.columns
                          where table_name='payments' and column_name='pourboire')
            then 'présente' else 'ABSENTE' end as etat
union all
select 'encaisser(… , p_pourboire)',
       case when exists (
              select 1 from pg_proc
               where proname='encaisser'
                 and pg_get_function_identity_arguments(oid)
                     = 'uuid, text, numeric, uuid, text, uuid, text, numeric')
            then 'présente' else 'ABSENTE' end
union all
select 'pourboires_par_serveur',
       case when exists (select 1 from pg_proc where proname='pourboires_par_serveur')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE — le tiroir doit tomber juste.
--   1. ouvrez une session avec 100 DT de fond ;
--   2. encaissez une note de 46 DT en espèces avec 4 DT de pourboire ;
--   3. `especes_attendues` doit valoir 150,000 — et non 146,000 :
-- select (caisse_rapport('<session>')->>'especes_attendues')::numeric;
--   4. `total_ventes` doit rester à 46,000 : un pourboire n'est pas une vente.



-- ###########################################################################
-- PATCH 8/20 : stations.sql
-- ###########################################################################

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



-- ###########################################################################
-- PATCH 9/20 : stations-articles-faits.sql
-- ###########################################################################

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



-- ###########################################################################
-- PATCH 10/20 : canaux-de-vente.sql
-- ###########################################################################

-- ===========================================================================
-- CANAUX DE VENTE — sur place, à emporter, livraison
-- ===========================================================================
-- À jouer APRÈS remises-et-annulations.sql (`_journaliser`,
-- `recalculer_total_commande`). Idempotent.
--
-- ── Ce qui existait déjà, et pourquoi ça ne suffit pas ────────────────────
-- La table « En ligne » (`REMOTE_TABLE_LABEL`) sert aujourd'hui de fourre-tout
-- pour tout ce qui n'est pas dans la salle : commande passée par un lien
-- partagé, un flyer, une story Instagram. Le convive laisse un numéro
-- (`contact_phone`) et le restaurant le rappelle.
--
-- Ça marche, mais ça ne DIT rien. Le restaurant ne sait pas s'il doit préparer
-- un sac ou dresser une assiette, ni si quelqu'un va venir chercher ou s'il
-- faut livrer. La cuisine dresse un plat qui refroidira pendant vingt minutes
-- de scooter, ou emballe un plat qu'on venait manger sur place.
--
-- Le canal est donc une donnée à part entière — pas une déduction à partir
-- d'un libellé de table.
--
-- ── Ce qu'on ne fait PAS ──────────────────────────────────────────────────
-- Aucune intégration de livreur, aucun calcul de distance, aucun suivi de
-- course. Le restaurant livre avec son propre scooter, ou confie à Glovo par
-- leur application — ce n'est pas ce logiciel qui doit s'en charger. Ici, on
-- enregistre l'ADRESSE, les FRAIS et l'HEURE VOULUE : les trois choses que la
-- cuisine et la caisse ont besoin de connaître.
--
-- ── ⚠️ Les frais de livraison SONT une vente ──────────────────────────────
-- Ils entrent dans `total_amount`, donc dans la TVA et dans la commission.
-- C'est correct : le restaurant les facture, ils font partie de la note. Les
-- traiter à part aurait donné un ticket dont le total ne tombe pas juste.
-- ===========================================================================

alter table orders
  add column if not exists canal            text        not null default 'sur_place',
  add column if not exists heure_voulue     timestamptz,
  add column if not exists adresse_livraison text,
  add column if not exists frais_livraison  numeric(10,3) not null default 0;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'orders_canal_connu') then
    alter table orders
      add constraint orders_canal_connu
        check (canal in ('sur_place', 'a_emporter', 'livraison'));
  end if;
  if not exists (select 1 from pg_constraint where conname = 'orders_frais_positifs') then
    alter table orders
      add constraint orders_frais_positifs check (frais_livraison >= 0);
  end if;
end $$;

comment on column orders.canal is
  'sur_place · a_emporter · livraison. Décide de la présentation en cuisine autant que de la note.';
comment on column orders.heure_voulue is
  'Quand le convive veut récupérer (ou être livré). Null = dès que prêt.';
comment on column orders.adresse_livraison is
  'Adresse en TEXTE LIBRE : une adresse tunisienne ne se met pas en cases.';
comment on column orders.frais_livraison is
  'Frais facturés. Ils ENTRENT dans le total, donc dans la TVA et la commission.';

-- ---------------------------------------------------------------------------
-- Réglages du restaurant
-- ---------------------------------------------------------------------------
-- Chaque canal s'active indépendamment : beaucoup de restaurants font
-- l'emporter sans livrer.
alter table restaurants
  add column if not exists emporter_actif  boolean       not null default false,
  add column if not exists livraison_active boolean      not null default false,
  add column if not exists frais_livraison_defaut numeric(10,3) not null default 0,
  add column if not exists delai_preparation_min  integer not null default 20;

comment on column restaurants.delai_preparation_min is
  'Délai annoncé au convive pour une commande à emporter. Sert à proposer une heure, pas à promettre.';

-- ---------------------------------------------------------------------------
-- Le total inclut les frais
-- ---------------------------------------------------------------------------
-- `recalculer_total_commande` ignorait les frais : une commande livrée
-- affichait le prix des plats seuls, et le livreur encaissait un montant que
-- la caisse ne connaissait pas.
create or replace function recalculer_total_commande(p_order uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_lignes numeric(12,3);
  v_remise numeric(12,3);
  v_frais  numeric(12,3);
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

  select coalesce(remise_montant, 0),
         -- Colonne optionnelle : `to_jsonb` évite de faire échouer toute la
         -- fonction là où canaux-de-vente.sql n'est pas joué.
         coalesce((to_jsonb(o) ->> 'frais_livraison')::numeric, 0)
    into v_remise, v_frais
    from orders o where o.id = p_order;

  -- LES FRAIS S'AJOUTENT APRÈS LA REMISE. Une remise de 10 % sur une note
  -- livrée porte sur les plats, pas sur la course : le restaurant ne se fait
  -- pas de cadeau sur ce qu'il paie à son livreur.
  update orders
     set total_amount = greatest(v_lignes - v_remise, 0) + v_frais
   where id = p_order;
end $$;

-- ---------------------------------------------------------------------------
-- Poser le canal d'une commande
-- ---------------------------------------------------------------------------
create or replace function definir_canal(
  p_order    uuid,
  p_canal    text,
  p_adresse  text default null,
  p_heure    timestamptz default null,
  p_frais    numeric default null,
  p_server   uuid default null,
  p_nom      text default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto  uuid;
  v_statut text;
  v_frais  numeric(10,3);
begin
  if p_canal not in ('sur_place', 'a_emporter', 'livraison') then
    raise exception 'Canal inconnu : %', p_canal;
  end if;

  select restaurant_id, status::text into v_resto, v_statut
    from orders where id = p_order;

  if v_resto is null then
    raise exception 'Commande introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit de modifier cette commande.';
  end if;
  if v_statut in ('paid', 'cancelled') then
    raise exception 'Cette note est close.';
  end if;

  -- UNE LIVRAISON SANS ADRESSE N'EST PAS UNE LIVRAISON. On refuse plutôt que
  -- d'enregistrer une course que personne ne saura effectuer.
  if p_canal = 'livraison' and btrim(coalesce(p_adresse, '')) = '' then
    raise exception 'Une livraison demande une adresse.';
  end if;

  -- Frais : ceux qu'on passe, sinon ceux du restaurant, et zéro hors livraison.
  if p_canal = 'livraison' then
    v_frais := coalesce(
      p_frais,
      (select frais_livraison_defaut from restaurants where id = v_resto),
      0);
  else
    v_frais := 0;
  end if;

  update orders
     set canal             = p_canal,
         adresse_livraison = case when p_canal = 'livraison'
                                  then btrim(p_adresse) else null end,
         heure_voulue      = p_heure,
         frais_livraison   = v_frais
   where id = p_order;

  perform recalculer_total_commande(p_order);
  perform _journaliser(
    v_resto, 'canal', p_order, v_frais,
    format('canal : %s', p_canal), p_server, p_nom);

  return true;
end $$;

revoke all on function definir_canal(uuid, text, text, timestamptz, numeric, uuid, text) from public;
grant execute on function definir_canal(uuid, text, text, timestamptz, numeric, uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- La cuisine doit VOIR le canal
-- ---------------------------------------------------------------------------
-- C'est l'information qui décide du geste : dresser une assiette ou remplir
-- une barquette. L'écran de poste l'affiche en tête de carte, à côté de la
-- table — un plat à emporter dressé comme un plat de salle arrive froid et
-- renversé.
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
  unite         int,
  unites_total  int,
  product_name  text,
  note          text,
  client_note   text,
  diner_name    text,
  image_url     text,
  fait          boolean,
  canal         text,
  heure_voulue  timestamptz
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
         (d.item_id is not null) as fait,
         -- Colonnes optionnelles : lues par `to_jsonb` pour que l'écran de
         -- cuisine continue de fonctionner là où ce patch n'est pas joué.
         coalesce(to_jsonb(o) ->> 'canal', 'sur_place'),
         (to_jsonb(o) ->> 'heure_voulue')::timestamptz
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
           d.item_id is null
           and (
             o.status in ('confirmed', 'preparing')
             -- LE DESSERT COMMANDÉ APRÈS LE PLAT. Sur une commande déjà
             -- servie, seuls comptent les articles arrivés APRÈS l'heure du
             -- service : les autres sont sortis de cuisine depuis longtemps.
             or (
               o.status = 'served'
               and o.served_at is not null
               and i.created_at > o.served_at
             )
           )
         -- Mode HISTORIQUE : ce que ce poste a terminé AUJOURD'HUI.
         else
           d.item_id is not null and d.done_at >= date_trunc('day', now())
       end
     )
   -- L'HEURE VOULUE D'ABORD quand il y en a une : une commande à emporter pour
   -- 20 h passe avant une commande de salle arrivée plus tôt, sinon elle sort
   -- froide ou en retard.
   order by coalesce((to_jsonb(o) ->> 'heure_voulue')::timestamptz, o.confirmed_at)
              nulls last,
            o.order_number, i.id, u.rang;
end $$;

revoke all on function station_orders(text, boolean) from public;
grant execute on function station_orders(text, boolean) to anon, authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'orders.canal' as objet,
       case when exists (select 1 from information_schema.columns
                          where table_name='orders' and column_name='canal')
            then 'présente' else 'ABSENTE' end as etat
union all
select 'orders.frais_livraison',
       case when exists (select 1 from information_schema.columns
                          where table_name='orders' and column_name='frais_livraison')
            then 'présente' else 'ABSENTE' end
union all
select 'restaurants.livraison_active',
       case when exists (select 1 from information_schema.columns
                          where table_name='restaurants' and column_name='livraison_active')
            then 'présente' else 'ABSENTE' end
union all
select 'definir_canal',
       case when exists (select 1 from pg_proc where proname='definir_canal')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE — les frais entrent dans le total ET dans la TVA.
--   1. select definir_canal('<commande>', 'livraison', 'Rue de Marseille, Tunis', null, 5);
--   2. le total doit avoir augmenté de 5,000 ;
--   3. la ventilation doit toujours tomber juste :
-- select o.total_amount,
--        (select sum(total_ttc) from order_tva(o.id)) as ventilation
--   from orders o where o.id = '<commande>';
--
-- ⚠️ Si les deux DIFFÈRENT de 5,000, c'est normal et voulu : `order_tva` ne
-- ventile que les ARTICLES. Les frais de livraison portent leur propre TVA,
-- au taux de service — à trancher avec votre comptable avant d'éditer des
-- tickets de livraison. C'est le seul point de ce patch qui demande une
-- décision fiscale, et il vaut mieux le savoir maintenant.



-- ###########################################################################
-- PATCH 11/20 : cuisine-ajouts-apres-service.sql
-- ###########################################################################

-- ===========================================================================
-- La cuisine voit les plats ajoutés APRÈS le service
-- ===========================================================================
-- À jouer APRÈS stations-articles-faits.sql. Idempotent.
--
-- ── Le trou, et il est en production ──────────────────────────────────────
-- Un convive PEUT ajouter un plat à une commande déjà servie : le dessert, le
-- café, la deuxième tournée. `client-adds-to-open-order.sql` l'autorise
-- explicitement sur `confirmed`, `preparing` ET `served`.
--
-- Mais `station_orders` ne regardait que `confirmed` et `preparing`. Ce plat
-- n'apparaissait donc **sur aucun écran de cuisine**. Le convive le voit sur
-- son téléphone, le serveur reçoit une notification « ajout à valider », le
-- back-office l'affiche sur la note — et personne ne le prépare. C'est le pire
-- genre de panne : tout le monde croit que ça marche.
--
-- ── La règle exacte : ce qui est arrivé APRÈS `served_at` ─────────────────
-- On ne peut pas simplement ajouter `served` aux statuts acceptés. Une
-- commande peut être marquée « Prête » à la main par le serveur, sans que la
-- cuisine ait rayé quoi que ce soit sur son écran : tous ses plats
-- réapparaîtraient alors, comme s'il fallait les refaire.
--
-- On ne retient donc, sur une commande servie, que les articles **créés après
-- l'heure du service**. Ceux-là n'ont, par construction, jamais été préparés.
--
-- Un `served_at` absent (donnée ancienne, statut posé sans horodatage) fait
-- retomber la condition à FAUX : on préfère ne rien afficher qu'afficher toute
-- une commande déjà servie.
-- ===========================================================================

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
  unite         int,
  unites_total  int,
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
           d.item_id is null
           and (
             o.status in ('confirmed', 'preparing')
             -- LE DESSERT COMMANDÉ APRÈS LE PLAT. Sur une commande déjà
             -- servie, seuls comptent les articles arrivés APRÈS l'heure du
             -- service : les autres sont sortis de cuisine depuis longtemps.
             or (
               o.status = 'served'
               and o.served_at is not null
               and i.created_at > o.served_at
             )
           )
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
-- Le passage automatique en « Prête » ne doit pas se déclencher deux fois
-- ---------------------------------------------------------------------------
-- `station_production_terminee` regarde TOUS les articles couverts. Un plat
-- ajouté après le service rendrait la commande « incomplète » à nouveau — sans
-- conséquence, puisque `station_commande_prete` ne sait pas revenir en arrière
-- et qu'une commande déjà `served` n'y gagne rien. Aucun changement nécessaire,
-- mais il valait mieux l'avoir vérifié que le découvrir en salle.

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
-- LE TEST QUI COMPTE, en conditions réelles :
--   1. sur une commande marquée « Prête », ajoutez un dessert depuis l'app
--      client ;
--   2. il doit apparaître SEUL sur l'écran de cuisine — pas les plats déjà
--      servis :
-- select order_number, status, product_name, unite, unites_total
--   from station_orders('XXXXXX')
--  order by order_number;
--
--   3. contrôle inverse : marquez une commande « Prête » à la main SANS que la
--      cuisine ait rien rayé, et vérifiez qu'elle ne réapparaît PAS.



-- ###########################################################################
-- PATCH 12/20 : offre-a-la-une.sql
-- ###########################################################################

-- ============================================================================
-- GUESTO — Promotion « À la une » par défaut.
-- Patch IDEMPOTENT. À exécuter dans le SQL Editor Supabase (après schema.sql).
-- ============================================================================
--
-- L'encart promo de l'App Client (« À la une ») met en avant le PREMIER
-- produit en offre. Ce patch permet à l'owner de CHOISIR ce produit depuis le
-- back-office (Menu → étoile sur un produit en offre) au lieu de subir
-- l'ordre du menu.
--
-- L'application lit `featured` de façon défensive : tout fonctionne même
-- AVANT l'exécution de ce patch — la sélection est alors simplement
-- indisponible (message explicite au premier clic sur l'étoile).
-- ----------------------------------------------------------------------------

alter table products
  add column if not exists featured boolean not null default false;

-- Une seule vedette par restaurant — garanti en base, pas seulement en app.
create unique index if not exists products_one_featured_per_restaurant
  on products (restaurant_id)
  where featured;

-- Réexpose la vue menu_products avec la nouvelle colonne (`select p.*` est
-- figé à la création de la vue → drop + recreate, comme product-media.sql).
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



-- ###########################################################################
-- PATCH 13/20 : edition-lignes-caisse.sql
-- ###########################################################################

-- ===========================================================================
-- Éditer les lignes d'une commande : depuis la CAISSE, et jusqu'au SERVICE
-- ===========================================================================
-- À jouer APRÈS remises-et-annulations.sql (il fournit `_peut_geste_caisse`,
-- `_journaliser` et `recalculer_total_commande`). Idempotent.
--
-- ── Les deux trous que ça bouche ───────────────────────────────────────────
--
-- 1. LA CAISSE NE POUVAIT RIEN ÉDITER. Aucune policy n'autorise l'owner à
--    écrire dans `order_items` : il ne peut que lire. Ajouter le café oublié
--    ou corriger une quantité obligeait à prendre le téléphone d'un serveur —
--    au comptoir, avec le client qui attend son addition.
--
-- 2. PLUS PERSONNE NE POUVAIT AJOUTER APRÈS LE SERVICE. Les policies du
--    serveur s'arrêtent à `preparing`. Or le convive, lui, PEUT ajouter sur
--    une commande `served` (client-adds-to-open-order.sql) : le dessert et le
--    café se commandent précisément là. Le serveur était le seul à ne pas
--    pouvoir le faire pour lui.
--
-- ── Pourquoi des fonctions et pas une policy pour l'owner ─────────────────
-- Une policy laisserait le navigateur choisir le PRIX de la ligne qu'il
-- insère. C'est l'invariant le plus ancien de ce projet : un prix ne vient
-- jamais du client, il est relu en base. Ces fonctions lisent `products`
-- elles-mêmes, avec la même règle d'offre que partout ailleurs.
--
-- Et elles journalisent. Ajouter un plat sur une note ouverte est aussi
-- sensible qu'une remise — dans l'autre sens, mais tout aussi utile à tracer.
--
-- ── Ce qu'on refuse volontairement ────────────────────────────────────────
-- Passer une quantité à ZÉRO. Supprimer une ligne sans motif est exactement
-- le geste que `annuler_ligne` existe pour encadrer : le plat a peut-être été
-- préparé, et une ligne qui disparaît en silence est indistinguable d'un vol.
-- La fonction renvoie donc une erreur qui NOMME le bon geste.
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- 1. AJOUTER un article à une commande ouverte
-- ---------------------------------------------------------------------------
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
  select id, name, price, promo_price, image_url
    into v_p
    from products
   where id = p_product
     and restaurant_id = v_resto;

  if v_p.id is null then
    raise exception 'Produit introuvable dans votre carte.';
  end if;

  -- LE PRIX EST RELU ICI. Prix d'offre s'il existe ET s'il est inférieur : le
  -- back-office refuse déjà une « offre » plus chère, mais une écriture SQL
  -- directe ne le sait pas — et on ne facture jamais plus que le prix affiché.
  v_prix := case
              when v_p.promo_price is not null
               and v_p.promo_price > 0
               and v_p.promo_price < v_p.price
              then v_p.promo_price
              else v_p.price
            end;

  -- CONSOLIDATION : une ligne du même produit avec la MÊME note existe déjà ?
  -- On l'augmente. Deux lignes identiques sur une note se lisent comme une
  -- erreur de saisie, et compliquent l'encaissement par article.
  select id into v_id
    from order_items
   where order_id = p_order
     and product_id = p_product
     and coalesce(nullif(btrim(note), ''), '') is not distinct from coalesce(v_note, '')
     and coalesce(to_jsonb(order_items) ->> 'item_status', 'accepted') <> 'rejected'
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

  -- `recalculer_total_commande` est déjà appelé par le trigger sur
  -- `order_items` — inutile de le refaire.
  perform _journaliser(
    v_resto, 'ajout', p_order, v_prix * v_qty,
    format('%s × %s ajouté depuis la caisse', v_qty, v_p.name),
    p_server, p_nom);

  return v_id;
end $$;

-- ---------------------------------------------------------------------------
-- 2. CORRIGER la quantité d'une ligne
-- ---------------------------------------------------------------------------
-- Quantité ABSOLUE, jamais un incrément : deux appuis rapides ne peuvent pas
-- se dédoubler. C'est la même règle que dans l'App Serveur.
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
    -- On NOMME le bon geste plutôt que de supprimer en silence. Une ligne qui
    -- disparaît sans motif est indistinguable d'un vol.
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
    return p_qty; -- rien à écrire, rien à journaliser
  end if;

  update order_items set qty = p_qty where id = p_item;

  perform _journaliser(
    v_resto, 'quantite', v_order, null,
    format('%s : %s → %s', v_nom, v_avant, p_qty),
    p_server, p_nom);

  return p_qty;
end $$;

revoke all on function caisse_ajouter_article(uuid, uuid, int, text, uuid, text) from public;
grant execute on function caisse_ajouter_article(uuid, uuid, int, text, uuid, text) to authenticated;

revoke all on function caisse_changer_quantite(uuid, int, uuid, text) from public;
grant execute on function caisse_changer_quantite(uuid, int, uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. Le SERVEUR peut ajouter sur une commande déjà servie
-- ---------------------------------------------------------------------------
-- Le dessert, le café, la deuxième tournée. Le convive peut déjà le faire
-- depuis son téléphone (client-adds-to-open-order.sql) : le serveur ne pouvait
-- pas le faire pour lui, ce qui n'a aucun sens en salle.
--
-- ⚠️ INSERT SEULEMENT. Modifier ou supprimer une ligne DÉJÀ SERVIE reste
-- interdit par cette voie : le plat est sorti de cuisine, et le retirer passe
-- par `annuler_ligne`, avec motif et trace. C'est la même frontière que pour
-- le convive.
drop policy if exists "items : serveur ajoute apres service" on order_items;
create policy "items : serveur ajoute apres service"
  on order_items for insert
  with check (
    exists (
      select 1 from orders o
      where o.id = order_id
        and is_active_server_of(o.restaurant_id)
        and o.status = 'served'
    )
  );

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'caisse_ajouter_article' as objet,
       case when exists (select 1 from pg_proc where proname='caisse_ajouter_article')
            then 'présente' else 'ABSENTE' end as etat
union all
select 'caisse_changer_quantite',
       case when exists (select 1 from pg_proc where proname='caisse_changer_quantite')
            then 'présente' else 'ABSENTE' end
union all
select 'policy serveur ajoute apres service',
       case when exists (select 1 from pg_policies
                          where tablename='order_items'
                            and policyname='items : serveur ajoute apres service')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE — le prix ne vient pas de l'appelant :
--   1. relevez le prix d'un produit en promotion ;
--   2. ajoutez-le depuis la caisse ;
--   3. vérifiez que `order_items.unit_price` porte le PRIX D'OFFRE, et non le
--      prix catalogue.
-- select i.product_name, i.unit_price, p.price, p.promo_price
--   from order_items i join products p on p.id = i.product_id
--  where i.order_id = '<uuid>' order by i.created_at desc limit 3;



-- ###########################################################################
-- PATCH 14/20 : happy-hour.sql
-- ###########################################################################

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



-- ###########################################################################
-- PATCH 15/20 : caisse-vente.sql
-- ###########################################################################

-- ===========================================================================
-- OUVRIR UNE VENTE DEPUIS LA CAISSE
-- ===========================================================================
-- À jouer APRÈS remises-et-annulations.sql (`_peut_geste_caisse`,
-- `_journaliser`). Idempotent.
--
-- ── Le trou central de la caisse ──────────────────────────────────────────
-- Guesto sait tout faire SUR une commande existante : ajouter, remiser,
-- encaisser, imprimer. Mais il ne sait pas en OUVRIR une depuis la caisse.
-- Un client qui prend un café au comptoir n'a pas scanné de QR et n'a pas de
-- serveur en salle : personne ne peut créer sa vente.
--
-- C'est ce qui distingue un système de prise de commande d'une caisse.
--
-- ── Pourquoi la vente naît directement « confirmée » ──────────────────────
-- Le cycle impose `selection → pending_confirmation → confirmed`, et rien
-- n'atteint la cuisine sans la validation d'un membre du personnel. Ici, le
-- caissier EST ce membre : il a le client devant lui, il tape la commande, il
-- la valide par le fait même de la saisir. Lui demander de confirmer ensuite
-- serait un clic de cérémonie.
--
-- C'est légal en base : `enforce_order_transition` ne se déclenche qu'à
-- l'UPDATE (il compare `old` et `new`), et `assign_order_number` attribue bien
-- un numéro dès l'INSERT dès lors que le statut n'est pas `selection`. Une
-- vente de comptoir est donc numérotée comme les autres, et part en cuisine
-- immédiatement.
-- ===========================================================================

create or replace function caisse_ouvrir_vente(
  p_table    uuid,
  p_couverts int  default 1,
  p_canal    text default 'sur_place',
  p_server   uuid default null,
  p_nom      text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto uuid;
  v_id    uuid;
begin
  select restaurant_id into v_resto from tables where id = p_table;

  if v_resto is null then
    raise exception 'Table introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''ouvrir une vente ici.';
  end if;

  insert into orders (
    restaurant_id, table_id, server_id, created_by,
    status, guest_count, submitted_at, confirmed_at
  )
  values (
    v_resto, p_table, p_server, auth.uid(),
    'confirmed', greatest(coalesce(p_couverts, 1), 1), now(), now()
  )
  returning id into v_id;

  -- Le canal ne se pose que s'il sort de l'ordinaire, et seulement si
  -- canaux-de-vente.sql est joué. Un `update` sur une colonne absente ferait
  -- échouer l'ouverture de vente pour un réglage facultatif.
  if p_canal is not null and p_canal <> 'sur_place' then
    begin
      update orders set canal = p_canal where id = v_id;
    exception when others then
      null;
    end;
  end if;

  perform _journaliser(
    v_resto, 'vente', v_id, null,
    'vente ouverte depuis la caisse', p_server, p_nom);

  return v_id;
end $$;

revoke all on function caisse_ouvrir_vente(uuid, int, text, uuid, text) from public;
grant execute on function caisse_ouvrir_vente(uuid, int, text, uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- La dernière vente — pour le duplicata
-- ---------------------------------------------------------------------------
-- « Réimprimer le dernier ticket » est le bouton le plus utilisé d'une caisse :
-- le client revient trois minutes plus tard parce qu'il lui faut la facture.
-- Sans lui, il faut retrouver la commande dans une liste.
create or replace function caisse_derniere_vente(p_restaurant uuid)
returns table (
  order_id     uuid,
  order_number int,
  total        numeric(12,3),
  paid_at      timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select o.id, o.order_number, o.total_amount, o.paid_at
    from orders o
   where o.restaurant_id = p_restaurant
     and o.status = 'paid'
     and (is_owner_of(p_restaurant) or is_active_server_of(p_restaurant) or is_admin())
   order by o.paid_at desc nulls last
   limit 1;
$$;

revoke all on function caisse_derniere_vente(uuid) from public;
grant execute on function caisse_derniere_vente(uuid) to authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'caisse_ouvrir_vente' as objet,
       case when exists (select 1 from pg_proc where proname='caisse_ouvrir_vente')
            then 'présente' else 'ABSENTE' end as etat
union all
select 'caisse_derniere_vente',
       case when exists (select 1 from pg_proc where proname='caisse_derniere_vente')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE — la vente doit être NUMÉROTÉE et partir en cuisine.
--   select caisse_ouvrir_vente('<table>', 1);
--   select order_number, status, confirmed_at from orders
--    order by created_at desc limit 1;
--   `order_number` ne doit PAS être null, et `status` doit valoir 'confirmed'.
--   Ajoutez-y un plat : il doit apparaître sur l'écran de cuisine du poste
--   qui couvre sa catégorie.



-- ###########################################################################
-- PATCH 16/20 : transfert-tables.sql
-- ###########################################################################

-- ===========================================================================
-- Transfert et regroupement de tables
-- ===========================================================================
-- À jouer dans le SQL Editor de Supabase. Idempotent.
--
-- Deux gestes que tout restaurant fait, et qui n'existaient pas :
--   · DÉPLACER une commande de la table 4 vers la 9 (le groupe change de
--     place, la terrasse se libère, une erreur de saisie) ;
--   · RÉUNIR deux tables qui se rejoignent en une seule note.
--
-- ── ⚠️ LE PIÈGE, déjà rencontré sur ce projet ──────────────────────────────
-- Une première version de la fusion avait été écrite puis RETIRÉE, à cause de
-- ceci : la commande vidée était passée en `cancelled`. Or
-- `notify_order_lifecycle` pousse « votre commande a été annulée » à tous les
-- convives de cette commande — et leurs plats étaient en train de cuire, sur
-- la note d'à côté. Des clients recevaient une annulation pour une commande
-- bien vivante.
--
-- La commande source est donc **SUPPRIMÉE**, pas annulée. Aucune notification
-- n'est émise sur un DELETE, et `cascade-deletes.sql` a déjà rendu l'opération
-- sûre (les participants suivent, l'historique se délie).
--
-- ── Ce qu'on refuse de fusionner ───────────────────────────────────────────
-- Une commande qui porte des PAIEMENTS. La supprimer emporterait les
-- règlements en cascade : de l'argent encaissé disparaîtrait du rapport Z
-- sans laisser de trace. Mieux vaut refuser et le dire.
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- 1. DÉPLACER une commande vers une autre table
-- ---------------------------------------------------------------------------
create or replace function transferer_commande(
  p_order  uuid,
  p_table  uuid,
  p_server uuid default null,
  p_nom    text default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto     uuid;
  v_statut    text;
  v_ancienne  text;
  v_nouvelle  text;
begin
  select o.restaurant_id, o.status::text, t.label
    into v_resto, v_statut, v_ancienne
    from orders o
    left join tables t on t.id = o.table_id
   where o.id = p_order;

  if v_resto is null then
    raise exception 'Commande introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit de déplacer cette commande.';
  end if;
  if v_statut in ('paid', 'cancelled') then
    raise exception 'Cette commande est close : elle ne se déplace plus.';
  end if;

  -- La table de destination doit appartenir AU MÊME restaurant. Sans ce
  -- contrôle, un identifiant copié d'un autre établissement enverrait la
  -- commande chez le voisin — et elle y serait visible.
  select label into v_nouvelle
    from tables
   where id = p_table and restaurant_id = v_resto;

  if v_nouvelle is null then
    raise exception 'Table de destination introuvable dans cet établissement.';
  end if;

  update orders set table_id = p_table where id = p_order;

  perform _journaliser(
    v_resto, 'transfert', p_order, null,
    format('déplacée de %s vers %s', coalesce(v_ancienne, '?'), v_nouvelle),
    p_server, p_nom);
  return true;
end $$;

-- ---------------------------------------------------------------------------
-- 2. RÉUNIR plusieurs commandes en une seule
-- ---------------------------------------------------------------------------
-- Les articles ET les convives passent sur la commande cible, puis les sources
-- disparaissent. Les convives suivent volontairement : `order_items` pointe sur
-- `order_participants`, et laisser les participants derrière eux transformerait
-- « Sonia » en `client_anonyme` sur la note finale (`on delete set null`).
create or replace function regrouper_commandes(
  p_cible   uuid,
  p_sources uuid[],
  p_server  uuid default null,
  p_nom     text default null
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto    uuid;
  v_statut   text;
  v_src      uuid;
  v_deplaces integer := 0;
  v_n        integer;
  v_labels   text := '';
begin
  select restaurant_id, status::text into v_resto, v_statut
    from orders where id = p_cible;

  if v_resto is null then
    raise exception 'Commande de destination introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit de regrouper ces commandes.';
  end if;
  if v_statut in ('paid', 'cancelled') then
    raise exception 'La commande de destination est close.';
  end if;

  foreach v_src in array coalesce(p_sources, '{}'::uuid[]) loop
    if v_src = p_cible then
      continue; -- fusionner une commande avec elle-même : sans effet, sans erreur
    end if;

    -- Même établissement, et vivante.
    if not exists (
      select 1 from orders
       where id = v_src
         and restaurant_id = v_resto
         and status::text not in ('paid', 'cancelled')
    ) then
      raise exception 'Une des commandes à regrouper est introuvable ou déjà close.';
    end if;

    -- ⚠️ Des règlements déjà enregistrés. La suppression les emporterait en
    -- cascade : de l'argent encaissé sortirait du rapport Z sans trace.
    if exists (select 1 from payments where order_id = v_src) then
      raise exception
        'Une des commandes porte déjà un règlement : encaissez-la séparément plutôt que de la regrouper.';
    end if;

    select coalesce(t.label, '?') into v_n from orders o
      left join tables t on t.id = o.table_id where o.id = v_src;
    v_labels := v_labels || case when v_labels = '' then '' else ', ' end || v_n;

    -- Les convives d'abord : les articles doivent continuer de pointer sur
    -- une ligne vivante quand la source disparaîtra.
    update order_participants set order_id = p_cible where order_id = v_src;

    update order_items set order_id = p_cible where order_id = v_src;
    get diagnostics v_n = row_count;
    v_deplaces := v_deplaces + v_n;

    -- SUPPRESSION, jamais `cancelled` : voir l'en-tête de ce fichier.
    delete from orders where id = v_src;
  end loop;

  perform recalculer_total_commande(p_cible);
  perform _journaliser(
    v_resto, 'regroupement', p_cible, null,
    format('%s article(s) repris de : %s', v_deplaces, coalesce(nullif(v_labels, ''), '—')),
    p_server, p_nom);
  return v_deplaces;
end $$;

revoke all on function transferer_commande(uuid, uuid, uuid, text) from public;
grant execute on function transferer_commande(uuid, uuid, uuid, text) to authenticated;

revoke all on function regrouper_commandes(uuid, uuid[], uuid, text) from public;
grant execute on function regrouper_commandes(uuid, uuid[], uuid, text) to authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'transferer_commande' as objet,
       case when exists (select 1 from pg_proc where proname='transferer_commande')
            then 'présente' else 'ABSENTE' end as etat
union all
select 'regrouper_commandes',
       case when exists (select 1 from pg_proc where proname='regrouper_commandes')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE, en conditions réelles :
--   1. deux tables avec des commandes en cours, chacune avec un convive nommé ;
--   2. regrouper la seconde dans la première ;
--   3. vérifier que les NOMS des convives sont toujours là — c'est ce que la
--      reprise des participants protège :
--      select i.product_name, p.display_name
--        from order_items i
--        left join order_participants p on p.id = i.participant_id
--       where i.order_id = '<cible>';
--   4. vérifier qu'AUCUNE notification « commande annulée » n'est partie :
--      select created_at, title from notifications order by created_at desc limit 5;



-- ###########################################################################
-- PATCH 17/20 : rupture-de-stock.sql
-- ###########################################################################

-- ===========================================================================
-- RUPTURE DE STOCK EN UN GESTE — « on n'a plus de loup »
-- ===========================================================================
-- À jouer APRÈS remises-et-annulations.sql (`_journaliser`). Idempotent.
--
-- ── Pourquoi le back-office ne suffit pas ─────────────────────────────────
-- Retirer un plat de la carte existe déjà : `is_available = false`, depuis la
-- fiche produit. Mais c'est l'OWNER qui peut le faire, depuis un ordinateur.
--
-- Or celui qui apprend la rupture, c'est le SERVEUR — la cuisine le lui dit au
-- passe, en plein coup de feu. S'il doit trouver le patron, qui doit ouvrir le
-- back-office, le plat continue d'être vendu pendant vingt minutes. Et vingt
-- minutes plus tard, ce sont trois convives à qui il faut expliquer que leur
-- plat n'existe pas.
--
-- Le geste doit donc être à portée du serveur, dans son écran de saisie, et
-- prendre une seconde.
--
-- ── Ce qu'on trace, et pourquoi ───────────────────────────────────────────
-- `rupture_le` et `rupture_par` : QUAND et PAR QUI. Sans eux, un plat
-- disparaît de la carte sans que personne sache depuis quand — et au service
-- suivant, personne n'ose le remettre de peur qu'il manque encore.
--
-- C'est aussi ce qui permet d'afficher « en rupture depuis 19 h 12 » et de
-- tout remettre d'un geste en début de service, le vrai moment où l'on répare.
--
-- ⚠️ On ne remet RIEN automatiquement. Une carte qui se répare toute seule à
-- minuit vendrait le loup au premier convive du lendemain matin, alors que la
-- livraison n'arrive qu'à onze heures. C'est un geste humain, en connaissance
-- de cause.
-- ===========================================================================

alter table products
  add column if not exists rupture_le  timestamptz,
  add column if not exists rupture_par uuid references servers(id) on delete set null;

comment on column products.rupture_le is
  'Quand le plat a été mis en rupture. Null = il n''a pas été retiré par ce geste.';
comment on column products.rupture_par is
  'Qui l''a signalé. Null = le patron depuis le back-office, ou personne d''identifié.';

-- ---------------------------------------------------------------------------
-- Marquer (ou lever) une rupture
-- ---------------------------------------------------------------------------
-- Le SERVEUR ACTIF y a droit, pas seulement l'owner : c'est tout l'intérêt.
-- Il ne modifie rien d'autre — ni le prix, ni le nom, ni la photo. Une
-- fonction qui n'écrit que deux colonnes ne peut pas servir à autre chose.
create or replace function marquer_rupture(
  p_product uuid,
  p_rupture boolean default true,
  p_server  uuid    default null,
  p_nom     text    default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto uuid;
  v_nom   text;
begin
  select restaurant_id, name into v_resto, v_nom
    from products where id = p_product;

  if v_resto is null then
    raise exception 'Produit introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit de modifier la carte de ce restaurant.';
  end if;

  update products
     set is_available = not p_rupture,
         rupture_le   = case when p_rupture then now() else null end,
         rupture_par  = case when p_rupture then p_server else null end
   where id = p_product;

  perform _journaliser(
    v_resto, 'rupture', null, null,
    format('%s : %s', v_nom, case when p_rupture then 'en rupture' else 'remis à la carte' end),
    p_server, p_nom);

  return p_rupture;
end $$;

-- ---------------------------------------------------------------------------
-- Ce qui est en rupture, pour l'écran qui le répare
-- ---------------------------------------------------------------------------
-- On ne renvoie QUE les plats retirés par ce geste (`rupture_le is not null`),
-- jamais ceux que l'owner a désactivés volontairement depuis la fiche produit :
-- un plat d'hiver rangé en juin n'a rien à faire dans la liste des ruptures du
-- soir, et le remettre d'un « tout remettre » serait une mauvaise surprise.
create or replace function produits_en_rupture(p_restaurant uuid)
returns table (
  id         uuid,
  nom        text,
  categorie  text,
  depuis     timestamptz,
  par        text
)
language sql
stable
security definer
set search_path = public
as $$
  select p.id,
         p.name,
         coalesce(c.name, ''),
         p.rupture_le,
         coalesce(pr.full_name, '')
    from products p
    left join categories c on c.id = p.category_id
    left join profiles pr  on pr.id = p.rupture_par
   where p.restaurant_id = p_restaurant
     and p.rupture_le is not null
     and p.is_available = false
   order by p.rupture_le desc;
$$;

-- ---------------------------------------------------------------------------
-- Tout remettre à la carte — le geste de début de service
-- ---------------------------------------------------------------------------
create or replace function lever_toutes_ruptures(
  p_restaurant uuid,
  p_server     uuid default null,
  p_nom        text default null
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_n integer;
begin
  if not _peut_geste_caisse(p_restaurant) then
    raise exception 'Vous n''avez pas le droit de modifier la carte de ce restaurant.';
  end if;

  update products
     set is_available = true,
         rupture_le   = null,
         rupture_par  = null
   where restaurant_id = p_restaurant
     and rupture_le is not null
     and is_available = false;
  get diagnostics v_n = row_count;

  if v_n > 0 then
    perform _journaliser(
      p_restaurant, 'rupture', null, null,
      format('%s plat(s) remis à la carte', v_n), p_server, p_nom);
  end if;

  return v_n;
end $$;

revoke all on function marquer_rupture(uuid, boolean, uuid, text) from public;
grant execute on function marquer_rupture(uuid, boolean, uuid, text) to authenticated;

revoke all on function produits_en_rupture(uuid) from public;
grant execute on function produits_en_rupture(uuid) to authenticated;

revoke all on function lever_toutes_ruptures(uuid, uuid, text) from public;
grant execute on function lever_toutes_ruptures(uuid, uuid, text) to authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'products.rupture_le' as objet,
       case when exists (select 1 from information_schema.columns
                          where table_name='products' and column_name='rupture_le')
            then 'présente' else 'ABSENTE' end as etat
union all
select 'marquer_rupture',
       case when exists (select 1 from pg_proc where proname='marquer_rupture')
            then 'présente' else 'ABSENTE' end
union all
select 'produits_en_rupture',
       case when exists (select 1 from pg_proc where proname='produits_en_rupture')
            then 'présente' else 'ABSENTE' end
union all
select 'lever_toutes_ruptures',
       case when exists (select 1 from pg_proc where proname='lever_toutes_ruptures')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE : un plat désactivé DEPUIS LA FICHE PRODUIT ne doit pas
-- apparaître dans les ruptures, et « tout remettre » ne doit pas le rallumer.
--   1. depuis le back-office, désactivez un plat d'hiver ;
--   2. depuis l'app serveur, marquez un autre plat en rupture ;
--   3. select * from produits_en_rupture('<restaurant>');  → UNE seule ligne
--   4. select lever_toutes_ruptures('<restaurant>');       → 1
--   5. le plat d'hiver doit être TOUJOURS désactivé.



-- ###########################################################################
-- PATCH 18/20 : consigne-article-en-attente.sql
-- ###########################################################################

-- ===========================================================================
-- Consigne du convive sur un ajout « en attente de validation »
-- ===========================================================================
-- À jouer dans le SQL Editor de Supabase. Idempotent.
--
-- ── Le trou que ça bouche ──────────────────────────────────────────────────
-- Deux policies encadrent les articles d'une commande :
--   · « items : membres gèrent tant que sélection » autorise le convive à
--     TOUT modifier, mais seulement en `selection` / `pending_confirmation` ;
--   · « items : client complète sa commande en cours »
--     (client-adds-to-open-order.sql) le laisse AJOUTER sur une commande déjà
--     confirmée — en INSERT seulement.
--
-- Entre les deux, rien : un plat ajouté après confirmation part avec
-- `item_status = 'pending'`, le serveur ne l'a pas encore accepté, il n'est
-- donc pas en cuisine — et pourtant le convive ne peut plus lui attacher la
-- moindre consigne. C'est justement le moment où il se souvient de son
-- allergie.
--
-- ── Pourquoi une fonction et pas une policy ────────────────────────────────
-- Une policy UPDATE ne sait pas restreindre les COLONNES : ouvrir l'écriture
-- sur ces lignes laisserait aussi passer `qty`, `unit_price` et `product_id`.
-- `WITH CHECK` ne voit que la nouvelle ligne, jamais l'ancienne : impossible
-- d'exiger « rien d'autre n'a changé ».
--
-- Cette fonction, elle, n'écrit qu'une colonne. C'est le même raisonnement que
-- pour les prix des suppléments : ce que le client demande est relu et borné
-- côté serveur, jamais accepté tel quel.
--
-- `security definer` ne dilue rien : `auth.uid()` lit la requête, pas le rôle
-- d'exécution, donc `is_order_member` répond toujours pour l'APPELANT.
-- ===========================================================================

create or replace function client_consigne_article(p_item uuid, p_note text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_ok boolean;
begin
  select
      is_order_member(o.id)
      and o.status not in ('paid', 'cancelled')
      and (
        -- Commande encore entre les mains du convive.
        o.status in ('selection', 'pending_confirmation')
        -- Ou ajout que le serveur n'a pas encore validé : rien n'est parti.
        or coalesce(to_jsonb(i) ->> 'item_status', 'accepted') = 'pending'
      )
    into v_ok
    from order_items i
    join orders o on o.id = i.order_id
   where i.id = p_item;

  -- `null` = article inexistant. Faux dans les deux cas, et sans détail : on
  -- ne dit pas à un inconnu si un identifiant existe.
  if not coalesce(v_ok, false) then
    return false;
  end if;

  -- LA SEULE COLONNE ÉCRITE. Bornée à 200 caractères comme dans l'interface —
  -- une consigne se lit d'un coup d'œil au passe, et la limite ne doit pas
  -- dépendre du client qui appelle.
  update order_items
     set client_note = nullif(btrim(left(coalesce(p_note, ''), 200)), '')
   where id = p_item;

  return true;
end $$;

revoke all on function client_consigne_article(uuid, text) from public;
grant execute on function client_consigne_article(uuid, text) to anon, authenticated;

comment on function client_consigne_article(uuid, text) is
  'Consigne du convive sur un article : commande modifiable, ou ajout encore en attente de validation.';

-- Le cache de schéma de PostgREST : sans ce réveil, la fonction reste
-- introuvable (PGRST202) plusieurs minutes. L'App Client retombe alors sur
-- l'écriture directe — donc rien ne casse, mais l'ajout en attente ne marche
-- pas encore, et on croit le patch raté.
notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
-- 1) La fonction existe.
select case when exists (
         select 1 from pg_proc
          where proname = 'client_consigne_article'
            and pg_get_function_identity_arguments(oid) = 'uuid, text')
       then 'client_consigne_article : présente'
       else 'client_consigne_article : ABSENTE' end as etat;

-- 2) Le colonne visée existe bien (order-item-client-note.sql).
select case when exists (
         select 1 from information_schema.columns
          where table_name = 'order_items' and column_name = 'client_note')
       then 'order_items.client_note : présente'
       else 'order_items.client_note : ABSENTE — jouez order-item-client-note.sql' end as etat;

-- 3) En conditions réelles : depuis l'App Client, ajouter un plat à une
--    commande DÉJÀ confirmée (il s'affiche « En attente de validation »), puis
--    lui poser une consigne. Elle doit rester après un rafraîchissement —
--    c'est le point : avant ce patch, elle disparaissait sans message.
-- select id, product_name, client_note,
--        coalesce(to_jsonb(order_items) ->> 'item_status', 'accepted') as etat
--   from order_items where order_id = '<uuid de la commande>';



-- ###########################################################################
-- PATCH 19/20 : caisse-hors-ligne.sql
-- ###########################################################################

-- ===========================================================================
-- CAISSE HORS LIGNE — synchronisation avec le cloud
-- ===========================================================================
-- À jouer dans le SQL Editor de Supabase. IDEMPOTENT : relançable sans risque.
--
-- ⚠️ ÉCRIT SANS ÊTRE EXÉCUTÉ. Aucun Postgres n'était disponible lors de la
-- rédaction : ce fichier n'a été ni parsé ni joué. Jouez-le d'abord sur un
-- projet Supabase de TEST, lancez la section « Vérification » en bas, puis
-- seulement ensuite en production.
--
-- ── Ce que ce patch apporte ────────────────────────────────────────────────
--   1. caisse_push()           — la caisse envoie ses ventes, règlements,
--                                sessions, mouvements et journal.
--   2. caisse_pull_config()    — la caisse reçoit la carte, les tables, le
--                                personnel, les happy hours, les postes.
--   3. caisse_pull_commandes() — la caisse reçoit les commandes des convives
--                                (QR, 4G), nées dans le cloud.
--   4. de quoi les rendre sûrs : suivi d'appareil, horodatage `updated_at`,
--      suppression des notifications pendant un rejeu.
--
-- ── Principes ──────────────────────────────────────────────────────────────
--   · La caisse fait autorité pour ce qui se passe en salle (commandes qu'elle
--     a créées, règlements, sessions, journal). Le cloud fait autorité pour la
--     configuration (carte, tables, personnel).
--   · Tout est IDEMPOTENT par identifiant : rejouer un lot ne duplique rien
--     (identifiants UUID générés sur place).
--   · Le statut d'une commande n'AVANCE que (jamais de retour en arrière) et
--     seulement par transitions légales : le trigger `enforce_order_transition`
--     est laissé INTACT (il existe en plusieurs versions, voir l'inventaire).
--   · Un lot ne s'arrête pas sur une erreur : chaque élément réussit ou échoue
--     SEUL, la réponse dit lequel. La caisse réessaie les échecs.
--
-- ── Pourquoi on ne touche pas à enforce_order_transition ───────────────────
-- Ce trigger pose confirmed_at, served_at, paid_at… avec now(). Plutôt que de
-- le redéfinir (et d'écraser sans le savoir une version plus récente), on
-- AVANCE le statut par les transitions légales — ce qui déclenche aussi, comme
-- il se doit, les points de fidélité et la commission — puis on RÉÉCRIT les
-- horodatages réels par un second UPDATE qui ne change pas le statut (le
-- trigger rend alors la main sans rien modifier).
--
-- ── Prérequis (à avoir joués AVANT) ────────────────────────────────────────
--   remises-et-annulations.sql · tva.sql · canaux-de-vente.sql ·
--   paiements-multiples.sql · pourboires.sql · ajouts-a-valider.sql ·
--   caisse-sessions.sql · caisse-pin.sql · stations.sql · happy-hour.sql
-- La section 0 vérifie leur présence et s'arrête avec la liste de ce qui manque.
-- ===========================================================================


-- ---------------------------------------------------------------------------
-- 0. PRÉREQUIS
-- ---------------------------------------------------------------------------
do $$
declare
  v_manque text[] := '{}';
  r record;
begin
  for r in
    select * from (values
      ('order_items', 'remise_montant',  'remises-et-annulations.sql'),
      ('order_items', 'offert',          'remises-et-annulations.sql'),
      ('order_items', 'annule_motif',    'remises-et-annulations.sql'),
      ('order_items', 'tva_taux',        'tva.sql'),
      ('order_items', 'item_status',     'ajouts-a-valider.sql'),
      ('orders',      'remise_montant',  'remises-et-annulations.sql'),
      ('orders',      'remise_motif',    'remises-et-annulations.sql'),
      ('orders',      'canal',           'canaux-de-vente.sql'),
      ('orders',      'frais_livraison', 'canaux-de-vente.sql'),
      ('orders',      'adresse_livraison', 'canaux-de-vente.sql'),
      ('payments',    'pourboire',       'pourboires.sql'),
      ('payments',    'encaisse_par',    'paiements-multiples.sql'),
      ('payments',    'nom_encaisseur',  'paiements-multiples.sql'),
      ('payments',    'note',            'paiements-multiples.sql'),
      ('caisse_sessions', 'numero_z',    'caisse-sessions.sql'),
      ('servers',     'pin_hash',        'caisse-pin.sql'),
      ('stations',    'category_ids',    'stations.sql'),
      ('happy_hours', 'remise_pourcent', 'happy-hour.sql')
    ) as t(tbl, col, patch)
  loop
    if not exists (
      select 1 from information_schema.columns
       where table_schema = 'public' and table_name = r.tbl and column_name = r.col
    ) then
      v_manque := v_manque || format('%s.%s (%s)', r.tbl, r.col, r.patch);
    end if;
  end loop;

  if not exists (select 1 from pg_proc where proname = 'recalculer_total_commande') then
    v_manque := v_manque || 'fonction recalculer_total_commande (remises-et-annulations.sql)';
  end if;
  if not exists (select 1 from pg_proc where proname = 'touch_updated_at') then
    v_manque := v_manque || 'fonction touch_updated_at (schema.sql)';
  end if;

  if cardinality(v_manque) > 0 then
    raise exception 'caisse-hors-ligne.sql : prérequis manquants -> %', array_to_string(v_manque, ' ; ');
  end if;
end $$;


-- ---------------------------------------------------------------------------
-- 1. APPAREILS (les caisses qui synchronisent)
-- ---------------------------------------------------------------------------
create table if not exists caisse_devices (
  id             uuid primary key,                       -- généré sur la caisse
  restaurant_id  uuid not null references restaurants (id) on delete cascade,
  nom            text,
  created_at     timestamptz not null default now(),
  last_seen      timestamptz,
  last_push_ok   timestamptz
);

comment on table caisse_devices is
  'Caisses hors ligne rattachées au restaurant. Sert à savoir qui a créé une commande et quand la caisse a donné signe de vie pour la dernière fois.';

alter table caisse_devices enable row level security;

drop policy if exists "caisse_devices : owner" on caisse_devices;
create policy "caisse_devices : owner" on caisse_devices
  for all using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id));

drop policy if exists "caisse_devices : admin" on caisse_devices;
create policy "caisse_devices : admin" on caisse_devices
  for all using (is_admin()) with check (is_admin());


-- ---------------------------------------------------------------------------
-- 2. COLONNES DE SUIVI
-- ---------------------------------------------------------------------------
-- D'où vient une commande : du cloud (convive sur son téléphone) ou de la caisse.
alter table orders
  add column if not exists origine        text not null default 'cloud',
  add column if not exists device_id      uuid,
  add column if not exists numero_caisse  integer,
  add column if not exists updated_at     timestamptz not null default now();

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'orders_origine_connue') then
    alter table orders
      add constraint orders_origine_connue check (origine in ('cloud', 'caisse'));
  end if;
end $$;

comment on column orders.origine is
  'cloud = passée par le convive depuis son téléphone ; caisse = saisie sur la caisse locale.';
comment on column orders.numero_caisse is
  'Numéro de ticket de la caisse locale (série distincte de order_number, que le cloud attribue).';
comment on column orders.updated_at is
  'Dernier changement de la commande OU de ses lignes / règlements. Curseur de caisse_pull_commandes.';

create index if not exists orders_resto_maj_idx on orders (restaurant_id, updated_at);

-- Le Z figé complet (JSON), en plus des colonnes de totaux existantes.
alter table caisse_sessions
  add column if not exists rapport_fige jsonb;

-- PIN du responsable : `servers.pin_hash` ne couvre que les serveurs, or la
-- clôture Z est réservée au responsable (qui n'a pas de ligne `servers`).
alter table restaurants
  add column if not exists caisse_pin_hash text;

comment on column restaurants.caisse_pin_hash is
  'PIN à 4 chiffres du responsable pour la caisse locale (bcrypt). Attribue les actes, n''ouvre aucun accès.';

-- updated_at de orders : déjà géré par touch_updated_at() pour d'autres tables.
drop trigger if exists orders_touch on orders;
create trigger orders_touch
  before update on orders
  for each row execute function touch_updated_at();

-- Un changement de ligne ou de règlement fait « bouger » la commande, pour que
-- la caisse la retrouve au prochain tirage. On n'écrit PAS la colonne `status` :
-- les triggers « after update of status » (notifications, points) ne se
-- déclenchent donc pas.
create or replace function _toucher_commande()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update orders
     set updated_at = now()
   where id = coalesce(new.order_id, old.order_id);
  return null;
end $$;

drop trigger if exists order_items_touch_commande on order_items;
create trigger order_items_touch_commande
  after insert or update or delete on order_items
  for each row execute function _toucher_commande();

drop trigger if exists payments_touch_commande on payments;
create trigger payments_touch_commande
  after insert or update or delete on payments
  for each row execute function _toucher_commande();


-- ---------------------------------------------------------------------------
-- 3. PAS DE NOTIFICATIONS PENDANT UN REJEU
-- ---------------------------------------------------------------------------
-- Rejouer une vente d'il y a trois heures ne doit réveiller personne. Plutôt
-- que de modifier chaque fonction de notification (il y en a une dizaine, en
-- plusieurs versions), on filtre à la source : tant que `caisse_push` travaille,
-- aucune ligne n'entre dans `notifications` (donc aucun webhook, aucun push).
create or replace function _notifications_pas_pendant_rejeu()
returns trigger
language plpgsql
as $$
begin
  if coalesce(current_setting('guesto.rejeu', true), '') = 'on' then
    return null;  -- la ligne n'est pas insérée
  end if;
  return new;
end $$;

drop trigger if exists notifications_pas_pendant_rejeu on notifications;
create trigger notifications_pas_pendant_rejeu
  before insert on notifications
  for each row execute function _notifications_pas_pendant_rejeu();


-- ---------------------------------------------------------------------------
-- 4. OUTILS INTERNES
-- ---------------------------------------------------------------------------
create or replace function _caisse_rang_statut(p text)
returns integer
language sql
immutable
as $$
  select case p
           when 'selection'            then 0
           when 'pending_confirmation' then 1
           when 'confirmed'            then 2
           when 'preparing'            then 3
           when 'served'               then 4
           when 'paid'                 then 5
           else null                         -- cancelled : hors échelle
         end;
$$;

create or replace function _caisse_ts(j jsonb, k text)
returns timestamptz
language sql
immutable
as $$
  select nullif(j ->> k, '')::timestamptz;
$$;

create or replace function _caisse_num(j jsonb, k text, defaut numeric default 0)
returns numeric
language sql
immutable
as $$
  select coalesce(nullif(j ->> k, '')::numeric, defaut);
$$;


-- ---------------------------------------------------------------------------
-- 5. ENVOI : UNE COMMANDE COMPLÈTE (commande + lignes + règlements)
-- ---------------------------------------------------------------------------
-- Ordre des opérations — il compte :
--   1. la commande est créée au statut `confirmed` (comme caisse_ouvrir_vente) ;
--   2. les lignes, puis les règlements ;
--   3. le total est recalculé AVANT d'avancer le statut, car le passage à `paid`
--      distribue points et commission d'après `total_amount` ;
--   4. le statut avance, étape par étape ;
--   5. les horodatages réels sont réécrits (voir l'en-tête).
create or replace function _caisse_appliquer_commande(
  p_resto  uuid,
  p_device uuid,
  p        jsonb
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  o          jsonb := p -> 'order';
  v_id       uuid  := (o ->> 'id')::uuid;
  v_cur      text;
  v_resto    uuid;
  v_cible    text  := o ->> 'status';
  v_rang_cur integer;
  v_avance   boolean := false;
  v_table    uuid  := (o ->> 'table_id')::uuid;
  it         jsonb;
  pay        jsonb;
  s          text;
  v_chaine   text[] := array['pending_confirmation', 'confirmed', 'preparing', 'served', 'paid'];
begin
  select status::text, restaurant_id into v_cur, v_resto from orders where id = v_id;

  if found and v_resto <> p_resto then
    raise exception 'Commande % : appartient à un autre restaurant.', v_id;
  end if;

  if not found then
    if not exists (select 1 from tables where id = v_table and restaurant_id = p_resto) then
      raise exception 'Table % inconnue de ce restaurant (la carte est-elle synchronisée ?).', v_table;
    end if;

    insert into orders (
      id, restaurant_id, table_id, server_id, status, guest_count,
      canal, remise_montant, remise_motif, frais_livraison, adresse_livraison,
      origine, device_id, numero_caisse, created_at, submitted_at, confirmed_at
    ) values (
      v_id, p_resto, v_table, nullif(o ->> 'server_id', '')::uuid, 'confirmed',
      greatest(coalesce(nullif(o ->> 'guest_count', '')::int, 1), 1),
      coalesce(nullif(o ->> 'canal', ''), 'sur_place'),
      _caisse_num(o, 'remise_montant'),
      nullif(o ->> 'remise_motif', ''),
      _caisse_num(o, 'frais_livraison'),
      nullif(o ->> 'adresse_livraison', ''),
      'caisse', p_device, nullif(o ->> 'numero_caisse', '')::int,
      coalesce(_caisse_ts(o, 'created_at'), now()),
      _caisse_ts(o, 'submitted_at'),
      _caisse_ts(o, 'confirmed_at')
    );
    v_cur := 'confirmed';
  elsif v_cur not in ('paid', 'cancelled') then
    update orders
       set canal             = coalesce(nullif(o ->> 'canal', ''), canal),
           remise_montant    = _caisse_num(o, 'remise_montant', remise_montant),
           remise_motif      = nullif(o ->> 'remise_motif', ''),
           frais_livraison   = _caisse_num(o, 'frais_livraison', frais_livraison),
           adresse_livraison = nullif(o ->> 'adresse_livraison', '')
     where id = v_id;
  end if;

  -- Lignes. Le trigger `flag_late_client_addition` marquerait `pending` toute
  -- ligne insérée par quelqu'un qui n'est pas serveur actif sur une commande
  -- déjà confirmée : on réécrit donc l'état voulu juste après l'insertion.
  for it in select * from jsonb_array_elements(coalesce(p -> 'items', '[]'::jsonb)) loop
    insert into order_items (
      id, order_id, product_id, product_name, unit_price, qty, note,
      remise_montant, offert, item_status, annule_motif, tva_taux, created_at
    ) values (
      (it ->> 'id')::uuid, v_id, nullif(it ->> 'product_id', '')::uuid,
      it ->> 'product_name', _caisse_num(it, 'unit_price'),
      greatest(coalesce(nullif(it ->> 'qty', '')::int, 1), 1),
      nullif(it ->> 'note', ''),
      _caisse_num(it, 'remise_montant'),
      coalesce((it ->> 'offert')::boolean, false),
      coalesce(nullif(it ->> 'item_status', ''), 'accepted'),
      nullif(it ->> 'annule_motif', ''),
      nullif(it ->> 'tva_taux', '')::numeric,
      coalesce(_caisse_ts(it, 'created_at'), now())
    )
    on conflict (id) do update
      set qty            = excluded.qty,
          note           = excluded.note,
          remise_montant = excluded.remise_montant,
          offert         = excluded.offert,
          annule_motif   = excluded.annule_motif;

    update order_items
       set item_status = coalesce(nullif(it ->> 'item_status', ''), 'accepted')
     where id = (it ->> 'id')::uuid;
  end loop;

  -- Règlements : jamais supprimés, seulement passés à `refunded`.
  for pay in select * from jsonb_array_elements(coalesce(p -> 'payments', '[]'::jsonb)) loop
    insert into payments (
      id, order_id, restaurant_id, provider, state, amount, pourboire,
      encaisse_par, nom_encaisseur, note, created_at, settled_at
    ) values (
      (pay ->> 'id')::uuid, v_id, p_resto,
      (pay ->> 'provider')::payment_provider,
      (pay ->> 'state')::payment_state,
      _caisse_num(pay, 'amount'),
      _caisse_num(pay, 'pourboire'),
      nullif(pay ->> 'encaisse_par', '')::uuid,
      nullif(pay ->> 'nom_encaisseur', ''),
      nullif(pay ->> 'note', ''),
      coalesce(_caisse_ts(pay, 'created_at'), now()),
      coalesce(_caisse_ts(pay, 'created_at'), now())
    )
    on conflict (id) do update
      set state = excluded.state,
          note  = excluded.note;
  end loop;

  perform recalculer_total_commande(v_id);

  -- Le statut n'avance que : jamais de retour en arrière, jamais de saut.
  v_rang_cur := _caisse_rang_statut(v_cur);
  if v_cible = 'cancelled' then
    if v_cur not in ('paid', 'cancelled') then
      update orders set status = 'cancelled' where id = v_id;
      v_avance := true;
    end if;
  elsif v_rang_cur is not null and _caisse_rang_statut(v_cible) > v_rang_cur then
    foreach s in array v_chaine loop
      if _caisse_rang_statut(s) > v_rang_cur
         and _caisse_rang_statut(s) <= _caisse_rang_statut(v_cible) then
        update orders set status = s::order_status where id = v_id;
        v_avance := true;
      end if;
    end loop;
  end if;

  -- Heures réelles : même statut, donc le trigger de transition ne fait rien.
  if v_avance then
    update orders
       set submitted_at  = coalesce(_caisse_ts(o, 'submitted_at'),  submitted_at),
           confirmed_at  = coalesce(_caisse_ts(o, 'confirmed_at'),  confirmed_at),
           preparing_at  = coalesce(_caisse_ts(o, 'preparing_at'),  preparing_at),
           served_at     = coalesce(_caisse_ts(o, 'served_at'),     served_at),
           paid_at       = coalesce(_caisse_ts(o, 'paid_at'),       paid_at),
           cancelled_at  = coalesce(_caisse_ts(o, 'cancelled_at'),  cancelled_at)
     where id = v_id;
  end if;

  -- État du paiement : `paid` est posé par le trigger ; sinon on reprend celui
  -- de la caisse (partial / unpaid), sauf si la commande est déjà payée.
  update orders
     set payment_status = case
           when status::text = 'paid' then 'paid'::payment_status
           else coalesce(nullif(o ->> 'payment_status', '')::payment_status, payment_status)
         end
   where id = v_id;
end $$;


-- ---------------------------------------------------------------------------
-- 5 bis. ENVOI : UNE LIGNE DE STOCK
-- ---------------------------------------------------------------------------
-- d = { "table": "ingredients", "row": { ...colonnes locales... }, "supprime"?: true }
-- Liste BLANCHE de tables : rien d'autre n'est écrit par cette porte.
create or replace function _caisse_appliquer_stock(p_resto uuid, d jsonb)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  t   text  := d ->> 'table';
  r   jsonb := d -> 'row';
  v_id uuid := (r ->> 'id')::uuid;
begin
  if coalesce((d ->> 'supprime')::boolean, false) then
    if t = 'recettes' then
      delete from stock_recettes where id = v_id and restaurant_id = p_resto;
      return;
    end if;
    raise exception 'Suppression non permise sur %', t;
  end if;

  if t = 'fournisseurs' then
    insert into stock_fournisseurs (id, restaurant_id, nom, telephone, actif)
    values (v_id, p_resto, r ->> 'nom', nullif(r ->> 'telephone', ''), coalesce((r ->> 'actif')::int, 1) <> 0)
    on conflict (id) do update set nom = excluded.nom, telephone = excluded.telephone, actif = excluded.actif
      where stock_fournisseurs.restaurant_id = p_resto;

  elsif t = 'ingredients' then
    insert into stock_ingredients (id, restaurant_id, nom, unite, stock, seuil, cout_moyen, fournisseur_id, actif)
    values (v_id, p_resto, r ->> 'nom', coalesce(r ->> 'unite', 'pièce'),
            coalesce((r ->> 'stock')::bigint, 0), coalesce((r ->> 'seuil')::bigint, 0),
            coalesce((r ->> 'cout_moyen')::bigint, 0), nullif(r ->> 'fournisseur_id', '')::uuid,
            coalesce((r ->> 'actif')::int, 1) <> 0)
    on conflict (id) do update
      set nom = excluded.nom, unite = excluded.unite, stock = excluded.stock, seuil = excluded.seuil,
          cout_moyen = excluded.cout_moyen, fournisseur_id = excluded.fournisseur_id, actif = excluded.actif
      where stock_ingredients.restaurant_id = p_resto;

  elsif t = 'recettes' then
    insert into stock_recettes (id, restaurant_id, produit_id, ingredient_id, quantite)
    values (v_id, p_resto, (r ->> 'produit_id')::uuid, (r ->> 'ingredient_id')::uuid, (r ->> 'quantite')::bigint)
    on conflict (id) do update set quantite = excluded.quantite
      where stock_recettes.restaurant_id = p_resto;

  elsif t = 'mouvements_stock' then
    insert into stock_mouvements (id, restaurant_id, ingredient_id, type, quantite, cout_unitaire,
                                  reference, note, acteur_nom, created_at)
    values (v_id, p_resto, (r ->> 'ingredient_id')::uuid, r ->> 'type', (r ->> 'quantite')::bigint,
            nullif(r ->> 'cout_unitaire', '')::bigint, nullif(r ->> 'reference', ''),
            nullif(r ->> 'note', ''), nullif(r ->> 'acteur_nom', ''),
            coalesce(nullif(r ->> 'cree_le', '')::timestamptz, now()))
    on conflict (id) do nothing;   -- un mouvement ne se réécrit jamais

  elsif t = 'achats' then
    insert into stock_achats (id, restaurant_id, fournisseur_id, reference, total, acteur_nom, created_at)
    values (v_id, p_resto, nullif(r ->> 'fournisseur_id', '')::uuid, nullif(r ->> 'reference', ''),
            coalesce((r ->> 'total')::bigint, 0), nullif(r ->> 'acteur_nom', ''),
            coalesce(nullif(r ->> 'cree_le', '')::timestamptz, now()))
    on conflict (id) do update set total = excluded.total
      where stock_achats.restaurant_id = p_resto;

  elsif t = 'achat_lignes' then
    insert into stock_achat_lignes (id, restaurant_id, achat_id, ingredient_id, quantite, cout_unitaire)
    values (v_id, p_resto, (r ->> 'achat_id')::uuid, (r ->> 'ingredient_id')::uuid,
            (r ->> 'quantite')::bigint, (r ->> 'cout_unitaire')::bigint)
    on conflict (id) do nothing;

  else
    raise exception 'Table de stock inconnue : %', t;
  end if;
end $$;

revoke all on function _caisse_appliquer_stock(uuid, jsonb) from public;


-- ---------------------------------------------------------------------------
-- 6. ENVOI : LE LOT
-- ---------------------------------------------------------------------------
-- p_items : [{ "type": "session"|"commande"|"mouvement"|"operation",
--              "id": "<uuid>", "data": { ... } }, ...]
-- Renvoie [{ "id", "type", "ok", "message"? }, ...] dans le MÊME ordre.
create or replace function caisse_push(
  p_device     uuid,
  p_restaurant uuid,
  p_items      jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_item   jsonb;
  v_type   text;
  d        jsonb;
  v_res    jsonb := '[]'::jsonb;
  v_ok     boolean;
  v_nom    text;
begin
  if not (is_owner_of(p_restaurant) or is_admin()) then
    raise exception 'Caisse non autorisée pour ce restaurant.';
  end if;

  -- L'appareil appartient à CE restaurant, et à lui seul.
  insert into caisse_devices (id, restaurant_id, last_seen)
  values (p_device, p_restaurant, now())
  on conflict (id) do update set last_seen = now()
    where caisse_devices.restaurant_id = p_restaurant;
  if not exists (select 1 from caisse_devices where id = p_device and restaurant_id = p_restaurant) then
    raise exception 'Cet appareil est rattaché à un autre restaurant.';
  end if;

  -- Rejeu : aucune notification, aucun push (voir section 3). `true` = local à
  -- la transaction.
  perform set_config('guesto.rejeu', 'on', true);

  for v_item in select * from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) loop
    v_type := v_item ->> 'type';
    d      := v_item -> 'data';
    v_ok   := true;
    v_nom  := null;

    begin
      if v_type = 'session' then
        insert into caisse_sessions (
          id, restaurant_id, numero_z, ouverte_le, ouverte_par, fond_initial,
          fermee_le, fermee_par, especes_comptees, total_ventes, total_especes,
          total_autres, nb_commandes, ventilation_tva, note, rapport_fige
        ) values (
          (v_item ->> 'id')::uuid, p_restaurant,
          nullif(d ->> 'numero_z', '')::int,
          _caisse_ts(d, 'ouverte_le'),
          nullif(d ->> 'ouverte_par', '')::uuid,
          _caisse_num(d, 'fond_initial'),
          _caisse_ts(d, 'fermee_le'),
          nullif(d ->> 'fermee_par', '')::uuid,
          nullif(d ->> 'especes_comptees', '')::numeric,
          nullif(d #>> '{rapport,total_ventes}', '')::numeric,
          nullif(d #>> '{rapport,total_especes}', '')::numeric,
          nullif(d #>> '{rapport,total_autres}', '')::numeric,
          nullif(d #>> '{rapport,nb_commandes}', '')::int,
          d #> '{rapport,ventilation_tva}',
          nullif(d ->> 'note', ''),
          d -> 'rapport'
        )
        on conflict (id) do update
          set numero_z         = excluded.numero_z,
              fermee_le        = excluded.fermee_le,
              fermee_par       = excluded.fermee_par,
              especes_comptees = excluded.especes_comptees,
              total_ventes     = excluded.total_ventes,
              total_especes    = excluded.total_especes,
              total_autres     = excluded.total_autres,
              nb_commandes     = excluded.nb_commandes,
              ventilation_tva  = excluded.ventilation_tva,
              note             = excluded.note,
              rapport_fige     = excluded.rapport_fige
          -- Un Z déjà clôturé dans le cloud ne se réécrit jamais.
          where caisse_sessions.fermee_le is null
            and caisse_sessions.restaurant_id = p_restaurant;

      elsif v_type = 'commande' then
        perform _caisse_appliquer_commande(p_restaurant, p_device, d);

      elsif v_type = 'mouvement' then
        insert into caisse_mouvements (id, session_id, sens, montant, motif, created_at)
        values (
          (v_item ->> 'id')::uuid, (d ->> 'session_id')::uuid, d ->> 'sens',
          _caisse_num(d, 'montant'), d ->> 'motif',
          coalesce(_caisse_ts(d, 'created_at'), now())
        )
        on conflict (id) do nothing;

      elsif v_type = 'operation' then
        insert into caisse_operations (
          id, restaurant_id, session_id, type, server_id, nom_affiche,
          order_id, montant, motif, created_at
        ) values (
          (v_item ->> 'id')::uuid, p_restaurant,
          nullif(d ->> 'session_id', '')::uuid, d ->> 'type',
          nullif(d ->> 'server_id', '')::uuid, d ->> 'nom_affiche',
          nullif(d ->> 'order_id', '')::uuid,
          nullif(d ->> 'montant', '')::numeric, nullif(d ->> 'motif', ''),
          coalesce(_caisse_ts(d, 'created_at'), now())
        )
        on conflict (id) do nothing;

      elsif v_type = 'remboursement' then
        insert into caisse_remboursements (
          id, restaurant_id, order_id, montant, moyen, motif,
          acteur_id, nom_acteur, session_id, created_at
        ) values (
          (v_item ->> 'id')::uuid, p_restaurant, (d ->> 'commande_id')::uuid,
          _caisse_num(d, 'montant'), d ->> 'moyen', d ->> 'motif',
          nullif(d ->> 'acteur_id', '')::uuid, nullif(d ->> 'nom_acteur', ''),
          nullif(d ->> 'session_id', '')::uuid,
          coalesce(_caisse_ts(d, 'created_at'), now())
        )
        on conflict (id) do nothing;
        -- Première réception seulement : on ne reprend les points qu'une fois.
        if found then
          perform _caisse_reprendre_points((d ->> 'commande_id')::uuid, _caisse_num(d, 'montant'), (v_item ->> 'id')::uuid);
        end if;

      elsif v_type = 'produit' then
        -- Disponibilité d'un produit (rupture à la main ou par le stock).
        update products
           set is_available = coalesce((d ->> 'disponible')::boolean, is_available)
         where id = (v_item ->> 'id')::uuid
           and restaurant_id = p_restaurant;

      elsif v_type = 'stock' then
        perform _caisse_appliquer_stock(p_restaurant, d);

      else
        raise exception 'Type d''élément inconnu : %', v_type;
      end if;

    exception when others then
      v_ok  := false;
      v_nom := sqlerrm;
    end;

    v_res := v_res || jsonb_build_object(
      'id', v_item ->> 'id',
      'type', v_type,
      'ok', v_ok,
      'message', v_nom
    );
  end loop;

  update caisse_devices set last_push_ok = now() where id = p_device;
  return v_res;
end $$;


-- ---------------------------------------------------------------------------
-- 7. RÉCEPTION : LA CONFIGURATION (instantané complet)
-- ---------------------------------------------------------------------------
-- La carte d'un restaurant tient en quelques centaines de lignes : on envoie un
-- INSTANTANÉ COMPLET plutôt qu'un flux incrémental. Pas de curseur à tenir, pas
-- de suppressions à rattraper (une ligne absente de l'instantané n'existe plus).
-- `version` est une empreinte : la caisse ne réécrit rien si elle n'a pas changé.
--
-- Montants et pourcentages en TEXTE ('12.500') : aucun double en route.
create or replace function caisse_pull_config(p_restaurant uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v jsonb;
begin
  if not (is_owner_of(p_restaurant) or is_admin()) then
    raise exception 'Réservé au responsable du restaurant.';
  end if;

  v := jsonb_build_object(
    'restaurant', (
      select jsonb_build_object(
        'id', r.id,
        'nom', r.name,
        'tva_taux_defaut', coalesce(to_jsonb(r) ->> 'tva_taux_defaut', '19'),
        'frais_livraison_defaut', coalesce(to_jsonb(r) ->> 'frais_livraison_defaut', '0'),
        'fuseau', coalesce(to_jsonb(r) ->> 'fuseau', 'Africa/Tunis'),
        'sans_confirmation_serveur', coalesce((to_jsonb(r) ->> 'skip_server_confirmation')::boolean, false),
        'sans_preparation', coalesce((to_jsonb(r) ->> 'skip_preparing_step')::boolean, false),
        'sans_prete', coalesce((to_jsonb(r) ->> 'skip_ready_step')::boolean, false)
      )
      from restaurants r where r.id = p_restaurant
    ),

    'tables', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', x.id, 'label', x.label, 'places', x.seats,
               'actif', x.is_active, 'ordre', x.n) order by x.n), '[]'::jsonb)
        from (select t.*, row_number() over (order by t.label) as n
                from tables t where t.restaurant_id = p_restaurant) x
    ),

    'categories', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', c.id, 'nom', c.name, 'ordre', c.sort_order, 'actif', c.is_active)
               order by c.sort_order, c.name), '[]'::jsonb)
        from categories c where c.restaurant_id = p_restaurant
    ),

    'products', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', p.id,
               'categorie_id', p.category_id,
               'nom', p.name,
               'prix', p.price::text,
               'prix_promo', to_jsonb(p) ->> 'promo_price',
               'taux_tva', to_jsonb(p) ->> 'tva_taux',
               'disponible', p.is_available,
               'ordre', p.sort_order) order by p.sort_order, p.name), '[]'::jsonb)
        from products p where p.restaurant_id = p_restaurant
    ),

    'happy_hours', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', h.id, 'nom', h.nom,
               'jours', array_to_string(h.jours, ','),
               'debut', h.debut::text, 'fin', h.fin::text,
               'pourcent', h.remise_pourcent::text,
               'categories', array_to_string(h.category_ids, ','),
               'actif', h.actif)), '[]'::jsonb)
        from happy_hours h where h.restaurant_id = p_restaurant
    ),

    'stations', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', s.id, 'nom', s.name, 'genre', s.kind,
               'categories', array_to_string(s.category_ids, ','),
               'actif', s.is_active, 'ordre', s.sort_order) order by s.sort_order), '[]'::jsonb)
        from stations s where s.restaurant_id = p_restaurant
    ),

    -- Le personnel qui se connecte par PIN : le responsable + les serveurs
    -- actifs. Le hash est un bcrypt, comparé SUR la caisse.
    'personnel', (
      select coalesce(jsonb_agg(x.j), '[]'::jsonb)
        from (
          select jsonb_build_object(
                   'id', r.owner_id,
                   'nom', coalesce(pr.full_name, 'Responsable'),
                   'role', 'owner',
                   'pin_hash', r.caisse_pin_hash,
                   'actif', true) as j
            from restaurants r
            left join profiles pr on pr.id = r.owner_id
           where r.id = p_restaurant
          union all
          select jsonb_build_object(
                   'id', sv.id,
                   'nom', coalesce(pr.full_name, 'Serveur'),
                   'role', 'serveur',
                   'pin_hash', sv.pin_hash,
                   'actif', true)
            from servers sv
            join server_restaurant_links l on l.server_id = sv.id and l.status = 'active'
            left join profiles pr on pr.id = sv.id
           where l.restaurant_id = p_restaurant
        ) x
    )
  );

  return v || jsonb_build_object('version', md5(v::text));
end $$;


-- ---------------------------------------------------------------------------
-- 8. RÉCEPTION : LES COMMANDES DES CONVIVES (nées dans le cloud)
-- ---------------------------------------------------------------------------
-- Curseur = `orders.updated_at`, tenu par la caisse. Comparaison INCLUSIVE
-- (>=) : sur une page pleine, des lignes de même horodatage ne sont pas
-- perdues ; la caisse applique chaque commande de façon idempotente.
-- Les commandes encore en `selection` (le convive n'a pas envoyé) ne sortent pas.
create or replace function caisse_pull_commandes(
  p_restaurant uuid,
  p_depuis     timestamptz default null,
  p_limite     integer     default 200
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v jsonb;
begin
  if not (is_owner_of(p_restaurant) or is_admin()) then
    raise exception 'Réservé au responsable du restaurant.';
  end if;

  with sel as (
    select o.*
      from orders o
     where o.restaurant_id = p_restaurant
       and o.origine = 'cloud'
       and o.status::text <> 'selection'
       and (p_depuis is null or o.updated_at >= p_depuis)
     order by o.updated_at, o.id
     limit greatest(least(coalesce(p_limite, 200), 500), 1)
  )
  select jsonb_build_object(
           'commandes', coalesce(jsonb_agg(jsonb_build_object(
             'order', jsonb_build_object(
               'id', sel.id, 'table_id', sel.table_id, 'server_id', sel.server_id,
               'status', sel.status::text, 'payment_status', sel.payment_status::text,
               'guest_count', sel.guest_count, 'canal', sel.canal,
               'remise_montant', sel.remise_montant::text, 'remise_motif', sel.remise_motif,
               'frais_livraison', sel.frais_livraison::text,
               'adresse_livraison', sel.adresse_livraison,
               'order_number', sel.order_number,
               'created_at', sel.created_at, 'submitted_at', sel.submitted_at,
               'confirmed_at', sel.confirmed_at, 'preparing_at', sel.preparing_at,
               'served_at', sel.served_at, 'paid_at', sel.paid_at,
               'cancelled_at', sel.cancelled_at,
               'maj', sel.updated_at),
             'items', (
               select coalesce(jsonb_agg(jsonb_build_object(
                        'id', i.id, 'product_id', i.product_id, 'product_name', i.product_name,
                        'unit_price', i.unit_price::text, 'qty', i.qty, 'note', i.note,
                        'remise_montant', i.remise_montant::text, 'offert', i.offert,
                        'item_status', i.item_status, 'annule_motif', i.annule_motif,
                        'tva_taux', i.tva_taux::text, 'created_at', i.created_at,
                        'convive', op.display_name) order by i.created_at, i.id), '[]'::jsonb)
                 from order_items i
                 left join order_participants op on op.id = i.participant_id
                where i.order_id = sel.id),
             'payments', (
               select coalesce(jsonb_agg(jsonb_build_object(
                        'id', pm.id, 'provider', pm.provider::text, 'state', pm.state::text,
                        'amount', pm.amount::text, 'pourboire', pm.pourboire::text,
                        'encaisse_par', pm.encaisse_par, 'nom_encaisseur', pm.nom_encaisseur,
                        'note', pm.note, 'created_at', pm.created_at) order by pm.created_at, pm.id), '[]'::jsonb)
                 from payments pm where pm.order_id = sel.id)
           ) order by sel.updated_at, sel.id), '[]'::jsonb),
           'curseur', (select max(updated_at) from sel)
         )
    into v
    from sel;

  return v;
end $$;


-- ---------------------------------------------------------------------------
-- 9. PIN DU RESPONSABLE
-- ---------------------------------------------------------------------------
create or replace function definir_pin_proprietaire(p_restaurant uuid, p_pin text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if not is_owner_of(p_restaurant) then
    raise exception 'Réservé au responsable du restaurant.';
  end if;
  if p_pin !~ '^[0-9]{4}$' then
    raise exception 'Le code doit contenir exactement quatre chiffres.';
  end if;
  if exists (
    select 1
      from servers s
      join server_restaurant_links l on l.server_id = s.id and l.status = 'active'
     where l.restaurant_id = p_restaurant
       and s.pin_hash is not null
       and s.pin_hash = crypt(p_pin, s.pin_hash)
  ) then
    raise exception 'Ce code est déjà utilisé par un autre membre de l''équipe.';
  end if;

  update restaurants
     set caisse_pin_hash = crypt(p_pin, gen_salt('bf'))
   where id = p_restaurant;
  return true;
end $$;


-- ---------------------------------------------------------------------------
-- 9 bis. REMBOURSEMENTS ET STOCK (copie de ce que la caisse tient localement)
-- ---------------------------------------------------------------------------
-- Une note PAYÉE ne se modifie jamais : on la rembourse. La caisse envoie le
-- remboursement, le cloud le garde et reprend les points de fidélité au prorata.
create table if not exists caisse_remboursements (
  id             uuid primary key,                      -- généré sur la caisse
  restaurant_id  uuid not null references restaurants (id) on delete cascade,
  order_id       uuid not null references orders (id),
  montant        numeric(10,3) not null check (montant > 0),
  moyen          text not null,
  motif          text not null,
  acteur_id      uuid,
  nom_acteur     text,
  session_id     uuid,
  created_at     timestamptz not null default now()
);

create index if not exists caisse_remboursements_order_idx on caisse_remboursements (order_id);

alter table caisse_remboursements enable row level security;
drop policy if exists "remboursements : owner" on caisse_remboursements;
create policy "remboursements : owner" on caisse_remboursements
  for all using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id));
drop policy if exists "remboursements : admin" on caisse_remboursements;
create policy "remboursements : admin" on caisse_remboursements
  for all using (is_admin()) with check (is_admin());

-- Stock : quantités en MILLIÈMES d'unité (1,250 kg = 1250), coûts en MILLIMES
-- par unité entière. Entiers partout : aucun arrondi entre la caisse et le cloud.
-- Pas de clés étrangères entre ces tables : la caisse les envoie dans un ordre
-- qui respecte les dépendances, mais un rejeu ne doit jamais bloquer.
create table if not exists stock_fournisseurs (
  id uuid primary key, restaurant_id uuid not null references restaurants (id) on delete cascade,
  nom text not null, telephone text, actif boolean not null default true
);
create table if not exists stock_ingredients (
  id uuid primary key, restaurant_id uuid not null references restaurants (id) on delete cascade,
  nom text not null, unite text not null default 'pièce',
  stock bigint not null default 0, seuil bigint not null default 0,
  cout_moyen bigint not null default 0, fournisseur_id uuid, actif boolean not null default true
);
create table if not exists stock_recettes (
  id uuid primary key, restaurant_id uuid not null references restaurants (id) on delete cascade,
  produit_id uuid not null, ingredient_id uuid not null, quantite bigint not null check (quantite > 0)
);
create table if not exists stock_mouvements (
  id uuid primary key, restaurant_id uuid not null references restaurants (id) on delete cascade,
  ingredient_id uuid not null, type text not null, quantite bigint not null,
  cout_unitaire bigint, reference text, note text, acteur_nom text, created_at timestamptz not null default now()
);
create table if not exists stock_achats (
  id uuid primary key, restaurant_id uuid not null references restaurants (id) on delete cascade,
  fournisseur_id uuid, reference text, total bigint not null default 0, acteur_nom text,
  created_at timestamptz not null default now()
);
create table if not exists stock_achat_lignes (
  id uuid primary key, restaurant_id uuid not null references restaurants (id) on delete cascade,
  achat_id uuid not null, ingredient_id uuid not null, quantite bigint not null, cout_unitaire bigint not null
);

do $$
declare t text;
begin
  foreach t in array array['stock_fournisseurs','stock_ingredients','stock_recettes',
                           'stock_mouvements','stock_achats','stock_achat_lignes']
  loop
    execute format('alter table %I enable row level security', t);
    execute format('drop policy if exists "%s : owner" on %I', t, t);
    execute format('create policy "%s : owner" on %I for all using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id))', t, t);
    execute format('drop policy if exists "%s : admin" on %I', t, t);
    execute format('create policy "%s : admin" on %I for all using (is_admin()) with check (is_admin())', t, t);
  end loop;
end $$;

-- Reprise des points de fidélité sur un remboursement : chaque crédit de points
-- de la commande est repris au PRORATA de ce qui est remboursé, et la
-- commission de la plateforme est corrigée de la même façon. Ce sont des lignes
-- NÉGATIVES dans le registre (jamais une suppression) : l'historique reste lisible.
create or replace function _caisse_reprendre_points(p_order uuid, p_montant numeric, p_ref uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_total numeric;
  r record;
begin
  select total_amount into v_total from orders where id = p_order;
  if v_total is null or v_total <= 0 then
    return;
  end if;

  for r in
    select profile_id, restaurant_id, sum(points) as pts
      from points_transactions
     where order_id = p_order and type = 'earned' and label not like 'Reprise%'
     group by profile_id, restaurant_id
  loop
    if round(r.pts * least(p_montant / v_total, 1)) <> 0 then
      insert into points_transactions (profile_id, restaurant_id, order_id, type, points, label)
      values (r.profile_id, r.restaurant_id, p_order, 'earned',
              -round(r.pts * least(p_montant / v_total, 1))::int,
              'Reprise — remboursement ' || left(p_ref::text, 8));
    end if;
  end loop;

  insert into platform_revenues (restaurant_id, order_id, kind, amount)
  select restaurant_id, order_id, 'commission', -round(sum(amount) * least(p_montant / v_total, 1), 3)
    from platform_revenues
   where order_id = p_order and kind = 'commission' and amount > 0
   group by restaurant_id, order_id
  having sum(amount) > 0;
end $$;

revoke all on function _caisse_reprendre_points(uuid, numeric, uuid) from public;


-- ---------------------------------------------------------------------------
-- 10. DROITS
-- ---------------------------------------------------------------------------
revoke all on function caisse_push(uuid, uuid, jsonb)                  from public;
revoke all on function caisse_pull_config(uuid)                        from public;
revoke all on function caisse_pull_commandes(uuid, timestamptz, integer) from public;
revoke all on function definir_pin_proprietaire(uuid, text)            from public;
revoke all on function _caisse_appliquer_commande(uuid, uuid, jsonb)   from public;

grant execute on function caisse_push(uuid, uuid, jsonb)                  to authenticated;
grant execute on function caisse_pull_config(uuid)                        to authenticated;
grant execute on function caisse_pull_commandes(uuid, timestamptz, integer) to authenticated;
grant execute on function definir_pin_proprietaire(uuid, text)            to authenticated;

notify pgrst, 'reload schema';


-- ===========================================================================
-- VÉRIFICATION — à lancer après le patch. Tout doit afficher `true`.
-- ===========================================================================
select 'caisse_push'                  as objet, exists (select 1 from pg_proc where proname = 'caisse_push') as present
union all select 'caisse_pull_config',          exists (select 1 from pg_proc where proname = 'caisse_pull_config')
union all select 'caisse_pull_commandes',       exists (select 1 from pg_proc where proname = 'caisse_pull_commandes')
union all select 'definir_pin_proprietaire',    exists (select 1 from pg_proc where proname = 'definir_pin_proprietaire')
union all select 'table caisse_devices',        to_regclass('public.caisse_devices') is not null
union all select 'orders.origine',              exists (select 1 from information_schema.columns where table_name = 'orders' and column_name = 'origine')
union all select 'orders.updated_at',           exists (select 1 from information_schema.columns where table_name = 'orders' and column_name = 'updated_at')
union all select 'trigger notifications (rejeu)', exists (select 1 from pg_trigger where tgname = 'notifications_pas_pendant_rejeu')
union all select 'trigger orders_touch',        exists (select 1 from pg_trigger where tgname = 'orders_touch')
union all select 'table caisse_remboursements', to_regclass('public.caisse_remboursements') is not null
union all select 'tables de stock (6)', (select count(*) from information_schema.tables where table_schema = 'public' and table_name like 'stock\_%') = 6
union all select 'restaurants.caisse_pin_hash', exists (select 1 from information_schema.columns where table_name = 'restaurants' and column_name = 'caisse_pin_hash');

-- Contrôles de cohérence avec l'état de PRODUCTION (à lire, pas à corriger ici) :
-- 1. La version de enforce_order_transition autorise-t-elle served -> cancelled ?
select 'enforce_order_transition : served -> cancelled autorisé' as controle,
       prosrc ilike '%''served''%then new.status in (''paid'', ''cancelled'')%' as resultat
  from pg_proc where proname = 'enforce_order_transition';

-- 2. refresh_order_total passe-t-il par recalculer_total_commande (remises, frais) ?
select 'refresh_order_total : version avec remises' as controle,
       prosrc ilike '%recalculer_total_commande%' as resultat
  from pg_proc where proname = 'refresh_order_total';



-- ###########################################################################
-- PATCH 20/20 : decisions-tunisie.sql
-- ###########################################################################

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

