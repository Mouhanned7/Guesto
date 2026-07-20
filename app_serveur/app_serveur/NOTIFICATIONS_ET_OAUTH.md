# App Serveur — Notifications & OAuth Google : état et étapes restantes

## 1. Notifications de nouvelles commandes

### Fait (dans l'app, vérifié)
- **Alerte temps réel in-app** : le shell (`lib/navigation/main_shell.dart`) écoute
  `ServerRepo.instance.ordersStream()` (Supabase Realtime). À chaque **nouvelle**
  commande en `pending_confirmation`, un SnackBar « Nouvelle commande · Table X »
  s'affiche, et l'onglet **Tables** porte un **badge** avec le nombre de commandes
  à confirmer. Fonctionne tant que l'app est ouverte (premier plan).

### Reste à faire — notifications **push** (app fermée / arrière-plan)
Supabase n'envoie pas de push nativement. Chaîne à mettre en place :
1. **iOS** : compte Apple Developer + clé **APNs** ; **Android** : projet **Firebase (FCM)**.
2. Ajouter `firebase_messaging` (Android/iOS) au projet Flutter, demander la permission,
   récupérer le **device token** et le stocker (ex. table `device_tokens(profile_id, token)`).
3. **Edge Function Supabase** déclenchée par un trigger/webhook sur `orders`
   (statut → `pending_confirmation`) qui appelle FCM/APNs avec le token du serveur
   assigné, pour notifier hors premier plan.
4. Côté app : gérer la réception (`onMessage` / `onMessageOpenedApp`) → ouvrir la commande.

## 2. OAuth Google (connexion serveur)

### Fait (dans l'app)
- `Session.signInWithGoogle()` (`lib/data/session.dart`) via
  `signInWithOAuth(OAuthProvider.google, redirectTo: 'io.guesto.serveur://login-callback')`.
- Schéma d'URL de redirection déclaré : **iOS** `ios/Runner/Info.plist` (CFBundleURLTypes)
  et **Android** `AndroidManifest.xml` (intent-filter `io.guesto.serveur`).
- Bouton « Continuer avec Google » branché (dégrade proprement si non configuré).
- Le login écoute `onAuthStateChange` → navigue à l'accueil au retour du deep link.

### Reste à faire — configuration (dashboard, hors code)
1. **Supabase → Authentication → Providers → Google** : activer + renseigner le
   *Client ID / Secret* (obtenus dans Google Cloud Console, OAuth consent + credentials).
2. **Supabase → URL Configuration → Redirect URLs** : ajouter
   `io.guesto.serveur://login-callback`.
3. ⚠️ **Rôle serveur** : une connexion Google crée un profil `role = 'client'` par défaut
   (le trigger `handle_new_user` lit `raw_user_meta_data.role`, absent en OAuth).
   Pour un **serveur**, prévoir soit une promotion de rôle après vérification d'identité,
   soit réserver Google aux comptes serveurs déjà créés/vérifiés.
