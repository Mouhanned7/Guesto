-- ============================================================
-- Guesto — CHAT CLIENT ↔ DIRECTION (back-office)
-- ------------------------------------------------------------
-- Depuis le PROFIL DU RESTAURANT (app client → « Écrire au restaurant »),
-- le convive ouvre un fil avec la DIRECTION. Distinct du chat de salle :
-- une réclamation, une demande de réservation ou un remerciement n'ont pas
-- à passer sous les yeux de l'équipe en service.
--
-- Un seul axe nouveau : `chat_threads.audience`.
--   · 'server' (défaut) → le fil historique, lu par le serveur de la table ;
--   · 'owner'           → le fil avec la direction, invisible pour l'équipe.
--
-- L'owner avait DÉJÀ accès à tous les fils de son restaurant (is_owner_of
-- dans chaque policy) : rien à ouvrir de ce côté. Ce qu'il faut, c'est
-- FERMER l'accès des serveurs aux fils 'owner'.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- PRÉREQUIS : chat-server-visibility.sql (fonction can_serve_thread).
-- ============================================================

alter table chat_threads
  add column if not exists audience text not null default 'server'
  check (audience in ('server', 'owner'));

comment on column chat_threads.audience is
  'Interlocuteur du client : ''server'' = le serveur en salle, ''owner'' = la direction (back-office, depuis le profil du restaurant).';

create index if not exists idx_chat_threads_audience
  on chat_threads (restaurant_id, audience, created_at desc);

-- ---------------------------------------------------------------------------
-- 1. Fils — la branche « équipe de salle » est bornée à audience = 'server'
-- ---------------------------------------------------------------------------
drop policy if exists "threads : participants lisent" on chat_threads;
create policy "threads : participants lisent" on chat_threads for select
  using (
    client_id = auth.uid()
    or is_owner_of(restaurant_id)
    or (audience = 'server' and can_serve_thread(server_id, restaurant_id, table_id))
  );

drop policy if exists "threads : attribution serveur" on chat_threads;
create policy "threads : attribution serveur" on chat_threads for update
  using (
    is_owner_of(restaurant_id)
    or (audience = 'server' and can_serve_thread(server_id, restaurant_id, table_id))
  )
  with check (
    server_id = auth.uid()
    or is_owner_of(restaurant_id)
  );

-- ---------------------------------------------------------------------------
-- 2. Messages — même règle, en lecture comme en écriture
-- ---------------------------------------------------------------------------
drop policy if exists "messages : participants lisent" on chat_messages;
create policy "messages : participants lisent" on chat_messages for select
  using (
    exists (
      select 1 from chat_threads t
       where t.id = thread_id
         and (
           t.client_id = auth.uid()
           or is_owner_of(t.restaurant_id)
           or (t.audience = 'server' and can_serve_thread(t.server_id, t.restaurant_id, t.table_id))
         )
    )
  );

drop policy if exists "messages : participants écrivent" on chat_messages;
create policy "messages : participants écrivent" on chat_messages for insert
  with check (
    sender_id = auth.uid()
    and exists (
      select 1 from chat_threads t
       where t.id = thread_id
         and (
           t.client_id = auth.uid()
           or is_owner_of(t.restaurant_id)
           or (t.audience = 'server' and can_serve_thread(t.server_id, t.restaurant_id, t.table_id))
         )
    )
  );

drop policy if exists "messages : marquage lu" on chat_messages;
create policy "messages : marquage lu" on chat_messages for update
  using (
    exists (
      select 1 from chat_threads t
       where t.id = thread_id
         and (
           t.client_id = auth.uid()
           or is_owner_of(t.restaurant_id)
           or (t.audience = 'server' and can_serve_thread(t.server_id, t.restaurant_id, t.table_id))
         )
    )
  )
  with check (true);

-- ---------------------------------------------------------------------------
-- 3. Notifications — un fil 'owner' ne réveille JAMAIS l'équipe de salle
-- ---------------------------------------------------------------------------
create or replace function notify_chat_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  t       chat_threads%rowtype;
  v_label text;
  v_body  text;
  v_owner uuid;
begin
  select * into t from chat_threads where id = new.thread_id;
  if t.id is null then return new; end if;

  v_label := coalesce((select label from tables where id = t.table_id), '');
  -- Aperçu du message, borné pour rester lisible dans la bannière du push.
  v_body  := left(new.body, 120) || case when length(new.body) > 120 then '…' else '' end;

  -- ----- Fil avec la DIRECTION : owner ↔ client, personne d'autre -----
  if t.audience = 'owner' then
    select owner_id into v_owner from restaurants where id = t.restaurant_id;
    if new.sender_id = t.client_id then
      if v_owner is not null and v_owner <> new.sender_id then
        insert into notifications (profile_id, kind, title, body, meta)
        values (
          v_owner, 'message',
          'Message d''un client',
          v_body,
          jsonb_build_object('thread_id', t.id::text, 'audience', 'owner')
        );
      end if;
    elsif t.client_id is not null and t.client_id <> new.sender_id then
      insert into notifications (profile_id, kind, title, body, meta)
      values (
        t.client_id, 'message',
        'Réponse du restaurant',
        v_body,
        jsonb_build_object('thread_id', t.id::text, 'audience', 'client')
      );
    end if;
    return new;
  end if;

  -- ----- Fil de SALLE (comportement d'origine) -----
  if t.server_id is not null and new.sender_id = t.server_id then
    if t.client_id is not null then
      insert into notifications (profile_id, kind, title, body, meta)
      values (
        t.client_id, 'message',
        'Réponse de votre serveur',
        v_body,
        jsonb_build_object('thread_id', t.id::text, 'audience', 'client')
      );
    end if;
  else
    insert into notifications (profile_id, kind, title, body, meta)
    select s.sid, 'message',
           'Nouveau message' || case when v_label = '' then '' else ' · Table ' || v_label end,
           v_body,
           jsonb_build_object('thread_id', t.id::text, 'table_id', t.table_id::text)
      from (
        select t.server_id as sid where t.server_id is not null
        union
        select l.server_id
          from server_restaurant_links l
         where t.server_id is null
           and l.restaurant_id = t.restaurant_id
           and l.status = 'active'
           and (
             t.table_id is null
             or v_label = 'En ligne'
             or l.assigned_tables is null
             or cardinality(l.assigned_tables) = 0
             or t.table_id = any (l.assigned_tables)
           )
      ) s
     where s.sid is not null and s.sid <> new.sender_id;
  end if;

  return new;
end $$;

drop trigger if exists chat_messages_notify on chat_messages;
create trigger chat_messages_notify
  after insert on chat_messages
  for each row execute function notify_chat_message();

-- ============================================================
-- Vérification
-- ============================================================
--   select column_name from information_schema.columns
--    where table_name = 'chat_threads' and column_name = 'audience';
--   -- attendu : 1 ligne
--
--   select audience, count(*) from chat_threads group by audience;
--   -- attendu : les fils existants sont tous en 'server'
--
--   -- connecté en SERVEUR : un fil 'owner' ne doit pas être visible
--   select count(*) from chat_threads where audience = 'owner';
--   -- attendu : 0
-- ============================================================
