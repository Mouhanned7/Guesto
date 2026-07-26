# Notifications push (OneSignal) — mise en service

**App ID : `cca86234-8df6-48a2-a7ab-51ce0b567045`** — déjà renseigné dans les
trois apps ([`src/lib/onesignal-config.ts`](../app_client_backoffice/src/lib/onesignal-config.ts)
et [`lib/data/push_service.dart`](../app_serveur/app_serveur/lib/data/push_service.dart)).

Il ne reste que **l'étape 4** : déployer l'Edge Function avec la clé REST et
brancher le webhook. Tant que ce n'est pas fait, les apps fonctionnent
normalement — les notifications restent consultables en base, simplement sans
push.

## Comment ça marche

Un seul point d'envoi pour les trois apps :

```
trigger SQL  ──►  table `notifications`  ──►  webhook  ──►  Edge Function
(commande,        (une ligne = un                          push-notification
 paiement,         destinataire)                                 │
 vérification)                                                   ▼
                                                           OneSignal  ──►  📱
```

Le ciblage se fait par **`external_id` = uuid Supabase du profil**, renseigné
par les SDK (`OneSignal.login(userId)`). Chacun ne reçoit donc que ce qui le
concerne.

| Destinataire | Reçoit |
|---|---|
| Client | Commande confirmée · En préparation · Servie · Payée |
| Serveur | Nouvelle commande · Demande d'encaissement · Identité vérifiée/refusée |
| Owner | Commande confirmée (envoyée en cuisine) |

## 1. Plateformes à activer sur le dashboard

Sur <https://dashboard.onesignal.com>, dans l'app existante :

- **Web Push** — App Client + back-office. Renseigner l'URL du site,
  **exactement** telle qu'elle apparaît dans le navigateur.
- **Android** (et **iOS** si besoin) — App Serveur Flutter. Android demande la
  clé serveur Firebase (FCM v1) du projet.

### ⚠️ Le push web exige HTTPS

Depuis la **v16**, le SDK refuse les sites en HTTP :

> *HTTP sites are no longer supported starting with version 16 (User Model),
> your public site must start with https://*

Seule exception : `http://localhost` et `http://127.0.0.1`, que les navigateurs
traitent comme des origines sûres. **Une IP du réseau local
(`http://192.168.x.x:3000`) n'en fait pas partie** — c'est le cas typique quand
on teste depuis son téléphone.

Le code en tient compte : si l'origine n'est pas sûre, le SDK n'est pas chargé
du tout et le bouton « Activer les notifications » n'apparaît pas. L'app
fonctionne normalement, sans erreur en console — simplement sans push.

Trois façons de tester réellement le push :

| Contexte | Solution |
|---|---|
| Sur le PC de dev | Ouvrir `http://localhost:3000` (origine sûre) |
| Depuis un téléphone, en local | `npm run dev:https` → Next génère un certificat auto-signé ; accepter l'avertissement sur le téléphone |
| Recette / production | Déployer derrière un vrai domaine HTTPS (Vercel, etc.) |

Pensez à déclarer l'URL utilisée dans **Settings → Push & In-App → Web**.

## 2. Apps web (client + back-office) — ✅ fait

App ID déjà en dur dans `src/lib/onesignal-config.ts`. Il reste surchargeable
par `NEXT_PUBLIC_ONESIGNAL_APP_ID` dans `.env` (utile pour une app OneSignal
distincte en production).

Le service worker est en place à la racine —
`public/OneSignalSDKWorker.js`, l'emplacement par défaut du SDK : **aucun
réglage « Advanced settings → Service workers » n'est nécessaire**.

## 3. App Serveur (Flutter) — ✅ fait

App ID en dur dans `lib/data/push_service.dart`, surchargeable au build :

```bash
flutter run --dart-define=ONESIGNAL_APP_ID=autre-app-id
```

Le SDK est figé en `onesignal_flutter: 5.6.6` (recommandation OneSignal : pas
de plage de versions) et la permission `INTERNET` est déclarée dans le
manifeste Android.

> **iOS uniquement** : le push exige en plus une *Notification Service
> Extension* et un App Group (`group.{bundle-id}.onesignal`) créés dans Xcode.
> Non requis pour Android.

## 4. Edge Function (l'envoi lui-même) — ⚠️ à faire

C'est le maillon qui transforme une ligne `notifications` en push. Sans lui,
les appareils s'abonnent mais **aucune notification ne part automatiquement**.

Projet Supabase : **`jrbirsjowuktpvaympgr`**

### 4.1 — Récupérer la clé REST OneSignal

Dashboard OneSignal → ⚙️ **Settings → Keys & IDs** → copier **REST API Key**.

> 🔒 Cette clé permet d'envoyer des notifications à tous vos utilisateurs.
> Elle ne doit **jamais** figurer dans le code des apps ni dans Git — elle ne
> vit que dans les secrets Supabase.

### 4.2 — Enregistrer les deux secrets

Dashboard Supabase → **Edge Functions** → onglet **Secrets** →
**Add new secret**, deux fois :

| Nom | Valeur |
|---|---|
| `ONESIGNAL_APP_ID` | `cca86234-8df6-48a2-a7ab-51ce0b567045` |
| `ONESIGNAL_REST_API_KEY` | *(la clé copiée en 4.1)* |

### 4.3 — Créer la fonction

Dashboard Supabase → **Edge Functions** → **Deploy a new function** →
*Via Editor*.

1. Nom de la fonction : **`push-notification`** (exactement).
2. Effacer le code d'exemple, puis coller **l'intégralité** de
   [`functions/push-notification/index.ts`](functions/push-notification/index.ts).
3. ⚠️ **Décocher « Verify JWT »**. Le webhook de la base n'envoie pas de jeton
   utilisateur : si cette option reste active, tous les appels sont rejetés en
   401 et aucun push ne part.
4. **Deploy**.

> Alternative en ligne de commande (rien à installer, `npx` suffit) :
> ```bash
> npx supabase login
> npx supabase link --project-ref jrbirsjowuktpvaympgr
> npx supabase secrets set ONESIGNAL_APP_ID=cca86234-8df6-48a2-a7ab-51ce0b567045
> npx supabase secrets set ONESIGNAL_REST_API_KEY=votre-cle-rest
> npx supabase functions deploy push-notification --no-verify-jwt
> ```

### 4.4 — Brancher le déclencheur sur `notifications`

Deux méthodes au choix — **la seconde est la plus simple** si vous ne trouvez
pas le menu (son emplacement change selon les versions du dashboard).

#### Méthode A — en SQL (recommandée)

**SQL Editor** → coller [`push-webhook.sql`](push-webhook.sql) → **Run**.

Ce script crée exactement le même mécanisme que l'interface (un trigger qui
appelle l'Edge Function), avec trois avantages : il est versionné dans Git,
rejouable sur un autre projet, et il n'échouera jamais l'insertion d'une
notification même si le push tombe en panne.

#### Méthode B — via l'interface

Lien direct :
`https://supabase.com/dashboard/project/jrbirsjowuktpvaympgr/integrations/webhooks/overview`

Selon la version, le menu s'appelle **Integrations → Database Webhooks** ou
**Database → Webhooks**. S'il est proposé, cliquez d'abord sur **Enable
webhooks**, puis **Create a new hook** :

| Champ | Valeur |
|---|---|
| Name | `push-on-notification` |
| Table | `notifications` |
| Events | **Insert** uniquement |
| Type | **Supabase Edge Functions** |
| Edge Function | `push-notification` |
| Method | `POST` |

### 4.5 — Vérifier

1. Insérer une notification de test dans **SQL Editor** (remplacer l'uuid par
   celui d'un profil réellement abonné — visible dans OneSignal →
   *Audience → Subscriptions*, colonne *External ID*) :

   ```sql
   insert into notifications (profile_id, kind, title, body)
   values ('COLLER-UUID-ICI', 'system', 'Test Guesto', 'Le push fonctionne 🎉');
   ```

2. La notification doit arriver dans la seconde.

En cas de silence : **Edge Functions → push-notification → Logs**. La fonction
journalise le refus renvoyé par OneSignal sans jamais bloquer l'écriture en
base — une notification reste toujours consultable dans l'app.

Puis brancher le webhook : **Dashboard → Database → Webhooks → Create**
- Table : `notifications`
- Events : `INSERT`
- Type : *Supabase Edge Function* → `push-notification`

## 5. Patchs SQL requis

À exécuter dans **SQL Editor** (idempotents) :

| Fichier | Rôle |
|---|---|
| `client-order-notifications.sql` | le **client** est notifié à chaque état de sa commande |
| `order-notifications.sql` | serveur (nouvelle commande) + owner (confirmée) |
| `payment-notifications.sql` | demande d'encaissement au serveur |
| `server-verification.sql` | décision de vérification d'identité |
| `realtime-setup.sql` | temps réel dans les apps (indépendant du push) |

## Vérifier que ça marche

1. Ouvrir l'App Client, envoyer une commande, accepter les notifications.
2. Depuis l'App Serveur, confirmer la commande.
3. Le client doit recevoir « Commande confirmée ✔ », l'owner « Commande
   confirmée ».

En cas de silence : **Dashboard → Edge Functions → push-notification → Logs**.
La fonction journalise les refus OneSignal sans jamais bloquer l'écriture en
base — une notification reste toujours consultable dans l'app.
