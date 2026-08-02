-- ============================================================
-- Guesto — Le serveur VOIT les messages des tables dont il a la charge
-- ------------------------------------------------------------
-- SYMPTÔME : le client écrit, le serveur reçoit bien la notification… mais le
-- message n'apparaît nulle part dans son app.
--
-- CAUSE : un fil est créé SANS `server_id` dès qu'aucun serveur n'est encore
-- attribué à la table. Or les policies d'origine n'ouvrent la lecture qu'au
-- serveur NOMMÉ sur le fil (`server_id = auth.uid()`). Le trigger de
-- notification, lui, est SECURITY DEFINER : il contourne la RLS et prévient
-- les serveurs de la table — d'où la notification sans le message.
--
-- CORRECTIF : un serveur en charge de la table (`is_server_of_table`, défini
-- par assigned-tables.sql) peut lire ET répondre aux fils NON ATTRIBUÉS de
-- cette table, puis se les attribuer.
--
-- Prérequis : supabase/assigned-tables.sql (fonction is_server_of_table).
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- ---------------------------------------------------------------------------
-- 1. Fils : lecture élargie au serveur en charge de la table
-- ---------------------------------------------------------------------------
drop policy if exists "threads : participants lisent" on chat_threads;
create policy "threads : participants lisent" on chat_threads for select
  using (
    client_id = auth.uid()
    or server_id = auth.uid()
    or is_owner_of(restaurant_id)
    -- Fil pas encore attribué : le serveur de la table doit pouvoir le traiter.
    or (server_id is null and table_id is not null and is_server_of_table(table_id))
  );

-- Attribution du fil : le serveur qui répond se déclare responsable, et le
-- client/owner peuvent (ré)assigner. Sans cela, le fil resterait orphelin.
drop policy if exists "threads : attribution serveur" on chat_threads;
create policy "threads : attribution serveur" on chat_threads for update
  using (
    server_id = auth.uid()
    or is_owner_of(restaurant_id)
    or (server_id is null and table_id is not null and is_server_of_table(table_id))
  )
  with check (
    server_id = auth.uid()
    or is_owner_of(restaurant_id)
  );

-- ---------------------------------------------------------------------------
-- 2. Messages : même règle, en lecture comme en écriture
-- ---------------------------------------------------------------------------
drop policy if exists "messages : participants lisent" on chat_messages;
create policy "messages : participants lisent" on chat_messages for select
  using (
    exists (
      select 1 from chat_threads t
       where t.id = thread_id
         and (
           t.client_id = auth.uid()
           or t.server_id = auth.uid()
           or is_owner_of(t.restaurant_id)
           or (t.server_id is null and t.table_id is not null and is_server_of_table(t.table_id))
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
           or t.server_id = auth.uid()
           or is_owner_of(t.restaurant_id)
           or (t.server_id is null and t.table_id is not null and is_server_of_table(t.table_id))
         )
    )
  );

-- Marquage « lu » : chaque participant peut marquer les messages de son fil.
drop policy if exists "messages : marquage lu" on chat_messages;
create policy "messages : marquage lu" on chat_messages for update
  using (
    exists (
      select 1 from chat_threads t
       where t.id = thread_id
         and (
           t.client_id = auth.uid()
           or t.server_id = auth.uid()
           or is_owner_of(t.restaurant_id)
           or (t.server_id is null and t.table_id is not null and is_server_of_table(t.table_id))
         )
    )
  )
  with check (true);

-- ---------------------------------------------------------------------------
-- 3. Rattrapage : attribuer les fils orphelins déjà créés
-- ---------------------------------------------------------------------------
-- Un seul serveur en charge de la table → il devient le destinataire. Si
-- plusieurs se partagent la table, on laisse `null` : la policy ci-dessus les
-- rend tous capables de voir et de répondre, le premier à répondre l'emporte.
update chat_threads t
   set server_id = sub.server_id
  from (
    select l.server_id, tb.id as table_id
      from server_restaurant_links l
      join tables tb on tb.restaurant_id = l.restaurant_id
     where l.status = 'active'
       and (
         l.assigned_tables is null
         or cardinality(l.assigned_tables) = 0
         or tb.id = any (l.assigned_tables)
       )
     group by l.server_id, tb.id
  ) sub
 where t.server_id is null
   and t.table_id = sub.table_id
   and (select count(*) from server_restaurant_links l2
         join tables tb2 on tb2.restaurant_id = l2.restaurant_id
        where l2.status = 'active'
          and tb2.id = t.table_id
          and (l2.assigned_tables is null
               or cardinality(l2.assigned_tables) = 0
               or tb2.id = any (l2.assigned_tables))) = 1;

-- Vérification :
--   select id, table_id, server_id from chat_threads order by created_at desc;
