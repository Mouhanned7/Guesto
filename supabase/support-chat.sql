-- ============================================================
-- Guesto — Chat interne RESTAURANT ↔ ÉQUIPE GUESTO (superadmin)
-- ------------------------------------------------------------
-- Un fil de discussion par restaurant, pour remplacer les allers-retours par
-- e-mail : demande de changement d'identité, question d'abonnement, incident…
--
--   • l'OWNER écrit et lit le fil de SON restaurant (back-office → Contact) ;
--   • l'ÉQUIPE GUESTO lit et répond sur tous les fils (superadmin → Messages).
--
-- Les messages deviennent des notifications (donc des push OneSignal) via le
-- trigger en fin de fichier — même mécanique que le chat client ↔ serveur.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

create table if not exists support_messages (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references restaurants (id) on delete cascade,
  sender_id      uuid references profiles (id) on delete set null,
  -- Rôle FIGÉ à l'écriture : le fil reste lisible même si un compte change de
  -- rôle ou disparaît.
  sender_role    text not null check (sender_role in ('owner', 'admin')),
  body           text not null check (length(trim(body)) > 0),
  created_at     timestamptz not null default now(),
  read_at        timestamptz
);

create index if not exists idx_support_messages_restaurant
  on support_messages (restaurant_id, created_at desc);

alter table support_messages enable row level security;

-- ---------------------------------------------------------------------------
-- Policies : l'owner sur SON restaurant, l'équipe Guesto partout.
-- `is_owner_of()` et `is_admin()` viennent de schema.sql / backoffice.sql.
-- ---------------------------------------------------------------------------
drop policy if exists "support : owner lit son fil" on support_messages;
create policy "support : owner lit son fil" on support_messages for select
  using (is_owner_of(restaurant_id) or is_admin());

drop policy if exists "support : owner écrit sur son fil" on support_messages;
create policy "support : owner écrit sur son fil" on support_messages for insert
  with check (
    sender_id = auth.uid()
    and (
      (sender_role = 'owner' and is_owner_of(restaurant_id))
      or (sender_role = 'admin' and is_admin())
    )
  );

-- Marquage « lu » : chacun peut marquer les messages de son fil.
drop policy if exists "support : marquage lu" on support_messages;
create policy "support : marquage lu" on support_messages for update
  using (is_owner_of(restaurant_id) or is_admin())
  with check (is_owner_of(restaurant_id) or is_admin());

-- ---------------------------------------------------------------------------
-- Notifications : chaque message prévient l'autre partie.
-- `notif_kind` doit accepter 'message' (cf. chat-message-notifications.sql).
-- ---------------------------------------------------------------------------
alter type notif_kind add value if not exists 'message';

create or replace function notify_support_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_name  text;
  v_owner uuid;
  v_body  text;
begin
  select name, owner_id into v_name, v_owner
    from restaurants where id = new.restaurant_id;
  v_body := left(new.body, 120) || case when length(new.body) > 120 then '…' else '' end;

  if new.sender_role = 'owner' then
    -- Owner → toute l'équipe Guesto (profils admin).
    insert into notifications (profile_id, kind, title, body, meta)
    select p.id, 'message',
           'Message de ' || coalesce(v_name, 'un restaurant'),
           v_body,
           jsonb_build_object('restaurant_id', new.restaurant_id::text, 'audience', 'admin')
      from profiles p
     where p.role = 'admin' and p.id <> coalesce(new.sender_id, '00000000-0000-0000-0000-000000000000'::uuid);
  else
    -- Équipe Guesto → owner du restaurant.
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

drop trigger if exists support_messages_notify on support_messages;
create trigger support_messages_notify
  after insert on support_messages
  for each row execute function notify_support_message();

-- Realtime : les deux écrans se mettent à jour sans rechargement.
do $$ begin
  alter publication supabase_realtime add table support_messages;
exception when duplicate_object then
  raise notice 'support_messages déjà publiée en Realtime — ignoré.';
end $$;
