-- ============================================================
-- Guesto — Push sur les MESSAGES du chat client ↔ serveur
-- ------------------------------------------------------------
-- Chaque message inséré dans `chat_messages` devient une notification (puis
-- un push OneSignal via l'Edge Function `push-notification`) :
--
--   • message du CLIENT → le serveur du fil ; si le fil n'a pas encore de
--     serveur, les serveurs en charge de la table (assignation vide = toute
--     la salle), et à défaut de table, tous les serveurs actifs du restaurant ;
--   • réponse du SERVEUR → le client du fil.
--
-- SECURITY DEFINER : l'écriture passe outre la RLS de `notifications`.
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- `notifications.kind` est un enum fermé (schema.sql : order / invitation /
-- tip / rating / system) : sans cette valeur, le trigger échouerait avec
-- « invalid input value for enum notif_kind » — et ferait échouer l'ENVOI du
-- message lui-même. (Sans danger dans le même Run : la valeur n'est utilisée
-- qu'à l'exécution du trigger, pas à la création de la fonction.)
alter type notif_kind add value if not exists 'message';

create or replace function notify_chat_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  t       chat_threads%rowtype;
  v_label text;
  v_body  text;
begin
  select * into t from chat_threads where id = new.thread_id;
  if t.id is null then return new; end if;

  v_label := coalesce((select label from tables where id = t.table_id), '');
  -- Aperçu du message, borné pour rester lisible dans la bannière du push.
  v_body  := left(new.body, 120) || case when length(new.body) > 120 then '…' else '' end;

  if t.server_id is not null and new.sender_id = t.server_id then
    -- Réponse du serveur → client du fil.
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
    -- Message du client → serveur(s) concerné(s).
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
             t.table_id is null                      -- chat de réservation : toute l'équipe
             or v_label = 'En ligne'                 -- table virtuelle : toute l'équipe
             or l.assigned_tables is null
             or cardinality(l.assigned_tables) = 0   -- aucune restriction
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
