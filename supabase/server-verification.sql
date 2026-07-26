-- ============================================================
-- Guesto — Vérification d'identité des serveurs par l'équipe Guesto
-- ------------------------------------------------------------
-- Parcours : le serveur crée son compte (infos + mot de passe) dans l'App
-- Serveur, photographie sa CIN (recto + verso) et prend un selfie, puis
-- l'ÉQUIPE GUESTO (superadmin) approuve ou refuse. Le code SRV-XXXX n'est
-- communiqué qu'une fois l'identité vérifiée.
--
-- `servers.id_card_url` existait déjà (recto). On ajoute le verso et le selfie
-- pour que le superadmin puisse réellement contrôler l'identité, plus la date
-- de soumission (tri de la file d'attente).
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

alter table servers add column if not exists id_card_back_url text;
alter table servers add column if not exists selfie_url       text;
alter table servers add column if not exists submitted_at     timestamptz;

-- Le serveur doit pouvoir compléter sa propre fiche (documents) tant qu'il
-- n'est pas vérifié. La décision (verification_status) reste réservée à
-- l'équipe Guesto : voir le trigger ci-dessous.
do $$ begin
  create policy "servers : je complète ma fiche" on servers for update
    using (id = auth.uid()) with check (id = auth.uid());
exception when duplicate_object then
  raise notice 'Policy "servers : je complète ma fiche" déjà présente — ignoré.';
end $$;

-- Garde-fou : un serveur ne peut PAS s'auto-vérifier. Seuls l'équipe Guesto
-- (is_admin) ou le service_role changent verification_status.
create or replace function guard_server_verification()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.verification_status is distinct from old.verification_status
     and not is_admin()
     and auth.role() <> 'service_role' then
    raise exception 'Seule l''équipe Guesto peut vérifier une identité.';
  end if;
  return new;
end $$;

drop trigger if exists servers_guard_verification on servers;
create trigger servers_guard_verification
  before update on servers
  for each row execute function guard_server_verification();

-- Notification au serveur dès que l'équipe Guesto tranche (l'App Serveur la
-- reçoit en temps réel : `notifications` est déjà publiée en Realtime).
create or replace function notify_server_verification()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.verification_status is distinct from old.verification_status
     and new.verification_status in ('verified', 'rejected') then
    insert into notifications (profile_id, kind, title, body)
    values (
      new.id,
      'system',
      case when new.verification_status = 'verified'
           then 'Identité vérifiée ✔' else 'Vérification refusée' end,
      case when new.verification_status = 'verified'
           then 'Votre code serveur ' || coalesce(new.unique_server_id, '')
                || ' est actif — communiquez-le au restaurant qui vous recrute.'
           else 'Vos documents n''ont pas pu être validés. Reprenez les photos et renvoyez votre demande.' end
    );
  end if;
  return new;
end $$;

drop trigger if exists servers_notify_verification on servers;
create trigger servers_notify_verification
  after update on servers
  for each row execute function notify_server_verification();
