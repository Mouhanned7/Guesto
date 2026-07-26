-- ============================================================
-- Guesto — Pourquoi je ne reçois AUCUNE notification ?
-- ------------------------------------------------------------
-- Le test manuel (push-test.sql) fonctionne, mais un vrai scénario de
-- commande ne déclenche rien ? Alors le problème n'est PAS le push : c'est
-- qu'aucune ligne n'est écrite dans `notifications`.
--
-- La chaîne complète est :
--
--   changement de statut d'une commande
--        └─► TRIGGER SQL  ──► ligne dans `notifications`
--                                   └─► TRIGGER push ──► Edge Function ──► 📱
--
-- Ce script vérifie chaque maillon, dans l'ordre.
-- À exécuter dans Supabase : SQL Editor.
-- ============================================================

-- ------------------------------------------------------------
-- 1. Les triggers sont-ils tous installés ?
-- ------------------------------------------------------------
select
  expected.name as trigger_attendu,
  expected.role,
  case when t.tgname is null then '❌ MANQUANT' else '✅ présent' end as etat,
  expected.fichier_a_executer
from (values
  ('orders_notify_lifecycle', 'Nouvelle commande → serveurs ; confirmée → owner', 'order-notifications.sql'),
  ('orders_notify_client',    'États de commande → CLIENT',                       'client-order-notifications.sql'),
  ('payments_notify_request', 'Demande d''encaissement → serveur',                 'payment-notifications.sql'),
  ('notifications_push',      'notifications → Edge Function (push)',             'push-webhook.sql')
) as expected(name, role, fichier_a_executer)
left join pg_trigger t
       on t.tgname = expected.name and not t.tgisinternal;

-- ⚠️ Toute ligne « ❌ MANQUANT » = exécutez le fichier indiqué, sinon aucune
--    notification ne sera créée pour ce cas d'usage.

-- ------------------------------------------------------------
-- 2. Des notifications sont-elles réellement créées ?
-- ------------------------------------------------------------
select n.created_at,
       n.kind,
       n.title,
       p.role  as destinataire_role,
       p.email as destinataire,
       n.meta ->> 'audience' as audience,
       n.profile_id
  from notifications n
  left join profiles p on p.id = n.profile_id
 order by n.created_at desc
 limit 15;

-- Aucune ligne récente après avoir fait avancer une commande ?
--   → le trigger de l'étape 1 est absent (ou la commande n'a pas changé de
--     statut : seul un CHANGEMENT déclenche une notification).

-- ------------------------------------------------------------
-- 3. Ces destinataires sont-ils abonnés au push ?
-- ------------------------------------------------------------
-- Le push ne peut atteindre QUE les profils dont l'uuid apparaît comme
-- « External ID » dans OneSignal → Audience → Subscriptions.
--
-- Comparez les `profile_id` de l'étape 2 avec les External ID de OneSignal :
--   • client  → navigateur de l'App Client, notifications acceptées
--   • owner   → back-office, bouton « Activer les alertes »
--   • serveur → App Serveur Flutter (Android : nécessite un vrai téléphone)
--
-- Un destinataire non abonné produit « All included players are not
-- subscribed » : c'est normal, ce n'est pas une panne.

-- ------------------------------------------------------------
-- 4. Qu'a répondu OneSignal sur les derniers envois ?
-- ------------------------------------------------------------
select id,
       status_code                        as http,
       content::jsonb ->> 'v'             as version,
       content::jsonb ->> 'sent'          as delivre,
       content::jsonb ->> 'reason'        as raison,
       content::jsonb ->> 'target'        as cible,
       created
  from net._http_response
 where content is not null
 order by created desc
 limit 10;
