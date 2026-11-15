# Guesto Caisse locale (Flutter desktop)

Caisse de restaurant **hors ligne** : base SQLite locale (drift), règles métier de [`packages/guesto_core`](../packages/guesto_core). Nom de dossier `caisse_locale` : `app_caisse/` est la coque **Electron** existante, qui continue de tourner pour les restaurants connectés.

## État (étapes 2 à 9 du plan)

| Fait | Fichier |
|---|---|
| Schéma local (13 tables aux noms du cloud), dates en UTC texte ISO | `lib/data/base.dart`, `build.yaml` |
| PIN bcrypt, **limite d'essais** (5 échecs → 60 s) | `lib/data/personnel_depot.dart` |
| Carte en mémoire, prix effectif (offre, happy hour) | `lib/data/catalogue.dart` |
| Vente, lignes, remises, annulation, canal, cycle de commande | `lib/data/commandes_depot.dart` |
| Encaissement (espèces, carte…), pourboire, annulation de règlement | `lib/data/encaissement_depot.dart` |
| Session de caisse : fond, mouvements d'espèces, **rapport X**, **clôture Z figée** et numérotée, clôture aveugle | `lib/data/session_depot.dart`, `lib/ui/menu_caisse.dart` |
| Documents (bon de poste, **addition proforma non fiscale**, rapports X/Z, test) → octets **ESC/POS** CP858 | `lib/impression/` |
| **File d'impression persistante** : réessais 3/10/30/60 s, ordre gardé par imprimante, duplicata, abandon | `lib/data/impression_depot.dart` |
| **Routage cuisine/bar** par catégories de poste ; un plat ajouté après l'envoi ne réimprime que la différence | `lib/data/tickets_depot.dart` |
| **Tiroir-caisse** : ouverture automatique sur règlement en espèces (réglable), ouverture manuelle journalisée | `lib/data/impression_depot.dart` |
| Écran de la file d'impression, aperçu des tickets | `lib/ui/ecran_impression.dart`, `lib/ui/apercu.dart` |
| Écrans : PIN, salle, vente, encaissement (rendu / pourboire) | `lib/ui/` |
| **Synchronisation** : file d'envoi par commande (idempotent), tirage de la configuration (instantané + version), tirage des commandes des convives (curseur) | `lib/sync/moteur_sync.dart`, `boucle_sync.dart`, `serialisation.dart` |
| Contrat avec le cloud + client Supabase + connexion du responsable | `lib/sync/cloud_api.dart`, `supabase_cloud_api.dart`, `liaison_cloud.dart` |
| Pastille d'état (à jour / n à envoyer / hors ligne) et boîte « Liaison au cloud » | `lib/ui/dialogue_liaison.dart` |
| Jetons de design neutres (le design vient à l'étape 10) | `lib/theme/caisse_tokens.dart` |

### Ajouts de la dernière passe — ⚠️ ÉCRITS, NON EXÉCUTÉS

Le code et les tests ci-dessous ont été écrits **sans être compilés ni lancés** (consigne du 15/11/2026). La dernière exécution complète (165 tests, puis stock, gestion et réseau local) précède ces ajouts. Voir [`A-FAIRE.md`](../A-FAIRE.md) pour les vérifier.

| Fonction | Fichier |
|---|---|
| Droits par rôle (serveur / caissier / responsable / propriétaire), autorisation ponctuelle par PIN | `guesto_core/droits.dart`, `lib/data/*_depot.dart`, `lib/ui/outils.dart` |
| Remboursement d'une note payée (Z, TVA, caisse), partage de note (par convive, parts égales), déplacer / regrouper, variantes et suppléments, bon d'annulation | `encaissement_depot.dart`, `commandes_depot.dart`, `tickets_depot.dart` |
| Stock : ingrédients, fiches techniques, réceptions (coût moyen pondéré), pertes, inventaire, rupture automatique, coût matière | `stock_depot.dart`, `ui/ecran_stock.dart` |
| Rapports (jour, produit, catégorie, serveur, moyen, heure), historique, export CSV pour la caisse homologuée | `rapports_depot.dart`, `ui/ecran_rapports.dart`, `ui/ecran_historique.dart` |
| Gestion locale : carte, tables, personnel, postes d'impression, réglages, sauvegarde horaire, pointage | `admin_depot.dart`, `sauvegarde_depot.dart`, `pointage_depot.dart`, `ui/ecran_gestion.dart` |
| Imprimante USB Windows (partage), bon d'annulation | `impression/transport_windows.dart` |
| **Réseau local** : serveur HTTP + WebSocket, appairage par code, PIN, découverte UDP, écran cuisine | `lan/serveur_lan.dart`, `appareils_depot.dart`, `packages/guesto_lan` |
| Synchro : remboursements, stock, disponibilité des produits | `sync/moteur_sync.dart` |
| **App Serveur** : « Mode salle hors ligne » | `app_serveur/app_serveur/lib/lan/` |
| **App Cuisine** : « Mode réseau local » | `app_cuisine/lib/lan/` |

**Pas encore** : écran client (second écran), fiche client et crédit, TPE intégré, QR d'appairage (le code s'affiche en chiffres), mise à jour automatique de la caisse, stock, partage de note, variantes et suppléments, configuration des postes d'impression depuis l'interface (aujourd'hui en base), bon d'**annulation** après envoi en cuisine, impression par le pilote Windows (USB).

### Synchronisation : ce qui est vrai et ce qui ne l'est pas

- **Le moteur est testé** (28 tests) contre un **cloud fictif** qui respecte le contrat : envoi idempotent après réponse perdue, panne réseau, élément refusé, ordre des dépendances, configuration, pagination.
- **Le SQL n'a jamais été exécuté** : [`supabase/caisse-hors-ligne.sql`](../supabase/caisse-hors-ligne.sql) est écrit mais ni parsé ni joué (aucun Postgres, et l'installation d'un analyseur SQL a été refusée). À jouer d'abord sur un projet de TEST, puis lancer sa section « Vérification ». **Le client Supabase réel (`supabase_cloud_api.dart`) n'a donc jamais parlé à un vrai serveur.**
- Le patch ne touche pas à `enforce_order_transition` : il avance le statut par transitions légales (points et commission se déclenchent) puis réécrit les horodatages réels.
- La caisse fait autorité pour ses commandes ; le cloud pour la configuration. Une commande du cloud qui porte des changements locaux non envoyés **garde** ses changements.
- **Limites connues** : les numéros de ticket de la caisse et ceux du cloud peuvent coïncider à l'écran (séries distinctes, à préfixer) ; le jeton de reconnexion est stocké en clair dans la base locale (à confier au trousseau du système) ; `servers.pin_hash` ne couvre pas le rôle « manager » (inexistant dans le cloud) ; les PIN se définissent dans le back-office, pas sur la caisse.

### Impression : ce qui est vrai et ce qui ne l'est pas

- Les octets ESC/POS sont **testés** (accents CP858, coupe, impulsion du tiroir `1B 70 00 19 FA`) mais **aucun n'a été envoyé à une vraie imprimante**.
- Seuls deux transports existent : **réseau** (`tcp:192.168.1.50:9100`) et **mémoire** (essais). Une imprimante **USB** sous Windows demande soit un pilote RAW, soit un transport dédié : non fait. Le choix de la coque Electron (pilote Windows plutôt qu'ESC/POS brut, pour éviter WinUSB/Zadig) reste à reprendre ici.
- Configuration : table `stations` (`imprimante` = `tcp:hôte:port`), réglage `imprimante_caisse` pour l'addition, les rapports et le tiroir.

## Règles d'architecture

- Toute écriture métier = **une transaction** : donnée + total recalculé + journal (`caisse_operations`) + `sync_outbox`. Un geste refusé n'écrit rien.
- Les gardes viennent de `guesto_core` ; les messages d'erreur sont ceux du SQL.
- Montants en **millimes entiers**, jamais de `double`.
- Aucun écran n'écrit une couleur ou une taille en dur.

## Commandes

```bash
cd caisse_locale
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # après tout changement de base.dart
flutter analyze
flutter test        # 128 tests : dépôts, impression, X/Z, synchronisation, parcours d'écrans
flutter run -d windows   # (ou macos / linux) ; données de démo en mode debug
```

PIN de démonstration (mode debug, base vide) : Gérant `1234`, Inès `2222`, Sami `1111`.

## Décisions provisoires, à confirmer

- **Commande payée d'avance** : une note soldée qui atteint « Prête » passe aussitôt `paid` (trouvaille n° 11 de l'inventaire).
- **Canal invalide à l'ouverture d'une vente** : erreur, au lieu d'être avalé comme le fait le SQL (n° 6).
- **Clôture Z** : réservée aux rôles `owner` et `manager`, sans blocage s'il reste des notes ouvertes (comme le SQL, trouvaille n° 16) : l'écran avertit seulement.
- **Limite d'essais du PIN** : nouvelle règle (n° 13). Le compteur est en mémoire, à persister avant mise en service.
- Les comportements suspects du SQL restent reproduits tels quels et signalés en commentaire (voir `caisse_reference/INVENTAIRE-REGLES-SQL.md`).
