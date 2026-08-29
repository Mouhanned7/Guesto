-- ============================================================
-- Guesto — Chat interne SERVEUR ↔ ÉQUIPE GUESTO (superadmin)
-- ------------------------------------------------------------
-- Étend `support_messages` (support-chat.sql, PRÉREQUIS) : un fil vise
-- désormais SOIT un restaurant (owner ↔ Guesto, inchangé), SOIT un serveur
-- (nouveau). Le serveur écrit depuis son app (profil → « Contacter Guesto »),
-- l'équipe Guesto répond depuis /superadmin/messages.
--
-- Pourquoi PAS chat_threads : un fil y exige un restaurant_id, or la demande
-- type d'un serveur au support arrive AVANT tout lien actif (vérification
-- d'identité refusée, pas encore embauché) — et le trigger de chat notifierait
-- toute l'équipe du restaurant.
--
-- Rappel du schéma : servers.id = profiles.id = auth.uid() pour un serveur
-- connecté, d'où `server_id = auth.uid()` dans les policies.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- 1. Le fil devient polymorphe : restaurant OU serveur, exactement un des deux.
alter table support_messages alter column restaurant_id drop not null;

alter table support_messages
  add column if not exists server_id uuid references servers (id) on delete cascade;

alter table support_messages drop constraint if exists support_messages_sender_role_check;
alter table support_messages add constraint support_messages_sender_role_check
  check (sender_role in ('owner', 'admin', 'server'));

alter table support_messages drop constraint if exists support_messages_target_check;
alter table support_messages add constraint support_messages_target_check
  check (num_nonnulls(restaurant_id, server_id) = 1);

create index if not exists idx_support_messages_server
  on support_messages (server_id, created_at desc);

-- ---------------------------------------------------------------------------
-- 2. Policies réécrites : les anciennes s'appuyaient sur is_owner_of(NULL)
--    pour un fil serveur — qui retourne NULL, donc refus silencieux partout.
-- ---------------------------------------------------------------------------
drop policy if exists "support : owner lit son fil" on support_messages;
drop policy if exists "support : lecture du fil" on support_messages;
create policy "support : lecture du fil" on support_messages for select
  using (
    is_admin()
    or (restaurant_id is not null and is_owner_of(restaurant_id))
    or (server_id is not null and server_id = auth.uid())
  );

drop policy if exists "support : owner écrit sur son fil" on support_messages;
drop policy if exists "support : écriture sur son fil" on support_messages;
create policy "support : écriture sur son fil" on support_messages for insert
  with check (
    sender_id = auth.uid()
    and (
      (sender_role = 'admin' and is_admin())
      or (sender_role = 'owner' and restaurant_id is not null and is_owner_of(restaurant_id))
      or (sender_role = 'server' and server_id = auth.uid())
    )
  );

drop policy if exists "support : marquage lu" on support_messages;
create policy "support : marquage lu" on support_messages for update
  using (
    is_admin()
    or (restaurant_id is not null and is_owner_of(restaurant_id))
    or (server_id is not null and server_id = auth.uid())
  )
  with check (
    is_admin()
    or (restaurant_id is not null and is_owner_of(restaurant_id))
    or (server_id is not null and server_id = auth.uid())
  );

-- ---------------------------------------------------------------------------
-- 3. Notifications : les fils serveur préviennent l'autre partie, comme les
--    fils restaurant. Le TITRE est un contrat (son + bannière côté apps).
-- ---------------------------------------------------------------------------
create or replace function notify_support_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_name  text;
  v_owner uuid;
  v_body  text;
begin
  v_body := left(new.body, 120) || case when length(new.body) > 120 then '…' else '' end;

  if new.server_id is not null then
    -- ----- Fil SERVEUR ↔ Guesto -----
    if new.sender_role = 'server' then
      select full_name into v_name from profiles where id = new.server_id;
      insert into notifications (profile_id, kind, title, body, meta)
      select p.id, 'message',
             'Message du serveur ' || coalesce(nullif(trim(v_name), ''), 'inconnu'),
             v_body,
             jsonb_build_object('server_id', new.server_id::text, 'audience', 'admin')
        from profiles p
       where p.role = 'admin'
         and p.id <> coalesce(new.sender_id, '00000000-0000-0000-0000-000000000000'::uuid);
    else
      -- Équipe Guesto → le serveur.
      insert into notifications (profile_id, kind, title, body, meta)
      values (
        new.server_id, 'message',
        'Message de l''équipe Guesto',
        v_body,
        jsonb_build_object('server_id', new.server_id::text, 'audience', 'server')
      );
    end if;
    return new;
  end if;

  -- ----- Fil RESTAURANT ↔ Guesto (comportement d'origine) -----
  select name, owner_id into v_name, v_owner
    from restaurants where id = new.restaurant_id;

  if new.sender_role = 'owner' then
    insert into notifications (profile_id, kind, title, body, meta)
    select p.id, 'message',
           'Message de ' || coalesce(v_name, 'un restaurant'),
           v_body,
           jsonb_build_object('restaurant_id', new.restaurant_id::text, 'audience', 'admin')
      from profiles p
     where p.role = 'admin' and p.id <> coalesce(new.sender_id, '00000000-0000-0000-0000-000000000000'::uuid);
  else
    if v_owner is not null then
      insert into notifications (profile_id, kind, title, body, meta)
      values (
        v_owner, 'message',
        'Message de l''équipe Guesto',
        v_body,
        jsonb_build_object('restaurant_id', new.restaurant_id::text, 'audience', 'owner')
      );
    end if;
  end if;

  return new;
end $$;

-- Le trigger existe déjà (support-chat.sql) et pointe sur la fonction — le
-- `create or replace` ci-dessus suffit ; on le (re)pose par sécurité.
drop trigger if exists support_messages_notify on support_messages;
create trigger support_messages_notify
  after insert on support_messages
  for each row execute function notify_support_message();

-- ============================================================
-- Vérification
-- ============================================================
--   select column_name, is_nullable from information_schema.columns
--    where table_name = 'support_messages'
--      and column_name in ('restaurant_id', 'server_id');
--   -- attendu : restaurant_id YES, server_id YES
--
--   select polname from pg_policies where tablename = 'support_messages';
--   -- attendu : « lecture du fil », « écriture sur son fil », « marquage lu »
--
--   -- connecté en serveur (app Flutter) :
--   --   insert into support_messages (server_id, sender_id, sender_role, body)
--   --   values (auth.uid(), auth.uid(), 'server', 'test');  → accepté
--   -- et une notification 'message' apparaît pour chaque profil admin.
-- ============================================================
