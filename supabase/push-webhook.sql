-- ============================================================
-- Guesto — Déclencher le push à chaque notification (sans passer par l'UI)
-- ------------------------------------------------------------
-- Équivalent SQL du « Database Webhook » du dashboard Supabase : à chaque
-- ligne insérée dans `notifications`, on appelle l'Edge Function
-- `push-notification`, qui envoie le push OneSignal.
--
-- Avantage sur l'interface : versionné dans Git, rejouable à l'identique sur
-- un autre projet, et indépendant de l'emplacement du menu dans le dashboard.
--
-- ⚠️ PRÉREQUIS : l'Edge Function `push-notification` doit être déployée AVANT
--    (étape 4.3), sinon l'appel part dans le vide.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- `pg_net` effectue des appels HTTP depuis Postgres, de façon ASYNCHRONE :
-- l'insertion de la notification n'attend jamais la réponse de OneSignal.
create extension if not exists pg_net with schema extensions;

create or replace function push_notification_webhook()
returns trigger
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  -- URL de l'Edge Function du projet.
  v_url text := 'https://jrbirsjowuktpvaympgr.supabase.co/functions/v1/push-notification';
  -- Clé PUBLIQUE du projet (identique à NEXT_PUBLIC_SUPABASE_ANON_KEY, déjà
  -- présente dans le code des apps). Ce n'est pas un secret.
  v_anon_key text := 'sb_publishable_nV2j7YAz9TW1qhSrmDFqVg_PNR2FZFH';
begin
  -- Rien à envoyer sans destinataire.
  if new.profile_id is null then
    return new;
  end if;

  -- Même forme de charge utile qu'un webhook Supabase : la fonction lit
  -- `payload.record`, on garde donc exactement cette structure.
  --
  -- L'en-tête `Authorization` porte la clé PUBLIQUE (publishable/anon) du
  -- projet — celle qui est déjà exposée dans les apps, donc aucun secret ici.
  -- Elle rend l'appel valide même si l'option « Verify JWT » reste activée
  -- sur l'Edge Function : plus besoin de chercher ce réglage dans le
  -- dashboard.
  perform net.http_post(
    url     := v_url,
    headers := jsonb_build_object(
      'Content-Type',  'application/json',
      'Authorization', 'Bearer ' || v_anon_key,
      'apikey',        v_anon_key
    ),
    body    := jsonb_build_object(
      'type',   'INSERT',
      'table',  'notifications',
      'record', to_jsonb(new)
    )
  );

  return new;
exception when others then
  -- Un push qui échoue ne doit JAMAIS empêcher l'enregistrement de la
  -- notification : elle reste consultable dans l'app.
  raise warning 'Push non envoyé : %', sqlerrm;
  return new;
end $$;

drop trigger if exists notifications_push on notifications;
create trigger notifications_push
  after insert on notifications
  for each row execute function push_notification_webhook();

-- ------------------------------------------------------------
-- Vérification
-- ------------------------------------------------------------
-- 1. Remplacer l'uuid par celui d'un profil abonné (OneSignal →
--    Audience → Subscriptions → colonne External ID) :
--
--    insert into notifications (profile_id, kind, title, body)
--    values ('COLLER-UUID-ICI', 'system', 'Test Guesto', 'Le push fonctionne 🎉');
--
-- 2. Suivre les appels HTTP sortants (les plus récents en premier) :
--
--    select id, status_code, content, created
--      from net._http_response
--     order by created desc
--     limit 5;
--
--    status_code 200 → OneSignal a accepté l'envoi.
--    status_code 401 → « Verify JWT » est resté activé sur l'Edge Function.
