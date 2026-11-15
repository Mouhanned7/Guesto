# Plan de test complet — Caisse Guesto sur Windows

Branche : `caisse-hors-ligne`. À jouer dans l'ordre : chaque partie suppose la précédente.
Cochez au fur et à mesure ; notez toute anomalie avec : écran, geste, résultat attendu, résultat obtenu.

## 0. Matériel et préparation

| Besoin | Détail |
|---|---|
| PC | Windows 10/11 64 bits, idéalement écran tactile |
| Outils | Flutter (canal stable), Visual Studio 2022 avec « Développement Desktop en C++ », Git |
| Réseau | Un routeur local (SANS internet pour la partie 9), PC et téléphones sur le même Wi-Fi |
| Téléphones | 1 Android avec l'App Serveur, 1 avec l'app Cuisine (ou 2 serveurs) |
| Matériel (optionnel) | imprimante ticket ESC/POS (réseau ou Windows), tiroir-caisse, 2e imprimante cuisine |
| Cloud (partie 10) | Projet Supabase **de test**, SQL passés dans l'ordre de `A-FAIRE.md` |

```bash
git checkout caisse-hors-ligne
cd caisse_locale
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run -d windows
flutter build windows --release
```

- [ ] `flutter analyze` : « No issues found »
- [ ] `flutter test` : tout passe (272 tests attendus)
- [ ] `flutter run -d windows` ouvre la caisse sans erreur
- [ ] `flutter build windows --release` produit `build\windows\x64\runner\Release\guesto_caisse.exe`
- [ ] L'exe lancé hors de Visual Studio / VS Code démarre aussi (DLL présentes)

Données de démo : PIN Gérant `1234`, Inès (caissier) `2222`, Sami (serveur) `1111`.

## 1. Démarrage, PIN et rôles

- [ ] Premier lancement : écran de PIN affiché, base créée (dossier Documents de l'utilisateur)
- [ ] PIN faux ×1 : message en français, pas de plantage
- [ ] PIN faux ×5 : verrouillage temporaire ; **fermer et rouvrir l'appli : le verrou persiste**
- [ ] PIN Sami (serveur) : accès salle/vente, **pas** de clôture, rapports, gestion
- [ ] PIN Inès (caissier) : encaissement, ouverture de caisse ; remise > 10 % demande le code du gérant
- [ ] PIN Gérant : tout accessible
- [ ] « Verrouiller » ramène au PIN depuis la salle et depuis une vente
- [ ] Journal : une action autorisée par le gérant apparaît « · autorisé par … »

## 2. Session de caisse (ouverture, mouvements, clôture)

- [ ] Ouvrir la caisse avec un fond initial (ex. 100 TND)
- [ ] Impossible d'encaisser sans session ouverte (message clair)
- [ ] Mouvement d'espèces : entrée et sortie, **motif obligatoire**
- [ ] Rapport **X** : intermédiaire, ne clôture pas
- [ ] Clôture aveugle : le caissier compte, puis voit l'écart ; le **Z** est figé et numéroté
- [ ] Un serveur ne peut pas clôturer (refus affiché)
- [ ] Impossible de rouvrir ou de modifier un Z clos
- [ ] Z réimprimable (duplicata), sans changer les chiffres

## 3. Prise de commande

- [ ] Salle : plan des tables, état (libre / occupée / à payer)
- [ ] Ouvrir une table, ajouter produits (+/−), note sur une ligne
- [ ] Variantes (ex. glace : tailles) et suppléments (ex. pizza) : le prix suit
- [ ] Produit en rupture : non commandable, signalé
- [ ] Happy hour : prix réduit dans la plage, retour au prix normal hors plage
- [ ] Remise sur ligne et sur commande : calcul exact, droit demandé si insuffisant
- [ ] Changer la quantité d'une ligne remisée : la remise suit la quantité
- [ ] Transférer la commande vers une autre table ; regrouper deux tables
- [ ] Ajouter un convive ; affecter des lignes à un convive
- [ ] Annuler une ligne non envoyée (libre) ; annuler une ligne **déjà envoyée** (motif + bon d'annulation)
- [ ] Total cohérent partout : écran, addition, ticket (au millime)

## 4. Cuisine et bar (impression)

- [ ] « Envoyer en cuisine » : le bouton compte les plats restants puis passe à « Envoyé »
- [ ] Ajouter un plat après envoi : seule la **différence** est envoyée
- [ ] Routage : plats → poste cuisine, boissons → poste bar (par catégorie)
- [ ] Poste « écran » : reçoit les plats, n'imprime rien
- [ ] Poste sans imprimante : refus clair
- [ ] Imprimante débranchée : le bon reste **en file** ; rebranchée, « rejouer » l'imprime
- [ ] Bon d'annulation imprimé sur le bon poste

## 5. Encaissement

- [ ] Addition imprimée : mention **« non fiscal »**, TVA ventilée par taux
- [ ] Espèces : montant remis, **rendu** calculé
- [ ] Garder la monnaie : le surplus devient **pourboire**, pas de rendu
- [ ] Carte, chèque, ticket restaurant (selon la configuration) ; paiement mixte
- [ ] Partage égal entre N personnes : les parts somment **exactement** le total
- [ ] Partage par convive : chacun paie sa part, la note se solde à la dernière
- [ ] Ticket : numéro préfixé `C-`, séquence sans trou
- [ ] Tiroir-caisse s'ouvre à l'encaissement espèces (si matériel)
- [ ] Points de fidélité cumulés sur le montant **réellement payé**
- [ ] Remboursement d'une note payée (avoir) : rapport Z le déduit, TVA retirée au prorata
- [ ] Remboursement > restant remboursable : refusé

## 6. Stock

- [ ] Créer un ingrédient ; définir une recette sur un produit
- [ ] Vente → consommation de stock déduite selon la recette
- [ ] Réception fournisseur (achat) : stock augmente
- [ ] Seuil bas : alerte visible ; stock à 0 → produit passe en rupture
- [ ] Inventaire / ajustement avec motif ; historique des mouvements
- [ ] Remplacer une recette : l'ancienne composition disparaît

## 7. Gestion, rapports, historique

- [ ] Gestion : ajouter produit / catégorie / table ; produit sans photo non publiable côté cloud
- [ ] Personnel : créer un utilisateur, changer son PIN et son rôle
- [ ] Postes d'impression : créer, assigner des catégories
- [ ] Réglages : TVA, taux de points, pourboire, en-tête du ticket
- [ ] Rapports : synthèse du jour (responsable seulement ; caissier refusé), export CSV ouvrable dans Excel
- [ ] Historique : recherche, détail, **duplicata**, remboursement
- [ ] Sauvegardes : création manuelle, automatique, restauration d'une sauvegarde
- [ ] Pointage : arrivée / départ d'un employé

## 8. Réseau local : App Serveur et App Cuisine

À faire avec le PC connecté au Wi-Fi local (internet coupé si possible).

- [ ] Pare-feu Windows : autoriser la caisse en réseau privé (TCP 8787 et UDP 8788 — vérifier les ports dans « Appareils »)
- [ ] Caisse → Appareils : un code d'appairage s'affiche
- [ ] App Serveur → « Mode salle hors ligne » : la caisse est découverte automatiquement, saisie du code, appairage OK
- [ ] Connexion du serveur par son PIN ; il voit la salle et ses tables
- [ ] Le serveur prend une commande : elle apparaît **en direct** sur la caisse, avec notification/son
- [ ] Le serveur n'accède pas aux fonctions réservées (droits identiques à la caisse)
- [ ] Rôle responsable : autorisation par PIN du gérant depuis le téléphone
- [ ] App Cuisine → « Mode réseau local » : appairage, réception des bons, passage « prêt »
- [ ] Marquer prêt en cuisine : la caisse et le serveur sont notifiés
- [ ] Couper le Wi-Fi du téléphone puis le rétablir : reconnexion automatique, rien perdu ni dupliqué
- [ ] Révoquer un appareil depuis la caisse : il est déconnecté et ne peut plus agir
- [ ] Deux téléphones modifient la même commande : pas de doublon de ligne

## 9. Hors ligne total

- [ ] Débrancher internet (le LAN reste) : toutes les parties 2 à 8 fonctionnent
- [ ] Pastille de synchro : indique « hors ligne », sans bloquer
- [ ] Journée complète simulée (≥ 30 commandes, 3 tables simultanées) : aucune lenteur perceptible (< 300 ms par geste)
- [ ] Redémarrage brutal (fin de tâche) en pleine commande : à la réouverture, aucune donnée perdue, total intact
- [ ] Coupure de courant simulée pendant un encaissement : la note est soit payée soit ouverte, jamais à moitié

## 10. Synchronisation cloud (projet Supabase de test)

Pré-requis : `canaux-de-vente.sql` → `caisse-hors-ligne.sql` (+ sa vérification) → `decisions-tunisie.sql`, puis `definir_pin_proprietaire`.

- [ ] Liaison : adresse, clé publishable, e-mail et mot de passe du propriétaire
- [ ] Remontée : commandes, paiements, sessions Z, mouvements, remboursements, stock, ruptures
- [ ] Idempotence : relancer la synchro ne crée aucun doublon (compter les lignes)
- [ ] Une commande du client (PWA) arrive dans la caisse avec son total recalculé
- [ ] Une rupture de produit faite en caisse apparaît dans la PWA
- [ ] Coupure internet pendant l'envoi : reprise sans perte
- [ ] Back-office web : commandes de la caisse visibles, Z conforme à celui de la caisse, aucune notification parasite pour les commandes rejouées
- [ ] Un Z déjà clôturé côté cloud n'est pas réécrit

## 11. Contrôles comptables (avec votre comptable)

- [ ] TVA 19 % sur les frais de livraison : accord ? (hypothèse par défaut)
- [ ] Parts d'une note partagée : somment exactement le total (arrondi au plus grand reste)
- [ ] Points de fidélité (4/2/2 %) sur le montant payé : valider les taux
- [ ] Avoir plutôt qu'annulation d'une note payée : conforme aux usages
- [ ] Ticket « non fiscal » + caisse homologuée NACEF pour le ticket fiscal : confirmer le circuit

## 12. Robustesse et performances

- [ ] 500 produits, 100 tables : navigation fluide
- [ ] Base de plusieurs mois (script de charge) : rapports du mois < 3 s
- [ ] Fermeture et réouverture 20 fois : pas de verrou de base
- [ ] Mémoire stable après 8 h d'ouverture (Gestionnaire des tâches)
- [ ] Écran tactile : tous les boutons utilisables au doigt ; pavé numérique utilisable sans clavier
- [ ] Mise à l'échelle Windows 125 % / 150 % : aucun débordement

## 13. Critères de sortie

La caisse est prête pour un essai en restaurant quand : parties 1 à 9 entièrement cochées, partie 10 cochée sur le projet de test, aucune anomalie bloquante ouverte, et les points de la partie 11 validés par écrit.
