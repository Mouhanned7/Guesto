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
