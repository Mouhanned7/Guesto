# Plan d'implémentation — Guesto (codename « Hambriento »)

## Contexte

Guesto est une plateforme de commande à table pour restaurants (Tunisie, devise TND) : le convive scanne le QR de sa table, commande, le serveur confirme en salle, la cuisine reçoit, le client paie et cumule des points. Le projet démarre de zéro (le dossier ne contient que `CLAUDE.md`). Les exigences viennent de deux sources validées : le `CLAUDE.md` local et le projet claude.ai/design « Hambriento App implementation » (fichiers `Fonctionnalités des 3 applications.dc.html` + `Spec des interfaces.dc.html` — 14 écrans client, 15 serveur, 13 back-office).

**Décisions verrouillées par l'utilisateur :**
- **App Serveur = application mobile Flutter** (Android/iOS, thème sombre, accent orange `#F4682E`).
- **App Client + Back-office Owner = UNE seule application web Next.js** (client PWA mobile-first thème clair ; owner desktop sidebar sombre `#17131C`).
- Backend unique **Supabase** (PostgreSQL, Auth, Realtime, Storage, Edge Functions).
- Auth client : **Google OAuth + email/mot de passe** ; les invités commandent **sans compte** (auth anonyme Supabase) mais ne cumulent pas de points.
- Produit : **au moins 1 photo ET 1 vidéo obligatoires** pour publier (règle du design, prioritaire sur le CLAUDE.md).
- Commission 8 % (50 % cagnotte clients / 25 % serveur / 25 % Guesto), 1 point = 0,01 TND ; abonnements 79/149/299 TND/mois — chiffres configurables, jamais en dur.
- **Cycle de vie commande en 6 statuts, jamais court-circuité** : `selection → pending_confirmation → confirmed → preparing → served → paid` (+ `cancelled`). Rien n'atteint la cuisine/le back-office avant la confirmation manuelle du serveur.
- **Ce plan ne produit aucun code maintenant** — c'est la feuille de route complète à exécuter ensuite.

---

## 1. Structure du repo (monorepo)

```
Guesto/
├── CLAUDE.md
├── package.json / pnpm-workspace.yaml        # workspace: apps/web, packages/*
├── apps/
│   ├── web/                                  # Next.js 15 App Router — Client PWA + Owner
│   └── serveur/                              # Flutter (hors workspace pnpm)
├── packages/
│   └── shared/                               # types générés (supabase gen types) + constantes métier
└── supabase/
    ├── migrations/                           # 0001 enums → 0011 realtime (voir §2)
    ├── functions/                            # Edge Functions Deno (voir §5)
    └── seed.sql                              # restaurant démo, catégories, produits, tables
```

Tooling Windows : `pnpm`, Supabase CLI + Docker Desktop (`supabase start`), Flutter SDK + Android Studio. Scripts racine : `pnpm db:types`, `pnpm db:reset`, `pnpm dev:web`.

---

## 2. Schéma SQL Supabase

### Enums
`user_role` (client/server/owner/admin) · `order_status` (selection, pending_confirmation, confirmed, preparing, served, paid, cancelled) · `payment_status` (unpaid/partial/paid) · `payment_method` (flouci/konnect/click_to_pay/cash/points) · `payment_state` (initiated/processing/succeeded/failed/refunded) · `link_status` (pending/active/declined/revoked/ended) · `verification_status` (unsubmitted/pending/approved/rejected) · `product_status` (draft/published/out_of_stock/archived) · `media_type` (photo/video) · `media_layout` (hero_video/tabbed_gallery/reel) · `table_status` (free/occupied/awaiting_payment) · `session_status` (open/closed) · `points_tx_type` (earn_order, earn_game, server_commission, redeem_reward, transfer_in/out, conversion_out, adjustment) · `review_target` (product/restaurant/server) · `subscription_plan` (starter/pro/premium) · `subscription_status` · `notification_type` · `redemption_status`.

### Tables principales

**`platform_config`** — `key/value jsonb` : commission_rate=0.08, split {client:0.50, server:0.25, guesto:0.25}, point_value_tnd=0.01, plans {79,149,299}.

**`profiles`** (1-1 avec `auth.users`, trigger `handle_new_user`) — `id uuid PK→auth.users`, `role`, `full_name`, `avatar_url`, `phone`, `email`, `is_anonymous bool` (invité), `points_balance int` (dénormalisé, maintenu par trigger), `fcm_token`.

**`restaurants`** — `owner_id→profiles`, `name`, `slug unique`, adresse/ville/téléphone, `logo_url`, `currency='TND'`, `commission_rate numeric(4,3) default 0.080`, agrégats `avg_rating/rating_count`, `is_active`.

**`restaurant_themes`** — PK = `restaurant_id`, `primary_color '#F4682E'`, `secondary_color '#F8964F'`, `font_family 'Poppins'`, `logo_path`, `custom jsonb`.

**`restaurant_tables`** — `restaurant_id`, `label` (unique par resto), `capacity`, `zone`, **`qr_token uuid unique`** (le QR encode `https://guesto.tn/t/{qr_token}` ; régénérer = invalider), `status table_status` (maintenu par trigger), `pos_x/pos_y` (plan de salle), `is_active`.

**`categories`** — `restaurant_id`, `name`, `icon`, `sort_order`, `is_active`.

**`products`** — `restaurant_id`, `category_id`, `name`, `description`, `price numeric(10,3)` (millimes), `ingredients text[]`, `allergens text[]`, `status product_status`, `media_layout` (3 variantes fiche plat du design), `is_popular`, agrégats notes.
**Trigger `products_publish_guard`** : passage à `published` refusé sans ≥1 photo ET ≥1 vidéo dans `product_media` (+ trigger miroir sur DELETE de média → retour `draft`).

**`product_media`** — `product_id`, `type media_type`, `storage_path`, `thumbnail_path`, `duration_seconds`, `sort_order`.

**`favorites`** — PK (`profile_id`, `product_id`).

**`servers`** (PK = profile id) — **`cin_hash text unique`** (SHA-256(CIN + pepper secret) calculé en Edge Function — CIN en clair jamais stocké ; garantit 1 compte/personne), **`server_code unique`** (`SRV-4827`, généré à l'approbation), `verification_status`, `cin_front_path/cin_back_path/selfie_path` (bucket privé), `rejection_reason`, `verified_at`, `bio`, agrégats notes.

**`server_restaurant_links`** (invitation + « CV ») — `server_id`, `restaurant_id`, `status link_status`, `invited_by`, `invited_at/responded_at`, **`started_at/ended_at`** (périodes d'expérience → écran CV). Index unique partiel : 1 seul lien `pending|active` par couple.

**`table_assignments`** — `link_id→server_restaurant_links`, `table_id` (index unique : 1 serveur par table).

**`table_sessions`** — `restaurant_id`, `table_id`, `status session_status` (index unique : 1 session `open` par table), `opened_at/closed_at`.
**`session_participants`** — `session_id`, `profile_id`, `display_name` (« Invité 2 (sans compte) »), `is_host`. Entrée par QR = RPC `join_table(qr_token)` SECURITY DEFINER.

**`orders`** — `restaurant_id`, `table_id`, `session_id`, `server_id` (figé à l'envoi = serveur assigné à la table), `order_number` (séquence par restaurant), `status order_status`, `payment_status`, `subtotal`, **`commission_amount`** (figée à la confirmation = subtotal × commission_rate), `total_amount`, timestamps par étape (`sent_at`, `confirmed_at`, `preparing_at`, `served_at`, `paid_at`, `cancelled_at`). Index : (restaurant_id,status), (server_id,status), (session_id).

**`order_items`** — `order_id`, `product_id`, **`participant_id→session_participants`** (attribution par convive, invités inclus), snapshots `product_name`/`unit_price`, `quantity`, `total_price` (colonne générée), `note`.

**`payments`** (split par convive) — `order_id`, `payer_profile_id`, `participant_id` (« je paie ma part »), `amount`, `method`, `state payment_state`, `provider`, **`provider_ref unique`** (idempotence webhook), `raw_webhook jsonb`.

**`loyalty_transactions`** (ledger signé) — `profile_id`, `restaurant_id`, `order_id`, `type points_tx_type`, `points` (±), `balance_after`, `related_profile_id` (transferts serveur→client). Trigger : met à jour `profiles.points_balance`, refuse solde négatif.

**`platform_revenues`** — part Guesto (25 %) + abonnements : `kind ('commission'|'subscription')`, `amount_tnd`.

**`rewards` / `reward_redemptions`** (RPC `redeem_reward` transactionnel : débit ledger + stock), **`games` / `game_plays`** (RPC `play_game` : limite quotidienne, plafond points), **`reviews`** (target product/restaurant/server, `rating 1–5`, `comment`, `is_starred` pour le CV ; contraintes CHECK cible↔FK ; trigger agrégats), **`conversations` / `messages`** (client↔serveur, `read_at`), **`notifications`** (`recipient_id`, `type`, `data jsonb`, `read_at`), **`subscriptions`** (PK restaurant_id, plan, status, période) / **`invoices`** (number unique, pdf_path).

### Machine à états (trigger `enforce_order_transition` — filet de sécurité final)

| Transition | Acteur (via RPC SECURITY DEFINER) | Effet |
|---|---|---|
| selection → pending_confirmation | participant (`submit_order`) | `sent_at`, fige `server_id` |
| pending_confirmation → confirmed | serveur assigné (`confirm_order`) | `confirmed_at`, fige commission, verrouille items. **Première visibilité owner/cuisine** |
| confirmed → preparing | serveur/owner (`mark_preparing`) | `preparing_at` |
| preparing → served | serveur (`mark_served`) | `served_at`, table → `awaiting_payment` |
| served → paid | trigger paiement complet ou `settle_cash` | `paid_at` + `settle_order()` |
| selection/pending → cancelled | client ou serveur | `cancelled_at` |
| tout autre couple | — | `raise exception 'GUESTO_INVALID_TRANSITION'` |

Autres triggers : `orders_recompute_totals` (sur order_items ; refusé hors selection/pending), `assign_order_number`, `sync_table_status`, `set_updated_at` générique.

### `settle_order(order_id)` — fonction SQL pure (atomique, idempotente)
1. commission = `commission_amount` (8 % figés). 2. **50 % → points clients** au prorata des items de chaque participant (`round(part/0.01)`) ; les `is_anonymous` ne reçoivent rien. 3. **25 % → serveur** (`server_commission`). 4. **25 % → Guesto** (`platform_revenues`). Idempotence par contrainte unique sur le ledger.

---

## 3. RLS (activée partout) + Realtime

Helpers `security definer` : `is_owner_of(rid)`, `is_active_server_of(rid)`, `is_session_participant(sid)`, `is_admin()`.

- **Menu public** : `restaurants`, `categories`, `products` (published), `product_media`, `restaurant_themes` → SELECT `anon`+`authenticated` ; écriture owner.
- **`restaurant_tables`** : pas de SELECT public — résolution QR uniquement via RPC `join_table` (pas d'énumération).
- **`orders`** : participants = tout ; serveur lié = tout sauf `selection` ; **owner = uniquement `status NOT IN ('selection','pending_confirmation')`** — la règle « rien en cuisine avant confirmation » est dans la policy elle-même, pas seulement dans l'UI.
- **`order_items`** : participant CRUD sur SES items si `selection` ; serveur assigné peut INSERT en `selection|pending_confirmation` (écran « menu serveur »).
- **`servers`** : le CIN/paths visibles par le serveur lui-même et l'admin seulement ; preview par code via RPC (nom/photo/note only) ; `server_code`/`verification_status` modifiables service role uniquement.
- **`payments`** : états PSP en service role (webhooks) uniquement. **`loyalty_transactions`** : lecture soi-même ; écriture via RPC/trigger uniquement.
- **Invités anonymes** = auth anonyme Supabase → policies uniformes (`authenticated`), aucun cas spécial ; migration compte via `linkIdentity` + RPC `merge_anonymous_profile`.

**Realtime (RLS respectée)** : `orders`, `order_items`, `payments`, `messages`, `notifications`, `server_restaurant_links`, `restaurant_tables`, `table_sessions`. Channels filtrés par `session_id` / `server_id` / `restaurant_id`.

## 4. Buckets Storage

| Bucket | Public | Écriture | Notes |
|---|---|---|---|
| `product-media` | lecture oui | owner, chemin `restaurant_id/product_id/…` vérifié en policy | photos ≤5 Mo, vidéos ≤60 Mo/~45 s |
| `id-verifications` | **non** | serveur lui-même (chemin `server_id/…`) ; SELECT admin/service role seulement (ni owner) | CIN + selfie |
| `avatars` | lecture oui | chemin `auth.uid()/…` | |
| `restaurant-branding` | lecture oui | owner | logo/héro thème |
| `invoices` | non | service role ; SELECT owner | PDF factures |

## 5. Edge Functions

`register-server` (hash CIN+pepper, CIN jamais stocké) · `review-identity` (admin : approve/reject + génération `SRV-XXXX`) · `payments-init` (crée payment + init Flouci/Konnect, retourne URL) · `payments-webhook-flouci` / `-konnect` (vérif signature, `state='succeeded'` → triggers SQL font le reste ; idempotents via `provider_ref`) · `export-history-csv` · `notify-push` (Database Webhook sur INSERT notifications → FCM/Web Push) · `billing-cron` (factures mensuelles). Le calcul des points reste en SQL pur.

---

## 6. Architecture des apps

### 6.1 Web Next.js (`apps/web`) — Client + Owner
Stack : Next.js 15 App Router, TypeScript, Tailwind v4, `@supabase/ssr`, TanStack Query v5 + Zustand (panier persisté), `@serwist/next` (PWA), shadcn/ui (owner), Poppins via `next/font`, `qrcode.react`, `recharts`, `react-hook-form`+`zod`.

```
app/t/[qrToken]/                     # entrée QR → join_table → redirect
app/(client)/  bienvenue, connexion, inscription, auth/callback,
   r/[slug]/ (accueil recherche+catégories+populaires), r/[slug]/categorie/[id],
   r/[slug]/produit/[id] (3 variantes média), favoris, panier (items par convive),
   paiement (ma part/split/cash), notation, points, jeux, messages[/id], profil
app/(owner)/admin/  connexion, dashboard, commandes (liste realtime + panneau ?orderId=),
   tables (plan de salle + QR), menu (+produits/nouveau, [id] avec garde photo+vidéo),
   serveurs (+ajout par code → preview → invitation), serveurs/[id],
   theme (preview téléphone live), abonnement, historique (groupé table/serveur + export CSV)
middleware.ts                        # session @supabase/ssr + guard /admin (owner only)
```
Realtime client : `orders:session_id`, `messages`, `notifications`. Owner : `orders:restaurant_id` (RLS masque déjà l'avant-confirmation), `restaurant_tables`, `payments`. PWA jamais requise pour commander.

### 6.2 Flutter (`apps/serveur`)
Packages : `supabase_flutter`, `flutter_riverpod` (+annotation), `go_router`, `firebase_messaging` + `flutter_local_notifications` (token → `profiles.fcm_token`), `image_picker`/`camera` (CIN+selfie), `freezed`, `intl` fr, `google_fonts`.
Features : `auth` (signup → Edge register-server) · `verification` (capture CIN/selfie, écran attente) · `invitations` (accepter/refuser realtime) · `tables` · `orders` (commande entrante par convive, confirmer, menu serveur, historique par jour) · `notifications` · `points` (solde, envoyer/convertir, envoi client) · `profile` (stats, CV, code SRV, inbox chat).
Bottom nav 5 onglets : Tables / Commandes / Notifications / Points / Profil. Realtime + fallback FCM en background, deep link → écran commande.

---

## 7. Roadmap phasée

**Phase 0 — Fondations (~1 sem)** : monorepo + git, `supabase init/start`, migrations 0001–0002 + seed, `create-next-app` + `flutter create`, auth Google/email/**anonyme**, génération types.
✔ Vérif : `supabase db reset` passe ; login Google crée `profiles` ; Flutter connecté au même projet.

**Phase 1 — Boucle de commande cœur (~3 sem) — jalon critique** : migrations 0004 (state machine + RPC) + RLS orders + realtime ; web client QR→session anonyme→menu→panier multi-convives→suivi ; Flutter tables + commande entrante + confirmer + menu serveur + servir ; owner commandes realtime + tables/QR + formulaire produit (publication bloquée sans photo+vidéo) + dashboard minimal.
✔ Vérif e2e (2 téléphones + 1 desktop) : commande visible <2 s sur Flutter ; **le back-office ne voit RIEN avant confirmation (tester aussi en SQL direct avec JWT owner)** ; transition illégale via REST → `GUESTO_INVALID_TRANSITION` ; publication sans vidéo → erreur.

**Phase 2 — Équipe & onboarding (~2 sem)** : migration 0003 + buckets privés ; Edge register-server/review-identity ; Flutter signup + CIN/selfie + invitations ; owner ajout par code + assignation tables ; écran admin revue identité ; FCM.
✔ Vérif : CIN dupliqué rejeté ; code invalide ne fuite rien ; push app fermée ; commande routée au serveur assigné ; owner ne peut PAS lire `id-verifications`.

**Phase 3 — Paiements & fidélité (~3 sem)** : migration 0005 ; Edge payments-init + webhooks (sandbox **Konnect d'abord**) ; écran paiement (ma part/libre/cash) ; incitation login Google avant paiement (merge invité) ; points ; `settle_cash` Flutter ; notation ; dashboard enrichi.
✔ Vérif : webhook → `paid` auto → ledger 50/25/25 exact au millime ; webhook rejoué 2× → zéro double crédit ; split 2 convives → `partial` puis `paid` ; anonyme → 0 point.

**Phase 4 — Extensions (~4 sem, parallélisables)** : jeux + récompenses ; messagerie realtime web+Flutter ; CV serveur ; thème par restaurant (CSS variables lues de `restaurant_themes`) ; abonnements + billing-cron + factures ; historique + export CSV ; PWA finalisée (offline shell, Web Push).
✔ Vérif : limite quotidienne jeux ; rachat décrémente stock+ledger ; message → push <2 s ; thème appliqué sans redéploiement ; CSV cohérent dashboard ; Lighthouse PWA ≥90.

Dépendances : P1 bloque tout ; P2 requiert P1 ; P3 requiert P1 (et bénéficie de P2) ; P4 modulaire.

---

## 8. Risques & questions ouvertes

1. **PSP tunisiens** : Konnect = meilleure sandbox → commencer là ; interface `PspAdapter` commune ; fallback cash permanent.
2. **Vérification identité** : manuelle (équipe Guesto) au début ; purge des images CIN après approbation à trancher ; pepper en secret Edge.
3. **Vidéo obligatoire** : coût storage/egress (limiter 60 Mo/45 s, compression client, CDN post-MVP) ; confirmer que la règle vaut aussi pour les boissons.
4. **Part cagnotte des invités anonymes** : non créditée (défaut) — alternative : crédit rétroactif si création de compte en cours de session.
5. **Purge des comptes anonymes** orphelins (>30 j sans commande, pg_cron).
6. **Table sans serveur assigné** à l'envoi : fallback broadcast aux serveurs actifs ? à décider en P2.
7. **Web Push iOS** exige l'installation A2HS — le suivi realtime en foreground doit suffire côté client.
8. **Paiement des abonnements owner** : marquage manuel acceptable au lancement.

## Fichiers critiques (à créer)
- `supabase/migrations/0004_orders.sql` — machine à états + RPC (cœur du produit)
- `supabase/migrations/0009_rls_policies.sql` — RLS, dont invisibilité owner avant `confirmed`
- `supabase/migrations/0005_payments_loyalty.sql` — payments, ledger, `settle_order` 50/25/25
- `apps/web/middleware.ts` — session SSR + guard `/admin`
- `apps/serveur/lib/features/orders/` — réception realtime + confirmation en salle
