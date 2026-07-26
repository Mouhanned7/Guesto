-- ============================================================
-- Guesto — Tester l'envoi d'un push
-- ------------------------------------------------------------
-- `notifications.profile_id` référence `profiles(id)` : on ne peut pas y
-- mettre n'importe quel identifiant. Il faut l'uuid d'un PROFIL RÉEL, qui est
-- aussi celui déclaré à OneSignal comme `External ID`.
--
-- ⚠️ Ne pas confondre, dans OneSignal → Audience → Subscriptions :
--      • Subscription ID → identifiant de l'APPAREIL   (à ne pas utiliser)
--      • External ID     → uuid du profil Supabase     (✅ c'est celui-ci)
--
-- À exécuter dans Supabase : SQL Editor.
-- ============================================================

-- ============================================================
--  ⚡ TEST RAPIDE — collez ici l'External ID relevé dans OneSignal
-- ============================================================
-- (OneSignal → Audience → Subscriptions → faire défiler à droite →
--  colonne « External ID ». C'est déjà l'uuid du profil Supabase :
--  rien d'autre à configurer dans l'application.)
--
-- Remplacez la valeur ci-dessous, puis exécutez CE BLOC seul.

do $$
declare
  v_external_id uuid := 'afa5645c-c1e9-4f25-bb9b-17f569e73355';
begin
  -- Garde-fou : un External ID absent de `profiles` viole la clé étrangère
  -- (message « violates foreign key constraint »). On le dit clairement.
  if not exists (select 1 from profiles where id = v_external_id) then
    raise exception
      'External ID % absent de `profiles` — avez-vous copié le « Subscription ID » (identifiant de l''appareil) au lieu de l''« External ID » ?',
      v_external_id;
  end if;

  insert into notifications (profile_id, kind, title, body)
  values (v_external_id, 'system', 'Test Guesto', 'Le push fonctionne 🎉');

  raise notice 'Notification insérée pour %. Vérifiez le résultat avec la requête 3.', v_external_id;
end $$;

-- ------------------------------------------------------------
-- 1. Quels profils existent ? (le plus récent en premier)
-- ------------------------------------------------------------
select id as profile_id, role, full_name, email, created_at
  from profiles
 order by created_at desc
 limit 20;

-- Repérez la ligne correspondant au compte utilisé dans le navigateur, et
-- comparez son `profile_id` avec l'External ID affiché par OneSignal : les
-- deux doivent être IDENTIQUES. Sinon, l'appareil n'est pas rattaché
-- (rechargez la page de l'app pour relancer le rattachement).

-- ------------------------------------------------------------
-- 2. Variantes de ciblage (DÉSACTIVÉES par défaut)
-- ------------------------------------------------------------
-- ⚠️ Ces envois visent un profil qui n'est PAS forcément abonné aux
-- notifications : ils produisent alors « All included players are not
-- subscribed », et donc des lignes `delivre = false` qui font croire à tort
-- que le push est cassé. Utilisez plutôt le bloc ⚡ en haut du fichier.
--
-- Décommentez seulement en connaissance de cause.

-- Dernier profil créé :
-- insert into notifications (profile_id, kind, title, body)
-- select id, 'system', 'Test Guesto', 'Le push fonctionne 🎉'
--   from profiles order by created_at desc limit 1;

-- Compte précis, par e-mail :
-- insert into notifications (profile_id, kind, title, body)
-- select id, 'system', 'Test Guesto', 'Le push fonctionne 🎉'
--   from profiles where email = 'vous@exemple.com';

-- ------------------------------------------------------------
-- 3. L'appel HTTP est-il parti ? Qu'a répondu OneSignal ?
-- ------------------------------------------------------------
-- Vue LISIBLE : la colonne `content` est tronquée à l'écran, on éclate donc
-- le JSON en colonnes. `sent` reflète une vraie délivrance (OneSignal répond
-- 200 même quand personne n'est abonné — voir `reason`).
select id,
       status_code                        as http,
       content::jsonb ->> 'v'             as version,
       content::jsonb ->> 'sent'          as delivre,
       content::jsonb ->> 'scheme'        as schema_cle,
       content::jsonb ->> 'reason'        as raison,
       content::jsonb ->> 'onesignal'     as reponse_onesignal,
       created
  from net._http_response
 where content is not null
 order by created desc
 limit 5;

-- Variante brute (si le JSON n'est pas analysable) :
-- select id, status_code, content, created
--   from net._http_response order by created desc limit 5;

--  200 → OneSignal a accepté l'envoi ✅
--
--  404 {"code":"NOT_FOUND","message":"Requested function was not found"}
--      → le trigger marche (l'appel est parti !) mais l'Edge Function
--        `push-notification` N'EST PAS DÉPLOYÉE. Faites l'étape 4.3 :
--        Dashboard → Edge Functions → Deploy a new function → Via Editor,
--        nom EXACT `push-notification`, coller
--        functions/push-notification/index.ts, décocher « Verify JWT ».
--
--  401 → la fonction existe mais « Verify JWT » est resté activé : le trigger
--        n'envoie pas de jeton utilisateur. Redéployez sans cette option.
--
--  400 → aucun abonné ne porte cet External ID : ouvrez l'app, acceptez les
--        notifications, vérifiez l'External ID dans OneSignal, puis relancez
--        le bloc ⚡.
--
--  aucune ligne → le trigger n'est pas posé : exécutez push-webhook.sql
--
-- ------------------------------------------------------------
-- Comment lire la colonne `reponse_onesignal`
-- ------------------------------------------------------------
--  {"id":"6ab7ed89-…","external_id":null}
--      → ✅ DÉLIVRÉ. Un `id` non vide = la notification a été créée et
--        envoyée. (`external_id: null` est normal : OneSignal ne renvoie pas
--        l'alias utilisé, ce n'est PAS une erreur.)
--
--  {"id":"","errors":["All included players are not subscribed"]}
--      → ❌ Personne n'est abonné derrière cet External ID. L'appel a réussi
--        (HTTP 200) mais aucun appareil n'a été touché : ouvrez l'app,
--        acceptez les notifications, et vérifiez que l'External ID de
--        OneSignal correspond bien au `profile_id` ciblé.
