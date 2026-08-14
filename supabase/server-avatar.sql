-- ============================================================
-- Guesto — Photo de profil des serveurs
-- ------------------------------------------------------------
-- Un serveur apparaît partout : plan de salle du back-office, journal des
-- commandes, équipe, avis clients, son propre CV public. Sans photo, tous ces
-- écrans affichaient le même avatar générique — impossible de distinguer deux
-- serveurs d'un coup d'œil en plein service.
--
-- Le selfie de vérification d'identité est DÉJÀ pris, déjà contrôlé par
-- l'équipe Guesto, et c'est bien le visage de la personne : il devient sa
-- photo par défaut. Le serveur peut ensuite la remplacer depuis son
-- application, et l'équipe Guesto depuis le superadmin.
--
-- ⚠️ Le selfie ne remplace JAMAIS une photo déjà choisie : la règle
-- ci-dessous ne remplit `avatar_url` que s'il est vide.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- ---------------------------------------------------------------------------
-- 1. Le selfie devient la photo par défaut
-- ---------------------------------------------------------------------------
-- SECURITY DEFINER : l'écriture dans `profiles` doit passer outre la RLS
-- (« profil : mise à jour de soi ») — au moment de la vérification, c'est le
-- superadmin qui écrit, pas le serveur.
create or replace function sync_server_avatar()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if coalesce(new.selfie_url, '') = '' then
    return new;
  end if;

  update profiles
     set avatar_url = new.selfie_url
   where id = new.id
     -- Uniquement si la personne n'a pas déjà SA photo : un serveur qui a
     -- choisi son portrait ne doit pas le voir écrasé à chaque passage du
     -- superadmin sur sa fiche.
     and coalesce(avatar_url, '') = '';

  return new;
end $$;

drop trigger if exists servers_sync_avatar on servers;
create trigger servers_sync_avatar
  after insert or update of selfie_url on servers
  for each row execute function sync_server_avatar();

-- ---------------------------------------------------------------------------
-- 2. Rattrapage des serveurs déjà vérifiés
-- ---------------------------------------------------------------------------
-- Le trigger ne se déclenche qu'aux écritures futures : les comptes existants
-- resteraient sans photo alors que leur selfie est en base.
update profiles p
   set avatar_url = s.selfie_url
  from servers s
 where s.id = p.id
   and coalesce(s.selfie_url, '') <> ''
   and coalesce(p.avatar_url, '') = '';

-- ---------------------------------------------------------------------------
-- 3. L'équipe Guesto peut changer la photo d'un serveur
-- ---------------------------------------------------------------------------
-- La policy « profil : mise à jour de soi » limite l'écriture à `id = auth.uid()` :
-- le superadmin ne pouvait modifier aucun profil, même pour corriger une photo
-- illisible.
drop policy if exists "profils : admin met à jour" on profiles;
create policy "profils : admin met à jour" on profiles for update
  using (is_admin()) with check (is_admin());

-- Vérification :
--   select p.full_name, p.avatar_url, s.selfie_url
--     from servers s join profiles p on p.id = s.id;
