# CLAUDE.md — Projet Guesto

Ce fichier donne à Claude Code le contexte nécessaire pour travailler sur ce projet. Placez-le à la racine du dossier du projet.

## Vue d'ensemble

**Guesto** est une plateforme numérique mutualisée de digitalisation des menus de restaurant. Un client scanne le QR code posé sur sa table, consulte le menu, sélectionne ses produits ; le serveur reçoit une notification, confirme la commande en salle, puis la valide pour l'envoyer en cuisine. Le client peut ensuite créer un compte en un clic (OAuth Google) pour cumuler des points de fidélité et payer en ligne.

Une seule base de données Supabase est partagée par trois applications :
1. **App Client** — PWA Next.js, accessible sans installation via le QR code.
2. **App Serveur** — PWA Next.js installable, utilisée par les serveurs sur leur téléphone.
3. **Back-office Owner** — application web Next.js, utilisée par le propriétaire du restaurant sur ordinateur/tablette.

## Acteurs

| Acteur | Résumé du rôle |
|---|---|
| Client | Scanne le QR, sélectionne des produits, confirme avec le serveur, paie, cumule des points, note le restaurant/serveur |
| Serveur | S'inscrit avec vérification de carte d'identité (ID unique généré), reçoit les invitations d'équipe des owners, reçoit les sélections de produits, confirme en salle, valide vers la cuisine, a un profil "CV" public (établissements, avis, notes) |
| Propriétaire (Owner) | Gère le menu, le thème, les tables, l'équipe de serveurs (invitation par ID), reçoit les commandes confirmées, consulte les analytics, paie un abonnement |
| Équipe Guesto | Opère la plateforme (déploiement, maintenance, relations partenaires, revenus via abonnements/commissions/sponsoring) |

## Workflow clé : cycle de vie d'une commande

1. **Sélection en cours** — le client ajoute des produits au panier (sans compte requis).
2. **En attente de confirmation** — la sélection est envoyée en temps réel (Supabase Realtime) à l'App Serveur de la table concernée.
3. **Confirmée** — le serveur se déplace à la table, vérifie la commande avec le client, puis appuie sur "Confirmer la commande".
4. **En préparation** — la commande apparaît instantanément sur le back-office / l'écran cuisine. Aucune commande n'atteint la cuisine sans cette validation manuelle du serveur.
5. **Servie** — le serveur marque la commande comme livrée.
6. **Payée** — paiement en ligne (Flouci/Konnect/Click to Pay) ou en fin de repas ; statut mis à jour dans le back-office (payée / non payée / partiellement payée).

En parallèle, avant le paiement, un écran invite le client à se connecter avec Google pour créditer ses points de fidélité (compte créé en un clic via Supabase Auth, aucune saisie manuelle).

## Stack technique

- **Frontend** : Next.js (React), les trois interfaces sont développées avec Next.js ; App Client et App Serveur sont des PWA installables (manifest + service worker).
- **Backend (BaaS)** : Supabase — PostgreSQL, API REST auto-générée, Auth (OAuth Google/Facebook/Apple), Realtime (websockets), Storage (photos/vidéos produits, cartes d'identité serveurs).
- **Paiement** : Flouci / Konnect / Click to Pay (Tunisie), intégrés côté Next.js.
- **QR codes** : génération dynamique par table, une par table.
- **Sécurité** : policies RLS Supabase filtrant les données par `restaurant_id` pour le back-office, et par `server_id` pour l'App Serveur.

## Modèle de données (tables Supabase suggérées)

`restaurants`, `tables`, `categories`, `products`, `servers`, `server_restaurant_links` (invitation/statut du lien équipe), `orders`, `order_items`, `payments`, `ratings`, `subscriptions`.

Champs clés :
- `servers` : `id_number_hash` (unique, dérivé de la carte d'identité, pour empêcher les doublons de compte), `unique_server_id` (identifiant communiqué aux owners pour l'invitation).
- `server_restaurant_links` : `server_id`, `restaurant_id`, `status` (en attente / actif), `assigned_tables[]`.
- `orders` : `table_id`, `server_id`, `status` (sélection / en attente de confirmation / confirmée / en préparation / servie / payée), `payment_status`, `total_amount`, `created_at`, `confirmed_at`.

## Modèle économique

- Commission de 8 % sur chaque vente : 50 % cagnotte de points client, 25 % serveur, 25 % Guesto. 1 point = 0,01 TND.
- Abonnements owner : Starter (79 TND/mois), Pro (149 TND/mois), Premium (299 TND/mois).
- Revenus additionnels : marge sur packs de points, commission de 10 % sur conversion des tips, sponsoring (à partir de 100+ restaurants partenaires).
- Ces chiffres sont des hypothèses de départ à valider en phase pilote — ne pas les considérer comme figés.

## Écrans à développer

**App Client** : scan QR → menu multimédia → sélection produits → invitation compte Google → notation restaurant/serveur → historique points → chat réservation.

**App Serveur** : inscription (formulaire + upload carte d'identité + génération ID unique) → invitations d'équipe reçues (accepter/refuser) → réception des commandes en temps réel → confirmation en salle → bouton de validation vers cuisine → profil "CV" (établissements, avis, notes, statistiques).

**Back-office Owner** : connexion → dashboard (KPIs, ventes) → commandes (liste temps réel + détail : produits, serveur, table, statut de paiement) → tables (vue d'ensemble, QR codes) → menu/produits (CRUD) → serveurs (liste équipe, invitation par ID, assignation tables) → personnalisation du thème → abonnement/facturation.

Description détaillée de chaque écran disponible dans `Description_Ecrans_Backoffice_Guesto.md` (à copier dans le dossier du projet si besoin).

## Conventions de développement

- Interface utilisateur et contenus en **français**.
- Un produit ne peut être créé sans au moins une photo (vidéo recommandée).
- Toute commande doit passer par le statut "confirmée" (validation serveur) avant d'apparaître en cuisine — ne jamais court-circuiter cette étape dans le code.
- L'installation de la PWA n'est jamais une condition pour cumuler des points ou commander — elle reste optionnelle.
- Toute nouvelle fonctionnalité touchant les commandes doit respecter les 6 statuts du cycle de vie ci-dessus.

## À faire au démarrage du projet

- Initialiser le projet Next.js et le projet Supabase.
- Créer le schéma SQL (tables ci-dessus + policies RLS).
- Configurer Supabase Auth (Google OAuth) et Supabase Realtime sur la table `orders`.
- Mettre en place la génération de QR code par table.
