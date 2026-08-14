-- =============================================================================
--  Guesto — LE SERVEUR VOIT LES MESSAGES DU CLIENT (tous les cas)
-- =============================================================================
--  SYMPTÔME : le client écrit depuis son téléphone, le serveur ne reçoit rien
--  — ou reçoit la notification sans jamais trouver le message dans son app.
--
--  CAUSE : la lecture d'un fil est ouverte au serveur NOMMÉ dessus. Or un fil
--  naît souvent sans destinataire (`server_id is null`), et le trigger de
--  notification est SECURITY DEFINER : il contourne la RLS et prévient toute
--  l'équipe. D'où l'alerte sans le message.
--
--  `chat-unassigned-threads.sql` avait ouvert le cas « fil sans serveur MAIS
--  avec une table ». Il reste un trou : un fil SANS TABLE (chat de
--  réservation, menu partagé « En ligne », table non résolue au moment du
--  scan) n'est visible par PERSONNE, alors que le trigger notifie déjà toute
--  l'équipe dans ce cas précis.
--
--  CORRECTIF : un serveur ACTIF du restaurant voit et peut répondre aux fils
--  non attribués de son restaurant — avec table (s'il en a la charge) comme
--  sans table.
--
--  Prérequis : assigned-tables.sql (is_server_of_table) et le schéma de base
--  (is_owner_of, is_active_server_of). Idempotent — rejouable sans risque.
--  À exécuter dans Supabase : SQL Editor → coller → Run.
-- =============================================================================

-- Un fil est-il « à prendre » par le serveur connecté ?
--
--   fil attribué  → seul le serveur nommé, comme avant ;
--   fil libre     → le serveur en charge de la table, ou n'importe quel
--                   serveur actif du restaurant si le fil n'a pas de table.
create or replace function can_serve_thread(
  p_server uuid,
  p_restaurant uuid,
  p_table uuid
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select case
    when p_server is not null then p_server = auth.uid()
    when p_table is not null then is_server_of_table(p_table)
    else is_active_server_of(p_restaurant)
  end;
$$;

grant execute on function can_serve_thread(uuid, uuid, uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 1. Fils
-- ---------------------------------------------------------------------------
drop policy if exists "threads : participants lisent" on chat_threads;
create policy "threads : participants lisent" on chat_threads for select
  using (
    client_id = auth.uid()
    or is_owner_of(restaurant_id)
    or can_serve_thread(server_id, restaurant_id, table_id)
  );

-- Le serveur qui répond se déclare responsable du fil ; le client et l'owner
-- peuvent (ré)attribuer. Sans cela, un fil libre le resterait indéfiniment.
drop policy if exists "threads : attribution serveur" on chat_threads;
create policy "threads : attribution serveur" on chat_threads for update
  using (
    is_owner_of(restaurant_id)
    or can_serve_thread(server_id, restaurant_id, table_id)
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
           or can_serve_thread(t.server_id, t.restaurant_id, t.table_id)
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
           or can_serve_thread(t.server_id, t.restaurant_id, t.table_id)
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
           or can_serve_thread(t.server_id, t.restaurant_id, t.table_id)
         )
    )
  )
  with check (true);

-- ---------------------------------------------------------------------------
-- 3. Attribution du fil dès sa création
-- ---------------------------------------------------------------------------
--  `assigned_server()` exigeait que la table figure NOMMÉMENT dans
--  `assigned_tables`. Or un serveur qui couvre toute la salle a une liste
--  VIDE — cas le plus fréquent, et le seul dans un petit restaurant. La
--  fonction ne renvoyait donc personne, et tous les fils naissaient orphelins.
create or replace function assigned_server(p_table uuid)
returns jsonb
language sql
security definer
set search_path = public
stable
as $$
  select jsonb_build_object('id', p.id, 'name', p.full_name, 'avatar', p.avatar_url)
  from server_restaurant_links l
  join tables t   on t.id = p_table
  join profiles p on p.id = l.server_id
  where l.restaurant_id = t.restaurant_id
    and l.status = 'active'
    and (
      l.assigned_tables is null
      or cardinality(l.assigned_tables) = 0   -- couvre toute la salle
      or p_table = any (l.assigned_tables)
    )
  -- Une assignation explicite prime sur « toute la salle ».
  order by (p_table = any (coalesce(l.assigned_tables, '{}'::uuid[]))) desc,
           l.started_at desc nulls last
  limit 1;
$$;

grant execute on function assigned_server(uuid) to anon, authenticated;

-- =============================================================================
--  Diagnostic — à lancer si un message reste invisible
-- =============================================================================
--  1. Les fils et leur destinataire :
--       select t.id, tb.label as table, t.server_id, t.created_at
--         from chat_threads t
--         left join tables tb on tb.id = t.table_id
--        order by t.created_at desc limit 20;
--
--  2. Ce que voit LE SERVEUR connecté (à exécuter depuis son app, ou avec son
--     jeton) — doit renvoyer les fils libres de ses tables :
--       select id, table_id, server_id from chat_threads;
--
--  3. L'équipe est-elle bien active ? Un lien `pending` ne reçoit rien :
--       select server_id, status, assigned_tables
--         from server_restaurant_links where restaurant_id = '<uuid>';
-- =============================================================================
