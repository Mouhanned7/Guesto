# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Le produit, l'interface et les commentaires de code sont **en français**. Écrivez
le code, les libellés et les commentaires dans cette langue.

---

## 1. Ce qu'est Guesto

Plateforme de commande à table (Tunisie, devise **TND**) : le convive scanne le QR
de sa table, commande depuis son téléphone, **le serveur confirme en salle**, la
cuisine reçoit, le client paie et cumule des points.

Quatre livrables, **une seule base Supabase** :

| Livrable | Emplacement | Nature |
|---|---|---|
| App Client (PWA) | `app_client_backoffice/src/app/(client)` | Next.js 16, mobile-first, thème clair |
| Back-office Owner | `app_client_backoffice/src/app/(owner)/admin` | Next.js 16, desktop, sidebar sombre `#17131C` |
| Back-office Superadmin (équipe Guesto) | `app_client_backoffice/src/app/(superadmin)` | Next.js 16 |
| App Serveur | `app_serveur/app_serveur` | Flutter (Android/iOS), thème sombre, accent `#F4682E` |
| Site vitrine | `site-web-gesto-main/index.html` | HTML/CSS/JS statique, un seul fichier (~3000 lignes) |

Les trois espaces web vivent dans **un seul projet Next.js** : même déploiement,
mêmes Server Actions, mêmes cookies de session.

---

## 2. Commandes

### Web (App Client + back-offices)

```bash
cd app_client_backoffice
npm install
npm run dev            # Turbopack, http://localhost:3000
npm run dev:https      # HTTPS local — REQUIS pour tester le push web
npm run build          # vérification de référence avant de livrer
npx tsc --noEmit       # type-check seul, bien plus rapide que le build
```

Il n'y a **ni linter ni tests** configurés : `npx tsc --noEmit` puis `npm run build`
sont la seule barrière. Lancez-les après toute modification.

### App Serveur (Flutter)

```bash
cd app_serveur/app_serveur
flutter pub get
flutter analyze                 # doit finir sur « No issues found! »
dart format lib/<fichiers>      # le dépôt est formaté, gardez-le ainsi
flutter run                     # appareil/émulateur
flutter build web --debug       # compilation COMPLÈTE (front-end Dart) en ~2 min
```

`flutter analyze` utilise l'analyseur ; **`flutter build web --debug` utilise le
vrai compilateur**. Les deux ne trouvent pas les mêmes erreurs : après une
modification structurelle (signature, modèle, nouvelle méthode de dépôt),
compilez.

Sur cette machine, `flutter`, `dart` et `vercel` ne sont pas dans le PATH :
utilisez `C:/flutter/bin/flutter.bat`, `C:/flutter/bin/dart.bat` et `npx vercel`.

### Site vitrine

Aucun outillage : ouvrir `site-web-gesto-main/index.html` dans un navigateur.

---

## 3. Architecture web (Next.js 16)

> ⚠️ `app_client_backoffice/AGENTS.md` : **cette version de Next.js n'est pas
> celle de vos souvenirs.** Lisez `node_modules/next/dist/docs/` avant d'écrire
> du code de framework.

- **`src/proxy.ts`** remplace `middleware.ts` (Next 16). Il rafraîchit la session
  Supabase, force l'hôte canonique `www.guesto-service.com`, rattrape les retours
  OAuth égarés et garde `/admin/*`. Le layout du panel revérifie session **et**
  rôle : défense en profondeur, le proxy ne suffit pas.
- **`src/data/*.ts`** — lectures serveur (`getCart`, `getAdminTables`,
  `getDashboardStats`…). Aucune écriture.
- **`src/lib/*-actions.ts`** — Server Actions (`"use server"`), une par domaine :
  `order-actions`, `admin-actions`, `auth-actions`, `chat-actions`,
  `payment-actions`, `superadmin-actions`. Chaque écriture termine par
  `revalidatePath(...)` sur **toutes** les pages concernées.
- **`src/lib/supabase/server.ts`** — client RLS (cookies de l'appelant).
  **`admin.ts`** — client `service_role`, réservé au superadmin.
- **Coque de l'App Client** : `components/device/PhoneFrame` porte
  `container: app / inline-size`. Les écrans client s'adaptent avec des
  **`@container app (...)`** dans `globals.css`, **jamais** des `@media` : sur
  ordinateur l'app tient dans un cadre de 420 px au milieu d'un écran de 1900 px,
  une media query y verrait « très large ».
- **Temps réel** : `components/admin/RealtimeRefresher` (back-office),
  `components/cart/OrderLive` (client), `components/admin/OrderSounds` (jingles).
  Tous suivent le même schéma : abonnement Supabase → `router.refresh()` groupé.
- **Styles** : tout en styles inline + tokens de `src/lib/theme.ts`. Pas de
  Tailwind. `globals.css` ne contient que le reset, les coques responsives et
  quelques classes partagées.

### Carte des routes

| Espace | Routes |
|---|---|
| Entrée QR | `/t/[token]` → résout le jeton, pose les cookies, redirige |
| Client | `/bienvenue` `/menu` `/categorie/[slug]` `/produit/[slug]` `/panier` `/paiement` `/favoris` `/offres` `/historique` `/points` `/messages` `/notation` `/profil` `/serveur/[id]` `/connexion` `/inscription` |
| Owner | `/admin` (dashboard) `/admin/commandes` `/admin/tables` `/admin/menu` `/admin/serveurs` `/admin/theme` `/admin/formation` `/admin/contact` `/admin/login` |
| Superadmin | `/superadmin` `/superadmin/restaurants` `/superadmin/serveurs` `/superadmin/abonnements` `/superadmin/revenus` `/superadmin/messages` |
| Racine `/` | réécrite vers le **site vitrine** (`public/site/index.html`) |

**Contexte de scan** (`src/lib/scan-context.ts`) : `/t/[token]` pose les cookies
`guesto_restaurant` et `guesto_table` (8 h). Toutes les lectures client s'y
réfèrent — c'est ce qui fait que deux téléphones sur deux tables produisent deux
commandes distinctes. Sans cookie, repli sur `NEXT_PUBLIC_RESTAURANT_SLUG` /
`NEXT_PUBLIC_TABLE_LABEL`, pratique en développement.

Les panneaux latéraux (détail d'une commande, historique d'une table, QR) sont
pilotés par des **query params** (`?commande=`, `?table=`, `?qr=`) et non par un
état React : les pages restent des composants serveur.

### Pièges déjà rencontrés dans ce dépôt

- **Requête créée dans le rendu** — `future:`/`stream:`/`select()` posé dans
  `build()` ou dans le corps d'un composant : chaque re-rendu relance un
  chargement complet, l'écran clignote et les abonnements Realtime se succèdent.
  Hissez la promesse dans un champ (`late final`, ou hors du `FutureBuilder`).
- **`setState(() => _future = x)`** en Dart : la forme fléchée **renvoie** la
  valeur assignée ; `setState` refuse une `Future` et lève. Corps en bloc.
- **`showModalBottomSheet` sans `isScrollControlled`** : plafonné à ~56 % de la
  hauteur d'écran → « BOTTOM OVERFLOWED BY … » dès qu'il y a quelques lignes.
- **Chaîne `select()` PostgREST concaténée** : elle n'est plus une littérale,
  l'inférence de types de supabase-js décroche et tout devient
  `GenericStringError`. Écrivez-la d'un seul tenant.
- **`redirect()` dans un `try/catch`** : son signal (`NEXT_REDIRECT`) est avalé.
  Toujours après le bloc. Et appelez une Server Action qui redirige depuis un
  `<form action={...}>`, pas depuis un `onClick`.
- **`supabase.auth.signOut()` lève** quand le jeton est déjà expiré côté serveur.
  Passez par `src/lib/sign-out.ts`, qui purge les cookies quoi qu'il arrive.

---

## 4. Architecture App Serveur (Flutter)

- **`lib/data/server_repository.dart`** — singleton `ServerRepo`, **tout** l'accès
  Supabase (commandes, tables, chat, profil, stats). Cache du `restaurant_id` et
  des `assigned_tables`. `_liveStream(fetch)` transforme n'importe quelle lecture
  en flux temps réel (abonnement `orders`/`order_items` + rechargement).
- **`lib/data/session.dart`** — session Supabase applicative ;
  **`verification_gate.dart`** décide de la route d'entrée selon l'état du dossier
  d'identité (`/login`, `/verify`, `/verify-pending`, `/home`).
- **`lib/navigation/main_shell.dart`** — les 5 onglets, l'écoute des
  notifications et la pop-up « nouvelle commande ».
- **`lib/data/notification_sounds.dart`** — un son par événement, choisi d'après
  **le titre de la notification émis par la base**. Si vous changez un titre côté
  SQL, mettez ce filtre à jour, sinon le son retombe silencieusement sur la note
  neutre (c'est arrivé pour « Demande d'encaissement » et « Commande servie »).
- Les écrans sont dans `lib/screens/<domaine>/` : `tables` (plan de salle, écran
  d'accueil), `orders` (commandes d'une table, détail, menu de saisie,
  historique), `messages`, `notifications`, `points`, `stats`, `profile`,
  `invitations`, `verification`, `auth`, `splash`. Modèles dans `lib/models/`,
  couleurs dans `lib/theme/app_colors.dart`.

### Sons de notification

Mêmes fichiers dans les deux applications : une salle où la caisse et les
téléphones disent la même chose s'apprend en un service.

| Événement | Fichier | Serveur | Back-office |
|---|---|---|---|
| Commande à confirmer / ajout à valider | `commande_a_confirmer.mp3` | ✅ | ✅ |
| Commande prête | `pret.mp3` | ✅ | ✅ |
| Demande de règlement / addition | `appel_paiement.mp3` | ✅ | ✅ |
| Message du client | `message.mp3` | ✅ | — |
| Passage en cuisine, autres avancements | jingle court (`.wav`) | ✅ | ✅ |

Sources : `app_serveur/app_serveur/assets/sounds/` (référence),
`app_client_backoffice/public/sounds/` (copie servie par le web) et
`app_serveur/app_serveur/android/app/src/main/res/raw/` (copie lue par Android,
voir ci-dessous). **Les trois dossiers doivent rester synchronisés.** Les noms
de fichiers restent en ASCII sans espace : accents et apostrophes cassent les
chemins d'assets Flutter, les URL, et sont carrément interdits dans `res/raw`.

#### Application fermée : ce sont les canaux qui sonnent

`notification_sounds.dart` ne joue que **l'application ouverte**. Écran éteint
ou app fermée — la situation normale d'un serveur en salle — c'est Android qui
affiche la notification, et depuis Android 8 le son appartient au **canal**, pas
au message (`android_sound` n'a plus aucun effet).

Trois pièces, à garder alignées :

1. `android/app/src/main/kotlin/tn/guesto/serveur/GuestoApplication.kt` déclare
   un canal par famille d'événement, avec son fichier de `res/raw/` ;
2. `supabase/functions/push-notification/index.ts` choisit le canal
   (`existing_android_channel_id`) — sa table de correspondance **recopie**
   `NotificationSounds.forNotification` ;
3. `PushService.inAppAlertsActive` fait taire la bannière système tant que
   l'espace de travail est affiché, sinon l'événement sonne deux fois.

> ⚠️ **Un canal Android est immuable.** Une fois créé, changer son son ou son
> importance dans le code ne produit RIEN — Android ignore la redéfinition. Pour
> modifier un son, il faut un nouvel identifiant : incrémentez le suffixe `_v1`
> **des deux côtés** (Kotlin et Edge Function).

---

## 5. Base de données (Supabase)

**Ordre d'exécution initial** (SQL Editor Supabase) :

1. `supabase/schema.sql` — tables, triggers, RLS, realtime
2. `supabase/seed.sql` — données de démo
3. `supabase/prod-fixes.sql`
4. `supabase/backoffice.sql` — helper `is_admin()`, policies owner/admin
5. les autres patchs, selon les fonctionnalités activées

> ### ⚠️ Dette SQL — à connaître avant de toucher au schéma
>
> Le dossier contient **50 fichiers** appliqués À LA MAIN, dans un ordre qui
> n'est écrit nulle part, et **qui se redéfinissent entre eux** :
> `refresh_order_total`, `notify_order_lifecycle`, `enforce_order_transition`,
> la policy « orders : client maj » existent en plusieurs versions.
> `rollback-confirm-items.sql` défait `client-adds-to-open-order.sql`.
>
> **Conséquence pratique** : on ne peut pas déduire l'état de la production en
> lisant le dépôt. Avant de vous appuyer sur une fonction ou une policy,
> vérifiez-la en base. Quand vous écrivez un patch, rendez-le **idempotent**
> (`create or replace`, `drop policy if exists`) et terminez-le par une section
> « Vérification » avec les requêtes qui prouvent qu'il a pris.

Les lectures applicatives doivent rester **tolérantes aux colonnes absentes**
quand le patch correspondant peut ne pas avoir été joué (voir `item_status` dans
`data/cart.ts`) : requête séparée ou repli, jamais un `select` qui casse toute la
page.

### Modèle de données

`profiles` (miroir de `auth.users`, porte le **rôle** : client / server / owner /
admin) · `restaurants` · `tables` (`qr_token` unique, cible du QR) · `categories`
· `products` · `servers` (`id_number_hash`, `unique_server_id`,
`verification_status`) · `server_restaurant_links` (`status` pending/active,
`assigned_tables[]`) · `orders` · `order_participants` (**instantané du nom des
convives**, lisible par le personnel — les profils clients, eux, ne le sont pas)
· `order_items` · `payments` · `points_transactions` · `platform_revenues` ·
`rewards` · `ratings` · `product_reviews` · `subscriptions` · `chat_threads` ·
`chat_messages` · `notifications`.

`orders` horodate **chaque étape** : `submitted_at`, `confirmed_at`,
`preparing_at`, `served_at`, `paid_at`, `cancelled_at` — c'est la source des
temps moyens du dashboard.

### Helpers RLS (à réutiliser dans tout nouveau patch)

`is_owner_of(restaurant)` · `is_active_server_of(restaurant)` ·
`is_order_member(order)` · `is_admin()` (équipe Guesto, `backoffice.sql`) ·
`is_server_of_table(table)` (`assigned-tables.sql`) ·
`assigned_server(table)` et `can_serve_thread(...)` (chat).

`assigned_tables` **vide = aucune restriction** (le serveur couvre toute la
salle) : c'est le cas le plus fréquent, et l'oublier fait échouer silencieusement
les requêtes qui exigent une appartenance explicite.

### Notifications et push

Chaîne unique pour les trois apps :

```
trigger SQL  →  table notifications  →  webhook  →  Edge Function
                (profile_id, kind,      (INSERT)     push-notification
                 title, body, meta)                  → OneSignal (external_id)
```

Le ciblage se fait sur `external_id` = l'uuid Supabase du profil, posé par
`OneSignal.login(...)` côté web et Flutter. La clé REST reste dans les secrets
Supabase. Déploiement et branchement du webhook : en tête de
`supabase/functions/push-notification/index.ts`.

**Le titre inséré par le trigger est un contrat** : l'app serveur en déduit le
son, et c'est lui que voit l'utilisateur dans la bannière.

### Storage

Quatre buckets : `product-media` (photos/vidéos produits), `restaurant-media`
(logo, couverture, galerie), `avatars` (photos de profil), `id-cards` (**privé** :
CIN recto/verso et selfie, chaque serveur ne lit que son propre dossier).

### Patchs récents — vérifiez qu'ils sont appliqués

`order-cancellation.sql` (annulation à toutes les étapes) ·
`restaurant-social-links.sql` (Maps/Instagram après paiement) ·
`server-starts-chat.sql` (le serveur ouvre un fil) · `server-avatar.sql`
(selfie → photo de profil) · `chat-unassigned-threads.sql` puis
`chat-server-visibility.sql` (**le serveur voit les messages du client** —
sans eux, la notification arrive mais le message reste invisible) ·
`table-release.sql` (libération manuelle des tables ; le code applicatif
correspondant n'est **pas** encore dans le dépôt).

---

## 6. Invariants métier — à ne jamais court-circuiter

- **Cycle de commande** : `selection → pending_confirmation → confirmed →
  preparing → served → paid` (+ `cancelled`). Le trigger
  `enforce_order_transition` refuse tout saut d'étape ; l'interface ne propose
  jamais que la transition légale suivante.
- **Rien n'atteint la cuisine sans la confirmation manuelle du serveur** —
  sauf si l'owner a retiré l'étape (back-office → Personnalisation → Parcours
  de commande, `restaurants.skip_server_confirmation`). Idem pour l'étape
  « Prête » (`skip_ready_step`). **Les deux sont `false` par défaut**, et le
  cycle en base ne change JAMAIS : l'application enchaîne l'étape retirée pour
  rester dans une transition légale (`supabase/parcours-commande.sql`). Le
  convive, lui, ne peut toujours pas confirmer sa commande — sa policy RLS le
  lui interdit, seule la fonction `auto_confirm_if_configured` le peut.
- Le statut `served` s'affiche « **Prête** » partout (client, back-office,
  app serveur). La valeur en base reste `served` — c'est un libellé, pas une
  migration.
- Un produit ne peut être publié sans **au moins une photo**.
- L'installation de la PWA n'est **jamais** une condition pour commander ou
  cumuler des points.
- Le client commande **sans compte** (auth anonyme Supabase) ; le compte Google
  n'est proposé qu'avant le paiement, pour les points.
- Le convive sans compte s'affiche **`client_anonyme`**, jamais un nom deviné.
- Commission 8 % (50 % client / 25 % serveur / 25 % Guesto), 1 point = 0,01 TND,
  abonnements 79 / 149 / 299 TND : **hypothèses configurables**, jamais en dur.

---

## 7. Site vitrine — deux copies à synchroniser

- **Source** : `site-web-gesto-main/index.html`
- **Copie servie** : `app_client_backoffice/public/site/index.html`, affichée à la
  racine du domaine via une **réécriture** `beforeFiles` dans `next.config.ts`
  (l'URL reste propre, sans `/site/`).

Après chaque modification de la source, recopiez **et réécrivez les chemins** :

```bash
sed -i -e 's|"assets/|"/site/assets/|g' -e "s|'assets/|'/site/assets/|g" \
 -e 's|"g\.png"|"/site/g.png"|g' -e 's|"GUESTO\.png"|"/site/GUESTO.png"|g' \
 -e 's|href="https://www\.guesto-service\.com/admin/login"|href="/admin/login"|g' \
 -e 's|href="https://www\.guesto-service\.com"|href="/bienvenue"|g' \
 app_client_backoffice/public/site/index.html
```

Conventions internes du site : les blocs apparaissent au défilement via la classe
`.rv` à laquelle un IntersectionObserver ajoute **`.in`** (et non `.show` — erreur
déjà commise, elle laisse la section vide). Sur un carrousel, posez `.rv` sur la
piste, pas sur les diapositives : celles qui sont hors cadre ne croisent jamais
l'observateur et resteraient invisibles.

---

## 8. Environnement et déploiement

- `app_client_backoffice/.env` — **valeurs publiques uniquement**, commité.
- `app_client_backoffice/.env.local` — secrets, ignoré par Git, prioritaire.
  `SUPABASE_SERVICE_ROLE_KEY` (CRUD des comptes par le superadmin) y va.
- Les clés Supabase de ce projet sont de **nouvelle génération** :
  `sb_publishable_…` / `sb_secret_…`. Une clé JWT `eyJ…` est une clé *legacy*,
  désactivée — `lib/supabase/admin.ts` refuse explicitement ce mélange.
- Production : Vercel, *Root Directory* `app_client_backoffice`, domaine
  `www.guesto-service.com`. Détails et check-list dans `DEPLOIEMENT.md`,
  OAuth Google dans `AUTH-GOOGLE.md`.
- **Le push web exige HTTPS** : en local, `npm run dev:https` ou pas de push.

Comptes de démo (mot de passe `guesto123`) : `owner1@guesto.tn` (`/admin/login`),
`admin@guesto.tn` (`/superadmin/login`), `client1@guesto.tn` (`/connexion`).
Le site vitrine publie un accès de démonstration au back-office : ce compte ne
doit jamais servir à un vrai restaurant.

**Un mot de passe existant ne se relit pas.** Supabase n'en conserve qu'un
haché bcrypt : aucune requête, aucune clé ne permet de l'afficher. Le superadmin
peut seulement en **attribuer un nouveau** (`components/superadmin/AccountCredentials`).

### État du dépôt

La branche de travail est en avance sur `main`, et **Vercel déploie `main`** :
tant que la fusion n'est pas faite, rien de ce qui est développé ici n'est en
ligne. Vérifiez `git rev-list --left-right --count origin/main...HEAD` avant de
conclure qu'un correctif est « en production ».

---

## 9. Autres documents

- `README.md` — démarrage rapide et ordre des fichiers SQL
- `plan.md` — feuille de route d'origine et décisions verrouillées
- `DEPLOIEMENT.md` — mise en production pas à pas
- `AUTH-GOOGLE.md` — configuration OAuth
- `app_serveur/app_serveur/NOTIFICATIONS_ET_OAUTH.md` — push et auth côté Flutter
- `app_serveur/app_serveur/LIVRAISON.md` — **publier une mise à jour de l'App
  Serveur** : clé de signature, incrément de version, `public/app/version.json`.
  L'app se met à jour elle-même hors Play Store ; le numéro de version et le
  manifeste doivent bouger **dans le même commit** que l'APK.
