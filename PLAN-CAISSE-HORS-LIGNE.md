# Plan — Caisse Guesto hors ligne (Flutter desktop)

> Statut : **plan, rien n'est codé.** Rédigé le 15/11/2026.

## Décisions verrouillées (15/11/2026)

| Sujet | Décision | Conséquence |
|---|---|---|
| Fiscalité | **Voie B** : la caisse Guesto fonctionne à côté d'une caisse homologuée NACEF | La caisse Guesto n'imprime **pas** de ticket fiscal. Elle imprime les bons cuisine et bar, l'addition proforma (avec la mention « Ticket non fiscal ») et les rapports. Le ticket fiscal sort de la caisse homologuée du restaurant. Le chaînage et la numérotation inaltérables restent prévus (§4.9) pour garder la voie A ouverte |
| Client sans Internet | **Option 1, hybride** | La PWA et les QR ne changent pas. En coupure, la commande est saisie par le serveur en réseau local (App Serveur vers la caisse) |
| Matériel | **PC tactile Windows** | Cible de build : `flutter build windows`. Imprimantes ESC/POS réseau (TCP 9100) ou USB, tiroir branché sur l'imprimante. macOS et Linux ne sont pas prioritaires |
| Postes | **Un seul poste par restaurant** | Une caisse = la base locale = le serveur du réseau local. Pas de caisse maître et esclave dans la V1 |

## Ordre de travail (demande du 15/11/2026)

1. **Les fonctions d'abord.** Pendant les étapes 1 à 9, les écrans sont montés avec les composants Material par défaut, sans travail graphique. Seule l'**ergonomie** (taille des touches, nombre d'appuis, raccourcis) est faite dès le départ, car elle conditionne la rapidité.
2. **Le design en dernière étape** (étape 10, §10). Il se pose sur des tokens centralisés, sans toucher à la logique.
3. **Rapidité et efficacité avant tout** : budgets chiffrés et règles techniques au §9, contrôlés à chaque étape.

## 0 bis. La caisse existante : branche `10/9Brache` (vérifiée le 15/11/2026)

**Le dossier local n'est pas à jour.** C'est une copie de `main` (commit `ba4a0ca6` du 29/08/2026), sans Git. Le dépôt GitHub `rzprodcommunity-hue/Guesto` a une branche **`10/9Brache`** en avance de 6 commits sur `main` (dernier commit le 09/09/2026, 110 fichiers modifiés). Elle contient déjà une caisse. **Tout le travail doit partir de cette branche, pas du dossier local.**

**Ce n'est pas du .NET.** Aucun fichier `.sln`, `.csproj` ou `.cs` sur cette branche ni sur les autres. La caisse est une application **Electron** (`app_caisse/`, « Guesto Caisse » 1.1.0 pour Windows).

### Ce que la branche contient

| Pièce | Emplacement | Ce qu'elle fait |
|---|---|---|
| Coque Windows | `app_caisse/src/` (Electron, ~900 lignes) | Affiche le back-office **déployé**. Ajoute l'impression silencieuse par le pilote Windows avec file d'attente sur disque, l'ouverture du tiroir (impulsion ESC/POS en RAW), la mise à jour automatique |
| Écran de vente | `/admin/caisse`, `/admin/caisse/vente`, `EcranVente.tsx`, `CaisseCommande.tsx` | Ouvrir une vente au comptoir, ajouter et modifier des lignes |
| Fond de caisse, X et Z | `supabase/caisse-sessions.sql`, `CaisseSession.tsx` | Ouverture, mouvements d'espèces, rapport X, clôture Z figée et numérotée |
| PIN et journal | `supabase/caisse-pin.sql`, `IdentitePin.tsx`, `ServerPin.tsx` | PIN haché à 4 chiffres, journal `caisse_operations` |
| Remises, offerts, annulations | `supabase/remises-et-annulations.sql` | Gestes tracés |
| Paiements | `paiements-multiples.sql`, `pourboires.sql` | Plusieurs moyens de paiement, partage de note, pourboires |
| Tables | `transfert-tables.sql` | Transfert et regroupement |
| Canaux | `canaux-de-vente.sql` | Sur place, à emporter, livraison |
| TVA | `tva.sql`, `IdentiteFiscale.tsx` | Ventilation HT / TVA / TTC, matricule fiscal |
| Prix | `happy-hour.sql` | Remise horaire automatique |
| Stations | `stations.sql`, `stations-articles-faits.sql`, `/admin/stations`, `/admin/ticket/[commande]` | Routage des lignes par poste (imprimante ou écran) |
| Écran cuisine | `app_cuisine/` (Flutter Android, ~1 900 lignes) | Appairage par code à 6 caractères, assiettes rayées une par une |
| Rupture | `rupture-de-stock.sql` | Marquer un plat indisponible en un geste |
| Passe-plat | `PassePlatQr.tsx`, `passe_plat_scan.dart` | QR scanné par l'App Serveur |

### Ce qui manque encore

- **Le hors-ligne.** La coque charge le site Vercel et toute la logique vit dans des fonctions SQL côté Supabase. Sans Internet, la caisse ne vend pas. `main.js` bascule vers un écran de secours `src/hors-ligne/index.html` qui montre la carte enregistrée, mais **ce fichier n'est pas dans la branche** : en coupure, la fenêtre resterait vide.
- **Le réseau local.** L'App Serveur et l'écran cuisine parlent tous deux à Supabase, jamais à la caisse.
- **Le vrai stock.** Pas d'ingrédients, de recettes, de fournisseurs ni d'inventaire. « Rupture de stock » ne fait que basculer `is_available`.

Je n'ai pas vérifié si ces patchs SQL sont appliqués en production, ni testé la caisse Electron.

### Ce que ça change pour ce plan

1. **Le périmètre fonctionnel est déjà défini et en partie écrit.** Les fonctions du §4 qui figurent dans le tableau ci-dessus ne sont plus à concevoir, elles sont à **porter** en local. Restent à concevoir : le stock complet (§4.5), la synchronisation et le réseau local.
2. **Le coût principal est le portage des règles.** Elles sont écrites en SQL PostgreSQL (`caisse_ouvrir_vente`, `caisse_rapport`, `caisse_cloturer`, `encaisser`…, environ 4 000 lignes de patchs). SQLite ne les exécute pas : la caisse hors ligne doit les réécrire en Dart et rester strictement alignée avec elles, sinon le Z local et le Z cloud divergent.
3. **Le schéma cloud existe.** Le patch `caisse-hors-ligne.sql` (§5.2) se réduit aux colonnes de synchronisation, à `caisse_push` et aux tables de stock. Les tables locales reprennent les noms existants (`caisse_sessions`, `caisse_mouvements`, `caisse_operations`, `stations`), pas ceux proposés au §5.1.
4. **`app_cuisine` existe déjà en Flutter** : on lui ajoute la source LAN, on ne crée pas de nouvel écran cuisine.
5. **Choix d'impression déjà fait et motivé** : pilote Windows plutôt qu'ESC/POS brut en USB (qui impose WinUSB et Zadig sur chaque poste). La caisse Flutter garde ce choix : impression par le pilote (`printing`), RAW seulement pour le tiroir et les imprimantes réseau.

### Résultat de l'étape 0 (15/11/2026)

L'inventaire complet est dans [`caisse_reference/INVENTAIRE-REGLES-SQL.md`](caisse_reference/INVENTAIRE-REGLES-SQL.md), les cas de test dans [`caisse_reference/cas-de-test.json`](caisse_reference/cas-de-test.json). Ce qu'il change dans ce plan :

- **Les règles de montants sont de simples fonctions pures** (total, TVA, répartition d'une note, prix, happy hour, rapport de caisse). Elles se portent en premier et se testent sans base de données.
- **Les droits sont minces** : tout serveur actif peut remiser, offrir ou annuler, et le PIN n'attribue que l'acte, sans limite d'essais. Les « permissions fines » du §4.6 sont du travail neuf.
- **Les variantes et suppléments ne sont pas vendables en caisse** aujourd'hui : leur prix est composé côté Next.js, pas en SQL. La caisse locale devra les gérer.
- **Le trigger de transition écrase les horodatages avec `now()`** : sans adaptation, la synchronisation efface les heures réelles des commandes de la caisse (point 17 de l'inventaire).
- **Six fonctions existent en plusieurs versions** et on ne sait pas laquelle tourne en production. Une requête de lecture (inventaire, §3) le dit en une minute : à lancer avant l'étape 1.
- **Plusieurs comportements sont suspects** (TVA sans frais de livraison, parts de note qui ne somment pas au total, points de fidélité sur prix plein). Il faut décider quoi reproduire avant d'écrire le Dart.

### Flutter ou Electron : la question est rouverte

| | A. Nouvelle caisse Flutter desktop (votre demande) | B. Garder la coque Electron et la rendre hors ligne |
|---|---|---|
| Écrans | À refaire en Flutter | Réutilisés |
| Règles métier | Réécrites en Dart, partagées avec l'App Serveur et `app_cuisine` | Réécrites en JavaScript, dans le processus Electron |
| Base locale et serveur LAN | drift + shelf | SQLite + serveur HTTP Node dans Electron |
| Difficulté propre | Deux caisses à maintenir tant que l'ancienne vit | Les écrans sont des composants serveur Next.js avec Server Actions : ils ne tournent pas hors ligne tels quels, il faut les réécrire côté client |
| Rapidité | Native, pas d'aller-retour serveur | Bonne une fois en local, plus lourde en mémoire |

Dans les deux cas les règles sont à réécrire hors de PostgreSQL : c'est le gros du travail, et il ne dépend pas du choix. Je garde **A (Flutter)** comme vous l'avez demandé. Elle met les règles dans un seul paquet Dart utilisé par la caisse, l'App Serveur et l'écran cuisine. La caisse Electron reste en service pour les restaurants connectés jusqu'à ce que la caisse Flutter la remplace.

## 0. Ce qui existe dans le dossier local (copie de `main`, en retard sur la branche)

J'ai cherché une caisse hors ligne dans le dépôt et **il n'y en a pas** :

- aucune base locale : ni `drift`, `sqflite`, `isar` ou `hive` dans `app_serveur/pubspec.yaml` ;
- aucun serveur local ni découverte réseau : ni `shelf`, `HttpServer`, mDNS ou `bonsoir` ;
- aucune table de stock, d'ingrédients, de session de caisse ou de rapport Z dans `supabase/*.sql`. Le seul « stock » est `is_available` / `out_of_stock` sur `products`.

La seule trace est un commentaire dans `app_client_backoffice/src/lib/qr-config.ts`. Il explique qu'on peut mettre une IP LAN dans le QR **pour une démo**, avec Next.js lancé sur un PC. Ce n'est pas un mode hors ligne : les Server Actions appellent quand même Supabase dans le cloud.

**Ce qu'on peut réutiliser :**

- le modèle de données (`orders`, `order_items`, variantes, suppléments, `payments`, `points_transactions`) ;
- le cycle de commande et ses horodatages ;
- `server-creates-order.sql`, qui permet déjà au serveur de saisir une commande ;
- les sons ;
- les modèles Dart de `app_serveur/lib/models/`.

**Le travail principal :** `ServerRepo` (1 734 lignes, 53 méthodes `Future`/`Stream`) parle **directement** à Supabase. Il faut le placer derrière une interface pour qu'il puisse aussi parler à la caisse.

---

## 1. ⚠️ Deux décisions à prendre AVANT de coder

### 1.1 Fiscalité tunisienne : homologation NACEF

Ce que disent mes recherches (presse et éditeurs, voir les sources en bas) :

- L'arrêté du 14/10/2025 (JORT) rend la caisse enregistreuse obligatoire dans la consommation sur place :
  - 1er novembre 2025 : restaurants touristiques, salons de thé, cafés de 2e et 3e catégorie ;
  - **1er juillet 2026 : toutes les personnes morales** ;
  - 1er juillet 2028 : personnes physiques.
- Le logiciel doit être **homologué** (portail `homologation.nacef.tn`).
- Il fonctionne avec un **module de données fiscales** qui :
  - rend les données inaltérables ;
  - les transmet à la plateforme du ministère, en temps réel ou périodiquement ;
  - fait apparaître ses identifiants sur le ticket.
- Hors ligne, les éditeurs décrivent un fonctionnement en mémoire tampon, avec envoi au retour du réseau. **Le délai officiel n'a pas été trouvé** : il faut lire le cahier des charges.
- Amende : 100 à 500 TND par facture papier, plafonnée à 50 000 TND.

**Conséquence.** Une caisse Guesto qui imprime des tickets clients **doit être homologuée**, sinon le restaurant reste en infraction. Deux voies :

- **A — Guesto devient éditeur de caisse homologuée.** Il faut obtenir le cahier des charges NACEF, intégrer le module fiscal et passer l'homologation. C'est long, mais c'est un argument commercial fort.
- **B — « Caisse de gestion » à côté d'une caisse homologuée.** La caisse Guesto gère la commande, la cuisine, le stock et les rapports. Le ticket fiscal sort de la caisse homologuée existante, par export ou par passerelle.

Le plan technique ci-dessous convient aux deux voies. Le module fiscal (§8, étape 9) est une pièce qu'on branche ; on la conçoit dès le départ pour que l'inaltérabilité tienne.

### 1.2 Le client (PWA) sans Internet : par où passe-t-il ?

L'App Client est en Next.js avec des Server Actions. **Elle ne peut pas tourner sans le cloud.** Le QR imprimé encode `https://www.guesto-service.com/t/<jeton>`, et ce code ne se corrige plus après impression. Trois options :

| Option | Principe | Pour | Contre |
|---|---|---|---|
| **1. Hybride (recommandée)** | Le convive continue d'utiliser sa 4G, vers le cloud. La caisse récupère les commandes cloud dès qu'elle a du réseau. Si le restaurant est coupé, **le serveur saisit la commande** sur l'App Serveur, en LAN. | QR inchangés, aucune pièce nouvelle côté client | Commande client impossible si la caisse **et** le convive sont tous deux sans réseau |
| 2. Mini-app client servie par la caisse | La caisse sert une app web statique (Flutter web) sur `http://guesto.local`. Un Wi-Fi invité avec portail captif y redirige. | 100 % local | Deuxième app client à maintenir. Pas de HTTPS, donc pas de push. mDNS `.local` peu fiable sur Android. Nouveaux QR ou portail captif obligatoire |
| 3. Option 2 + DNS local | Le routeur du restaurant redirige `www.guesto-service.com` vers la caisse | QR inchangés | Certificat HTTPS impossible en local, ce qui provoque une erreur navigateur. À exclure |

---

## 2. Architecture cible

```
                     ┌──────────────── Cloud (quand Internet) ───────────────┐
                     │  Supabase (Postgres, Auth, Storage)  +  back-office   │
                     │  App Client PWA (4G du convive)                       │
                     └───────────────▲───────────────────────────────────────┘
                                     │ sync (outbox ↑ / curseurs ↓), HTTPS
┌────────────────────────────────────┴──────────────────────────────────────┐
│  CAISSE — Flutter desktop (Windows d'abord, macOS/Linux ensuite)          │
│  • SQLite via drift   = SOURCE DE VÉRITÉ du restaurant                    │
│  • Serveur local shelf : REST + WebSocket   (port 8787, LAN uniquement)   │
│  • Annonce mDNS  _guesto._tcp  (bonsoir)    → découverte automatique      │
│  • Imprimantes ESC/POS (TCP 9100 / USB), tiroir-caisse, afficheur client  │
└───────────▲───────────────────────▲───────────────────────▲───────────────┘
            │ Wi-Fi local           │                       │
   App Serveur (Flutter)     Écran cuisine (KDS)     Imprimantes cuisine/bar
   mode LAN ⇄ mode cloud     (Flutter, même API)
```

**Principes :**

1. **La caisse fait autorité** pour tout ce qui se passe en salle : commandes, paiements, caisse, stock. Le cloud n'en est qu'une **réplique** qui alimente le back-office, le superadmin et les points.
2. **Le cloud fait autorité** pour la configuration : menu, photos, thème, serveurs liés. Ces données descendent vers la caisse.
3. **Tous les identifiants sont des UUID générés sur place**, donc aucune collision à la synchronisation.
4. **Les événements sont en append-only** (`order_events`, `stock_movements`, `cash_movements`). On rejoue des événements au lieu d'écraser des lignes, ce qui supprime presque tous les conflits.

---

## 3. Structure du code

```
packages/guesto_core/        # Dart pur, partagé caisse ↔ app serveur ↔ KDS
  lib/models/                # déplacés depuis app_serveur/lib/models
  lib/protocol/              # DTO JSON de l'API LAN + messages WebSocket
  lib/order_workflow.dart    # transitions légales (miroir de enforce_order_transition)
  lib/money.dart             # millimes entiers (TND à 3 décimales), jamais de double

app_caisse/                  # NOUVEAU projet Flutter desktop
  lib/db/                    # drift : tables, DAO, migrations
  lib/sync/                  # outbox, pull par curseurs, état de connexion
  lib/lan/                   # serveur shelf, routes, WebSocket, mDNS, appairage
  lib/hardware/              # ESC/POS, tiroir, afficheur client, douchette
  lib/fiscal/                # chaînage de hash, numérotation, export / module NACEF
  lib/screens/               # salle, prise de commande, encaissement, caisse, stock…

app_serveur/app_serveur/
  lib/data/server_repository.dart  → devient une interface ServerDataSource
  lib/data/sources/supabase_source.dart   # code actuel, déplacé
  lib/data/sources/lan_source.dart        # nouveau : HTTP + WebSocket vers la caisse
```

**Paquets prévus** (à vérifier sur pub.dev au moment de démarrer) :

- base locale : `drift`, `sqlite3_flutter_libs`
- serveur local : `shelf`, `shelf_router`, `shelf_web_socket`
- découverte réseau : `bonsoir` (mDNS)
- impression : `esc_pos_utils_plus`, plus un socket TCP brut vers le port 9100
- divers : `pdf`/`printing` (rapports A4), `window_manager`, `desktop_multi_window` (afficheur client), `fl_chart`, `crypto` (chaînage), `supabase_flutter` (déjà utilisé)

---

## 4. Fonctions de la caisse (périmètre complet)

Légende : 🟢 MVP · 🟡 V2 · 🔵 V3

### 4.1 Prise de commande
- 🟢 Plan de salle (tables, statuts libre / occupée / addition) éditable par glisser-déposer
- 🟢 Modes : sur place, à emporter, livraison, table « En ligne » existante
- 🟢 Grille produits tactile par catégorie, recherche, variantes et suppléments (tables existantes), notes par article
- 🟢 Envoi en cuisine **par suite** (entrées, plats, desserts) et « réclamer la suite »
- 🟢 Respect du cycle `pending_confirmation → confirmed → preparing → served → paid`, y compris `skip_server_confirmation` / `skip_ready_step`
- 🟡 Transfert d'articles ou de table, fusion de tables, nombre de couverts
- 🟡 Menus et formules (entrée + plat + dessert à prix fixe), happy hour, prix par période
- 🔵 Commandes programmées, précommande

### 4.2 Encaissement
- 🟢 Espèces avec calcul du rendu, carte (montant reporté du TPE), paiement mixte
- 🟢 Partage d'addition : par article, par convive (`order_participants`), en parts égales
- 🟢 Remises (% ou montant) et offerts, **avec motif et autorisation par PIN manager**
- 🟢 Annulation d'article après envoi en cuisine : motif obligatoire, tracée, compte comme perte de stock
- 🟡 Ticket restaurant, chèque, points Guesto (`points-payment.sql`), crédit client (compte débiteur)
- 🟡 Pourboires (part du serveur), avoirs et remboursements
- 🔵 TPE intégré (montant envoyé au terminal) selon le fournisseur bancaire

### 4.3 Impression et matériel
- 🟢 Ticket client ESC/POS (logo, TVA, mentions légales), addition proforma, duplicata
- 🟢 **Routage des bons** : chaque catégorie va vers une imprimante (cuisine, bar, pizza…)
- 🟢 Ouverture du tiroir-caisse (impulsion ESC/POS via l'imprimante)
- 🟡 Écran cuisine (KDS) sur tablette en LAN : minuteurs, « prêt », rappel
- 🟡 Afficheur client (second écran) : total et rendu monnaie
- 🟡 Douchette code-barres (émulation clavier) pour la vente au comptoir

### 4.4 Gestion de caisse
- 🟢 Ouverture de session avec fond de caisse, plusieurs caisses ou tiroirs
- 🟢 Entrées et sorties d'espèces avec motif (achat urgent, dépôt banque)
- 🟢 **Clôture aveugle** : on compte par coupure (billets et pièces TND), puis l'écart s'affiche
- 🟢 **Rapport X** (lecture en cours de service) et **rapport Z** (clôture définitive, numéroté, non modifiable)
- 🟡 Clôture mensuelle et annuelle (cumuls Z)

### 4.5 Stock
- 🟢 Ingrédients et articles, unités et conversions (kg → g, bouteille → cl)
- 🟢 **Fiches techniques** (recette par produit et variante) : la vente déstocke automatiquement
- 🟢 Seuil d'alerte. Un ingrédient à 0 rend le produit **indisponible** (`is_available`), et cette disponibilité est synchronisée vers le menu client
- 🟡 Fournisseurs, bons de commande, réception (avec prix d'achat, donc coût moyen pondéré)
- 🟡 Inventaire physique (comptage, puis écart et ajustement), pertes et casse, transferts
- 🟡 Coût matière par produit, marge, ratio food cost
- 🔵 Prévision d'achat d'après les ventes, plusieurs dépôts ou établissements

### 4.6 Personnel et sécurité
- 🟢 Connexion par **PIN** (rapide, hors ligne). Rôles : caissier, serveur, manager, owner
- 🟢 Permissions fines : remise, annulation, réouverture, ouverture du tiroir sans vente, rapport Z
- 🟢 **Journal d'audit** inaltérable (qui, quoi, quand, avant et après)
- 🟡 Pointage (arrivée et départ), heures travaillées, ventes par serveur

### 4.7 Clients et fidélité
- 🟡 Fiche client, historique, crédit. Les points Guesto existants sont crédités à la synchronisation
- 🔵 Livraison : adresse, livreur, frais

### 4.8 Rapports
- 🟢 Chiffre d'affaires par jour, heure, produit, catégorie, serveur et mode de paiement
- 🟢 TVA collectée par taux, remises, offerts, annulations
- 🟡 Marges, stock valorisé, export CSV et PDF, envoi du Z par e-mail à la synchronisation
- Le back-office web garde ses tableaux de bord, alimentés par la réplique cloud

### 4.9 Fiscalité et conformité
- 🟢 **TVA par produit**, configurable et jamais en dur (même règle que la commission). Prix TTC affichés
- 🟢 Numérotation continue des tickets, **chaînage de hash** (chaque ticket inclut le hash du précédent), aucune suppression possible, seulement des annulations
- 🟢 Mentions du ticket : raison sociale, matricule fiscal, date et heure, numéro, détail de la TVA
- 🔵 Module fiscal NACEF (voie A) ou passerelle vers la caisse homologuée (voie B)
- 🔵 Facture B2B au format TEIF, si le restaurant facture des entreprises (exigence distincte)

### 4.10 Exploitation
- 🟢 Sauvegarde SQLite automatique (horaire et à chaque Z), avec restauration
- 🟢 Indicateur de synchronisation (en ligne / hors ligne / N éléments en attente)
- 🟡 Mise à jour automatique de la caisse (même principe que `LIVRAISON.md`)

---

## 5. Base de données

### 5.1 Locale (drift, SQLite)
On reprend les tables utiles du cloud, avec trois colonnes en plus partout :

- `updated_at` : sert au curseur de pull ;
- `deleted_at` : suppression douce ;
- `origin_device` : appareil d'origine.

On y ajoute :

```
sync_outbox(id, entity, entity_id, op, payload_json, created_at, attempts, last_error)
sync_cursors(entity, last_pulled_at)
devices(id, name, kind[caisse|serveur|kds], token_hash, paired_at, last_seen)
order_events(id, order_id, type, from_status, to_status, actor_id, at, payload)
cash_sessions(id, register_id, opened_by, opened_at, opening_float, closed_by,
              closed_at, counted_json, expected, difference, z_number)
cash_movements(id, session_id, type[in|out|sale|refund], amount, reason, actor_id, at)
fiscal_receipts(id, number, order_id, total_ttc, vat_json, prev_hash, hash, printed_at)
ingredients(id, name, unit, stock_qty, alert_qty, avg_cost, supplier_id)
recipes(product_id, variant_id, ingredient_id, qty)
stock_movements(id, ingredient_id, type[sale|purchase|waste|adjust|transfer], qty, unit_cost, ref, at)
suppliers, purchase_orders, purchase_order_lines, stock_counts
staff_pins(profile_id, pin_hash, role, permissions_json)
audit_log(id, actor_id, action, entity, entity_id, before_json, after_json, at, hash)
```

Montants en **millimes entiers** (`int`) : 12,500 TND = `12500`. Cela évite les erreurs d'arrondi, et la base cloud en `numeric(10,3)` se convertit sans perte.

### 5.2 Cloud (Supabase) : nouveau patch `supabase/caisse-hors-ligne.sql`
À écrire **idempotent**, avec une section « Vérification » finale, comme l'exige le CLAUDE.md.

- Créer les mêmes tables de stock, de caisse et fiscales, avec RLS `is_owner_of(restaurant_id)`.
- Ajouter `updated_at` et `deleted_at` sur les tables synchronisées, avec un trigger `touch_updated_at`.
- `orders.origin` (`cloud` | `caisse`) et `orders.device_id`.
- **`assign_order_number()`** (`prod-fixes.sql`) doit **respecter un numéro déjà fourni** par la caisse. Sinon le numéro du ticket imprimé et celui du cloud divergent. Solution proposée : séries distinctes, `C-000123` pour la caisse, l'ancien compteur pour le cloud.
- RPC `caisse_push(device_id, batch jsonb)` en `security definer`. Elle vérifie que l'appareil est appairé au restaurant, puis applique le lot **dans une transaction**. Elle est idempotente par `outbox.id`, ce qui permet de rejouer un lot sans dommage.
- `enforce_order_transition` : les événements rejoués arrivent dans l'ordre et passent donc les contrôles. On conserve les horodatages d'origine (`confirmed_at`…), sans `now()`.
- `notify_order_lifecycle` : **ne pas renvoyer** de push pour des événements anciens rejoués, par exemple avec un drapeau `meta.replayed`.

---

## 6. Synchronisation

**Montée (caisse → cloud).** Chaque écriture locale passe par **une transaction** qui écrit la donnée et ajoute une ligne dans `sync_outbox`. Une boucle de fond fonctionne ainsi :

- dès qu'Internet répond, elle envoie des lots de 100 à `caisse_push` ;
- en cas d'échec, elle réessaie avec un délai exponentiel ;
- une ligne en échec répété est mise de côté et signalée dans l'interface, sans bloquer la file.

**Descente (cloud → caisse).** Pour chaque table de configuration (menu, catégories, variantes, tables, serveurs liés, thème) :

- on lit `select … where updated_at > curseur order by updated_at` ;
- on stocke localement ;
- on avance le curseur.

En plus, on s'abonne au Realtime quand on est en ligne pour réagir tout de suite. Les **commandes nées dans le cloud** (convive en 4G) descendent par le même chemin et deviennent locales.

**Règles de conflit :**

| Donnée | Gagnant |
|---|---|
| Menu, prix, photos, thème | Cloud (édités dans le back-office) |
| Disponibilité produit | Dernier horodatage (le stock caisse peut la couper) |
| Commandes nées en caisse, paiements, caisse, Z | Caisse (le cloud n'écrit jamais dessus) |
| Commande née dans le cloud et modifiée des deux côtés | Événements rejoués, et seule la transition légale suivante est acceptée. Un événement refusé est signalé au caissier |
| Mouvements de stock | Aucun conflit (append-only, le stock = la somme) |

Les **photos produits** sont mises en cache sur le disque de la caisse et servies aux appareils du LAN via `/media/...`.

---

## 7. Réseau local (caisse ⇄ App Serveur ⇄ KDS)

- **Découverte.** La caisse annonce `_guesto._tcp` en mDNS. L'App Serveur la trouve sans saisie, avec une IP manuelle en secours (certains routeurs bloquent le multicast).
- **Appairage.** La caisse affiche un QR qui contient l'adresse et un code à usage unique. Le téléphone du serveur le scanne et reçoit un jeton d'appareil, dont la caisse ne garde que le hash.
- **Identification du serveur.** Par PIN sur la caisse. Il n'y a pas de connexion Supabase en LAN : un compte est relié à son `profile_id` au premier appairage fait en ligne.
- **API REST.** Elle reprend 1 pour 1 les méthodes de `ServerRepo` : `GET /tables`, `GET /orders?table=`, `POST /orders`, `POST /orders/:id/transition`, `POST /orders/:id/items`, `GET /menu`, `POST /chat/...`.
- **WebSocket `/ws`.** La caisse diffuse `order.updated`, `order.created`, `notification`. Cela remplace Realtime et `_liveStream`. Les **sons** sont choisis par le même titre de notification qu'aujourd'hui, donc `notification_sounds.dart` ne change pas.
- **Bascule dans l'App Serveur.**
  - Si une caisse est appairée et joignable, on passe par le LAN, même quand Internet fonctionne : une seule source de vérité.
  - Sinon (restaurant sans caisse Guesto), on reste sur le mode Supabase actuel, ce qui ne casse rien pour les clients existants.
- **Sécurité.** HTTP en clair sur le LAN, avec un jeton signé sur chaque requête et le port limité au sous-réseau privé. On envisagera un TLS auto-signé épinglé plus tard.
- **Push hors ligne.** OneSignal a besoin d'Internet. En LAN, l'App Serveur doit garder le WebSocket ouvert : service au premier plan sur Android (notification persistante « Guesto connecté à la caisse »), et le son est joué localement.

---

## 8. Feuille de route

| Étape | Contenu | Estimation (1 dev) |
|---|---|---|
| 0 | ✅ **Fait le 15/11/2026.** Branche clonée, règles SQL inventoriées, 43 cas de calcul + 78 scénarios écrits dans [`caisse_reference/`](caisse_reference/INVENTAIRE-REGLES-SQL.md). Il en sort **19 points à trancher** et une vérification à faire en production (versions des fonctions) | 1 sem |
| 1 | `packages/guesto_core` : modèles, money en millimes, order_workflow, **règles de caisse portées du SQL** (vente, remises, encaissement, TVA, X/Z). L'App Serveur l'utilise **sans changer de comportement** | 3 sem |
|   | ↳ **Fait le 15/11/2026** : [`packages/guesto_core`](packages/guesto_core/README.md) (Dart pur, 109 tests verts, `dart analyze` propre) : arrondi et millimes, total, TVA, répartition de note, prix et happy hour, calcul du rapport X/Z, cycle et parcours de commande, gardes de remise / annulation / encaissement / canal / PIN. Les 43 cas de référence passent en Dart comme en Python. **Pas encore fait** : brancher l'App Serveur sur ce paquet (aucun fichier de `app_serveur` n'a été touché), ni le stockage (étape 2) |
| 2 | `app_caisse` squelette : drift, PIN, plan de salle, prise de commande, encaissement espèces/carte | 3 sem |
|   | ↳ **Socle fait le 15/11/2026** dans [`caisse_locale/`](caisse_locale/README.md) (le dossier `app_caisse/` est la coque Electron existante) : base drift, PIN avec limite d'essais, salle, vente, remises, annulations, encaissement espèces/carte avec rendu ou pourboire. `flutter analyze` propre, 42 tests verts (dépôts + parcours d'écrans). **Non vérifié** : aucune compilation Windows ni macOS (Xcode incomplet sur ce Mac, pas de Windows), l'interface n'a jamais été affichée à l'écran, seulement testée par `flutter_test`. **Reste de l'étape** : partage de note, variantes et suppléments, plan de salle éditable, persistance du compteur d'essais PIN |
| 3 | Impression ESC/POS, routage cuisine/bar, tiroir, ouverture et clôture, rapports X/Z | 2 sem |
|   | ↳ **Fait le 15/11/2026** dans [`caisse_locale/`](caisse_locale/README.md) : rapport X, clôture Z figée (clôture aveugle, comptage par billets), mouvements d'espèces, encodeur ESC/POS, file d'impression persistante avec réessais, routage cuisine/bar par catégories, addition proforma NON FISCALE (voie B), tiroir-caisse. `flutter analyze` propre, 98 tests verts. **Non vérifié** : aucun octet n'a été envoyé à une vraie imprimante, ni le tiroir testé, ni l'interface affichée sur Windows. **Reste** : transport USB/pilote Windows, écran de configuration des postes, bon d'annulation après envoi, sélecteur d'imprimante |
| 4 | Sync cloud : patch SQL, outbox, `caisse_push`, curseurs, cache des médias | 3 sem |
|   | ↳ **Fait le 15/11/2026, avec une grosse réserve** : patch [`supabase/caisse-hors-ligne.sql`](supabase/caisse-hors-ligne.sql) (envoi par lot, tirage de la configuration et des commandes, suppression des notifications pendant un rejeu, PIN du responsable) et moteur Dart dans [`caisse_locale/lib/sync/`](caisse_locale/README.md) (28 tests contre un cloud fictif). **Le SQL n'a jamais été exécuté et le client Supabase n'a jamais parlé à un vrai serveur.** Décision structurante : on ne redéfinit pas `enforce_order_transition` (plusieurs versions en production) ; on avance le statut par transitions légales puis on réécrit les horodatages. Découverte : `order-cancellation.sql` autorise `served → cancelled`, `guesto_core` a été aligné. **Reste** : jouer le patch sur un projet de test, rejouer les cas de `caisse_reference` contre le vrai SQL, cache des photos produits, préfixe des numéros de ticket |
| 5 | Serveur LAN + mDNS + appairage. `ServerDataSource` dans l'App Serveur, avec ses deux implémentations | 3 sem |
| 6 | Stock : ingrédients, fiches techniques, déstockage, alertes, indisponibilité auto | 2 sem |
| 7 | Stock V2 : fournisseurs, achats, inventaire, pertes, coût matière | 2 sem |
| 8 | Partage d'addition, transferts et fusions, remises avec autorisation, audit, KDS, afficheur client | 3 sem |
| 9 | Voie B : addition proforma « non fiscale », export des ventes vers la caisse homologuée (CSV ou passerelle selon le modèle), chaînage pour une future voie A | 1 sem (+ passerelle selon le fournisseur) |
| **10** | **Design** (§10) : thème Guesto, composants habillés, états vides, animations courtes, relecture écran par écran | 2 sem |

**MVP utilisable en salle = étapes 0 à 5, environ 15 semaines**, avec une interface sobre non habillée.

Chaque étape se termine par la mesure des budgets de rapidité du §9. Une étape qui les dépasse n'est pas terminée.

**Tests indispensables.** Le dépôt n'en a aucun, mais ici on manipule de l'argent :

- tests unitaires sur money, workflow, sync et chaînage fiscal ;
- scénario « coupure Internet de 4 h en plein service, puis retour » rejoué automatiquement.

---

## 9. Rapidité et efficacité

### 9.1 Budgets à tenir (PC tactile d'entrée de gamme, base de 2 ans de ventes)

| Action | Budget |
|---|---|
| Appui sur un produit → ligne visible dans le ticket | < 50 ms |
| Ouverture d'une table | < 100 ms |
| Changement de catégorie, recherche produit | < 50 ms |
| Validation d'un encaissement → tiroir ouvert, impression lancée | < 300 ms |
| Envoi en cuisine → bon parti vers l'imprimante | < 500 ms |
| Démarrage à froid → écran de PIN | < 3 s |
| Commande saisie sur l'App Serveur → visible sur la caisse (LAN) | < 300 ms |

Ces chiffres sont des objectifs que je propose, pas des normes. Ils se mesurent en build `release` sur le matériel cible, jamais en debug.

### 9.2 Règles techniques

- **Rien ne bloque l'interface.** La base drift tourne dans un isolate séparé. L'impression, la synchronisation et le serveur LAN aussi. Un caissier ne voit jamais de sablier pour une opération locale.
- **SQLite réglé pour beaucoup de petites écritures** : `journal_mode=WAL`, `synchronous=NORMAL`, requêtes préparées, index sur `orders(table_id, status)`, `order_items(order_id)`, `stock_movements(ingredient_id, at)`.
- **Menu en mémoire.** Catégories, produits, variantes, suppléments et prix sont chargés au démarrage et rafraîchis à la synchronisation. La grille produits ne lit jamais la base à l'appui.
- **Écriture optimiste.** La ligne apparaît dans le ticket tout de suite, la transaction suit. En cas d'échec (rare, en local), la ligne est retirée avec un message.
- **Stock sans recalcul.** `ingredients.stock_qty` est tenu à jour par chaque mouvement, on ne refait jamais la somme de l'historique à l'affichage.
- **Rapports pré-agrégés.** Des cumuls par jour sont mis à jour à chaque vente : le rapport X s'affiche sans parcourir tous les tickets.
- **Impression en file d'attente.** Un bon qui échoue (imprimante éteinte, plus de papier) reste en file, est signalé et peut être redirigé vers une autre imprimante. Il ne bloque pas la vente.
- **Images.** Vignettes produits redimensionnées une fois et gardées sur disque. Mode « sans photos » (texte et couleur par catégorie) pour les cartes longues et les machines lentes.
- **Synchronisation discrète.** Lots en tâche de fond, jamais pendant une transaction d'encaissement, avec une priorité basse.
- **Archivage.** Les commandes de plus de N mois, déjà synchronisées, passent dans une base d'archive pour que la base active reste petite.

### 9.3 Ergonomie de rapidité (faite dès l'étape 2, pas au design)

- **Écran de vente en trois zones fixes** : ticket en cours d'un côté, catégories et produits au centre, actions en bas. Rien ne se déplace d'une vente à l'autre.
- **Touches larges** : 56 px au minimum, 64 px de préférence. Le bouton « Encaisser » est le plus gros de l'écran, « Annuler » est petit et éloigné.
- **Peu d'appuis** : un appui pour ajouter un produit, un appui sur la ligne pour +1, la fenêtre de variantes ne s'ouvre que si le produit en a.
- **Encaissement espèces rapide** : boutons « Montant exact », et billets tunisiens (5, 10, 20, 50 TND), le rendu s'affiche tout de suite.
- **Catégories limitées à l'écran** (5 à 7 visibles), produits les plus vendus en premier, onglet « Favoris ».
- **Clavier et douchette** : pavé numérique pour les quantités, raccourcis (F-touches) pour encaisser, envoyer en cuisine, rechercher. Un caissier entraîné doit pouvoir travailler sans toucher l'écran.
- **PIN à 4 chiffres** pour changer d'utilisateur en moins de 2 secondes, sans fermer la vente en cours.
- **Pas d'animation de transition** entre les écrans de vente, pas de confirmation pour les actions réversibles. Confirmation seulement pour l'irréversible (clôture Z, annulation après envoi).

---

## 10. Design (dernière étape)

### 10.1 Ce qu'on prépare dès le début, sans y passer de temps

- Un fichier `app_caisse/lib/theme/caisse_tokens.dart` regroupe couleurs, rayons, tailles de texte et espacements. **Aucun écran n'écrit une couleur ou une taille en dur.** Pendant les étapes 1 à 9, ces tokens ont des valeurs neutres.
- Les composants récurrents (touche produit, ligne de ticket, carte de table, pavé numérique, bouton d'action) sont des widgets partagés dès leur première utilisation.

Avec ces deux règles, l'étape 10 change l'apparence de toute la caisse en modifiant les tokens et une douzaine de widgets, sans toucher aux écrans ni à la logique.

### 10.2 Direction, alignée sur les apps existantes

La caisse reprend le système sombre de l'App Serveur (`app_serveur/lib/theme/app_colors.dart`), lui-même aligné sur la maquette HTML du dépôt. La salle voit ainsi la même chose sur la caisse et sur les téléphones.

| Élément | Valeur reprise |
|---|---|
| Accent | `#F4682E`, dégradé vers `#F8964F`, réservé à l'action principale (Encaisser, Envoyer) |
| Fond / zones profondes | `#0E1116` / `#080A0D` |
| Cartes / relief | `#171C23` / `#232A33` |
| Texte principal / secondaire | `#E6EAF0` / `#AEB6C0` |
| Succès / attention / danger | `#5FCF8A` / `#FFD27A` / `#DC7474` |
| Police | Poppins, **embarquée dans l'app** (pas de téléchargement `google_fonts` : la caisse est hors ligne) |
| Rayons | 14 à 18 px sur les cartes et les touches, comme le back-office |

Un thème clair (crème `#FAF9F5`, encre `#17131C`, du back-office) est prévu en option, pour les salles très lumineuses et les terrasses.

### 10.3 Règles propres à une caisse

- **Couleur = information.** Statut des tables : libre (neutre), occupée (accent), addition demandée (ambre), prête (vert). Mêmes couleurs que les badges de l'App Serveur.
- **Couleur par catégorie** sur les touches produits (réglable par le restaurant), pour retrouver un produit par sa position et sa couleur plutôt qu'en lisant.
- **Lisibilité à un mètre** : total du ticket en très grand, chiffres à largeur fixe pour que les colonnes de prix ne bougent pas, contraste élevé.
- **Libellés identiques aux autres apps** : `served` s'affiche « Prête », convive sans compte `client_anonyme`.
- **Sons identiques** (`commande_a_confirmer.mp3`, `pret.mp3`, `appel_paiement.mp3`), copiés depuis `app_serveur/assets/sounds/`. C'est un quatrième dossier à garder synchronisé.
- **Animations** : 100 à 150 ms au plus, uniquement pour confirmer un appui. Jamais sur le chemin de la vente.
- **Tailles d'écran** : 1024×768 (caisses 15 pouces anciennes), 1366×768 et 1920×1080. La grille produits adapte son nombre de colonnes, les trois zones restent.

### 10.4 Déroulé de l'étape 10

1. Renseigner les tokens et habiller les widgets partagés.
2. Relecture écran par écran sur le matériel cible, aux trois tailles.
3. États vides, erreurs et hors-ligne (bandeau de synchronisation, imprimante absente).
4. Second écran client et tickets imprimés (logo, mise en page).
5. Nouvelle mesure des budgets du §9 : le design ne doit rien ralentir.

---

## 11. Points ouverts

0. **Récupérer la branche `10/9Brache` en local** (clone Git) avant toute ligne de code : le dossier actuel est en retard.
0 bis. S'il existe vraiment une caisse .NET ailleurs que sur GitHub, la fournir : je ne l'ai trouvée ni dans le dépôt ni sur cette machine.
0 ter. Vérifier en base quels patchs caisse de la branche sont appliqués en production.

Tranchés : voie fiscale, option client, matériel, nombre de postes (voir « Décisions verrouillées » en tête).

Restent :

1. Taux de TVA et mentions de l'addition proforma à faire valider par un expert-comptable tunisien.
2. Modèles d'imprimantes réellement utilisés par les restaurants pilotes (Epson, Xprinter…) : à tester tôt.
3. Voie B : quelles caisses homologuées sont en place chez les restaurants pilotes, et savent-elles importer des ventes ? À défaut, le caissier ressaisit le total.

---

## Sources

- Fonctions POS : [Owner.com](https://www.owner.com/blog/restaurant-pos-system-features), [Lightspeed](https://www.lightspeedhq.com/pos/restaurant/features/), [TouchBistro](https://www.touchbistro.com/point-of-sale-us), [Bepoz](https://www.bepoz.com/restaurant-pos), [Lavu](https://lavu.com/7-essential-pos-features-for-restaurant-profit-growth/)
- Sync Flutter : [PowerSync](https://powersync.com/), [exemples PowerSync](https://docs.powersync.com/intro/examples), [syncitron](https://pub.dev/packages/syncitron)
- Ergonomie de caisse : [dev.pro — 10 tactiques UX pour un POS](https://dev.pro/insights/designing-a-pos-system-ten-user-experience-tactics-that-improve-usability/), [Shopify — POS UI](https://www.shopify.com/retail/pos-ui), [Cashdesk — tailles de touches](https://solutioncentre.cashdesk.nl/button-sizes-functions-and-configuration-guide), [standard UI POS restaurant (convention d'équipe, pas une norme)](https://skills.sh/peterbamuhigire/skills-web-dev/pos-restaurant-ui-standard)
- Performance : [drift — isolates et plateformes natives](https://drift.simonbinder.eu/platforms/vm), [PowerSync — comparatif des bases Flutter, mode WAL](https://powersync.com/blog/flutter-database-comparison-sqlite-async-sqflite-objectbox-isar), [temps de démarrage WinForms / WPF](https://www.mrlacey.com/2025/07/how-much-does-start-up-time-matter-when.html)
- Fiscalité Tunisie : [La Presse — caisses obligatoires](https://www.lapresse.tn/2025/10/15/restauration-cafes-salons-de-the-les-caisses-enregistreuses-deviennent-obligatoires-en-tunisie/), [La Presse — grand chambardement](https://www.lapresse.tn/2025/11/06/caisses-enregistreuses-facturation-electronique-le-grand-chambardement-fiscal-tunisien/), [Webdo — homologation](https://www.webdo.tn/fr/actualite/national/tunisie-fiscalite-lancement-du-systeme-dhomologation-des-caisses-enregistreuses/385862/), [Webdo — calendrier](https://www.webdo.tn/fr/actualite/national/tunisie-caisses-enregistreuses-obligatoires-qui-est-concerne-et-quel-calendrier/385666/), [Ecotous](https://ecotous.tn/cafes-restaurants-salons-de-the-la-tunisie-passe-aux-caisses-enregistreuses/), [WebManagerCenter](https://www.webmanagercenter.com/2025/11/04/555113/tunisie-caisses-enregistreuses-fiscales-letat-branche-les-cafes-et-restaurants-au-controle-automatique/), [Gastevo (éditeur)](https://gastevo.com/blog/caisse-enregistreuse-tunisie-prix-comparatif-2026)

## État au 15/11/2026 (fin de la passe « tout le code »)

| Étape | Code | Exécuté ? |
|---|---|---|
| 0, 1 | écrits | ✅ tests verts (guesto_core, 130) |
| 2, 3 | écrits | ✅ tests verts |
| 4 (synchro) | écrit | ✅ moteur testé contre un cloud fictif ; ❌ SQL jamais joué |
| 5 (réseau local) | serveur, client, App Serveur, App Cuisine | ✅ serveur + client testés de bout en bout (HTTP/WebSocket/UDP réels) ; ❌ écrans des deux apps jamais lancés |
| 6, 7 (stock) | écrit | ✅ dépôt testé (26 tests) ; ❌ écrans non lancés |
| 8 (partage, transferts, droits, annulation…) | écrit | ✅ dépôts testés ; ❌ écrans non lancés |
| 9 (voie B : export CSV, rapports) | écrit | ✅ dépôt testé ; ❌ écrans non lancés |
| 10 (design) | **volontairement non fait** | — |

**Décisions par défaut « pratique tunisienne »** (à faire valider par un expert-comptable) : TVA des frais de livraison au taux par défaut du restaurant (19 %) ; parts de note qui somment exactement au total (plus fort reste) ; points de fidélité sur le montant payé, taux configurables ; une note payée se rembourse (avoir) au lieu de se défaire, remboursement réservé aux responsables ; remise de ligne qui suit la quantité ; happy hour qui franchit minuit rattaché au jour de son début ; PIN avec limite d'essais persistante ; numéros de ticket de la caisse préfixés `C-`.

**Après le dernier test exécuté, ont été écrits sans exécution** : synchro du stock/remboursements/produits, SQL (`caisse-hors-ligne.sql` étendu, `decisions-tunisie.sql`), tous les écrans de la caisse sauf PIN/salle/encaissement, les modes réseau local des deux apps mobiles, et les tests correspondants. Voir [`A-FAIRE.md`](A-FAIRE.md).
