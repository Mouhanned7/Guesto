# Ce qu'il reste à faire de votre côté

> Rédigé le 15/11/2026. Le code de la caisse hors ligne est **écrit** ; une partie n'a **jamais été lancée**. Cette liste dit quoi vérifier, dans quel ordre, et ce que seul vous pouvez faire.

## 1. Vérifier que tout compile et que les tests passent (30 minutes)

Rien de ce qui suit n'a été exécuté depuis la dernière série de tests verts : synchro du stock, remboursements, tous les écrans de gestion, le mode réseau local des deux apps mobiles, et leurs tests. **Il y aura des erreurs de compilation** (le code a été écrit sans compilateur) : c'est normal, elles se corrigent vite, dans cet ordre.

```bash
cd packages/guesto_core && dart pub get && dart analyze && dart test
```
```bash
cd packages/guesto_lan && dart pub get && dart analyze
```
```bash
cd caisse_locale && flutter pub get && dart run build_runner build --delete-conflicting-outputs && flutter analyze && flutter test
```
```bash
cd app_serveur/app_serveur && flutter pub get && flutter analyze
```
```bash
cd app_cuisine && flutter pub get && flutter analyze
```

Si quelque chose casse, renvoyez-moi la sortie de la commande : je corrige. Les fichiers à regarder en premier, car ils sont les plus gros et jamais compilés : `caisse_locale/lib/ui/ecran_stock.dart`, `ecran_gestion.dart`, `ecran_vente.dart`, `app_serveur/app_serveur/lib/lan/`, `app_cuisine/lib/lan/`.

## 2. Voir la caisse à l'écran

- **Mac** : installer **Xcode complet** (App Store), puis
  ```bash
  sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
  sudo xcodebuild -runFirstLaunch
  cd caisse_locale && flutter run -d macos
  ```
- **Windows** (le vrai matériel cible) : sur un PC Windows avec Flutter et Visual Studio (charge de travail « Développement Desktop C++ »), `cd caisse_locale && flutter run -d windows`. **C'est le seul moyen de valider l'impression USB et le tiroir.**
- Code PIN de démonstration (mode debug, base vide) : Gérant `1234`, Inès `2222`, Sami `1111`.

## 3. Le cloud (Supabase) : le SQL n'a JAMAIS été exécuté

1. Créez un **projet Supabase de TEST** (jamais la production d'abord).
2. Jouez, **dans cet ordre exact** (le dernier à redéfinir une fonction l'emporte ; plusieurs fichiers en redéfinissent, voir `caisse_reference/INVENTAIRE-REGLES-SQL.md` §3). Sautez ceux qui sont déjà appliqués :
   1. `schema.sql`, `prod-fixes.sql`, `backoffice.sql` (la base)
   2. `ajouts-a-valider.sql`
   3. `caisse-sessions.sql`, puis `caisse-pin.sql`
   4. `tva.sql`
   5. `remises-et-annulations.sql`
   6. `paiements-multiples.sql`, puis `pourboires.sql`
   7. `stations.sql`, puis `stations-articles-faits.sql`
   8. `canaux-de-vente.sql`
   9. `cuisine-ajouts-apres-service.sql`
   10. `edition-lignes-caisse.sql`, puis `happy-hour.sql` (et `offre-a-la-une.sql` si pas déjà joué : `happy-hour.sql` lit `products.promo_price`)
   11. `caisse-vente.sql`, `transfert-tables.sql`, `rupture-de-stock.sql`

   Si une ligne échoue avec « relation … n'existe pas », c'est qu'un fichier plus haut dans cette liste manque : jouez-le, puis relancez celui qui a échoué (tous sont idempotents).
3. Puis [`supabase/caisse-hors-ligne.sql`](supabase/caisse-hors-ligne.sql), lancez sa section « Vérification » (tout doit afficher `true`).
4. Puis [`supabase/decisions-tunisie.sql`](supabase/decisions-tunisie.sql). **Avant** de le jouer en production : lisez les fonctions en place (`pg_get_functiondef`), il en redéfinit six (voir son en-tête).
5. Lancez la requête de [`caisse_reference/INVENTAIRE-REGLES-SQL.md`](caisse_reference/INVENTAIRE-REGLES-SQL.md) §3 pour savoir quelles versions des fonctions tournent réellement.
6. Définissez le PIN du responsable : `select definir_pin_proprietaire('<uuid restaurant>', '1234');` (connecté en tant que propriétaire).
7. Sur la caisse : menu → **Liaison au cloud** → adresse Supabase + clé publique + e-mail du propriétaire.

## 4. Du vrai matériel

- Une **imprimante à tickets ESC/POS** : réseau (`tcp:192.168.1.50:9100`) ou USB partagée sous Windows (`win:NOM_DU_PARTAGE`). Réglage : Gestion → Postes d'impression / Réglages. Imprimez le ticket de test.
- Un **tiroir-caisse** branché sur l'imprimante (port « DK »).
- Deux **téléphones Android** : un avec l'App Serveur, un avec l'App Cuisine, sur le même Wi-Fi que la caisse. Sur la caisse : menu → Appareils → Appairer. Le Wi-Fi du restaurant doit être **protégé par mot de passe** : le réseau local est en HTTP clair.

## 5. Des décisions qui ne sont pas techniques

- **Expert-comptable tunisien** : faire valider les valeurs par défaut que j'ai choisies (TVA 19 % sur les frais de livraison, taux de TVA de vos produits, mentions de l'addition). Ce sont des **hypothèses**, pas des règles que j'ai vérifiées.
- **Homologation NACEF** : la caisse imprime une addition « non fiscale ». Le ticket fiscal doit sortir d'une caisse **homologuée** (voie B). Décidez si Guesto vise l'homologation (voie A) : c'est une démarche à part, auprès du ministère des Finances.
- **Points de fidélité** : les taux par défaut sont 4 % / 2 % / 2 % du montant payé. Dites si ce sont les bons.
- **Rôles** : le cloud ne connaît que « propriétaire » et « serveur ». « Caissier » et « responsable de salle » existent sur la caisse seulement. À décider : les créer aussi dans le cloud ?

## 6. À savoir avant de mettre en service

- **Rien n'est commité** dans Git. `git status` montre les dossiers nouveaux : `caisse_locale/`, `packages/`, `caisse_reference/`, les deux fichiers SQL, `PLAN-CAISSE-HORS-LIGNE.md`, ce fichier.
- Le **jeton de reconnexion au cloud** est stocké en clair dans la base locale (à confier au trousseau du système).
- Le **QR d'appairage** n'existe pas : le code s'affiche en chiffres.
- Les **photos des produits** ne sont pas mises en cache sur la caisse (elle n'affiche que des textes).
- La découverte automatique des caisses utilise la **diffusion UDP**, pas mDNS : si le routeur isole les appareils, saisissez l'adresse affichée par la caisse.
- Le **design** est volontairement laissé tel quel (étape 10 du plan).
- Il reste hors périmètre : écran client (second écran), fiche client et crédit, TPE intégré, mise à jour automatique de la caisse.
