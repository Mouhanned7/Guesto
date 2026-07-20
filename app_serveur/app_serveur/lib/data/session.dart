import 'package:supabase_flutter/supabase_flutter.dart';

/// Accès centralisé à la session serveur courante et aux actions d'auth.
class Session {
  Session._();

  static SupabaseClient get client => Supabase.instance.client;

  static User? get user => client.auth.currentUser;
  static bool get isLoggedIn => client.auth.currentSession != null;

  /// UUID du serveur connecté (= id du profil = id de la ligne `servers`).
  static String? get serverId => user?.id;

  /// Schéma de redirection OAuth (déclaré dans iOS Info.plist / Android manifest).
  static const oauthRedirect = 'io.guesto.serveur://login-callback';

  /// Connexion email / mot de passe.
  static Future<void> signIn(String email, String password) async {
    await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Connexion OAuth Google (ouvre le navigateur, la session revient par deep link).
  /// ⚠️ Nécessite : provider Google activé dans le dashboard Supabase + l'URL
  /// `io.guesto.serveur://login-callback` ajoutée aux redirections autorisées.
  static Future<bool> signInWithGoogle() {
    return client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: oauthRedirect,
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
  }

  /// Inscription serveur : crée le compte auth (role=server dans les métadonnées,
  /// lu par le trigger handle_new_user) puis la fiche `servers`.
  static Future<void> signUpServer({
    required String email,
    required String password,
    required String fullName,
    required String cin,
    String? phone,
  }) async {
    final res = await client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'role': 'server', 'full_name': fullName, 'phone': ?phone},
    );
    final uid = res.user?.id;
    if (uid == null) return;
    // Fiche serveur — unique_server_id est généré par trigger (SRV-XXXX).
    // Nécessite une session active (RLS insert : id = auth.uid()). Si la
    // confirmation e-mail est exigée, la fiche sera créée à la 1re connexion.
    if (client.auth.currentSession != null) {
      await client.from('servers').insert({
        'id': uid,
        'id_number_hash': cin.replaceAll(RegExp(r'\s+'), '').toUpperCase(),
        'unique_server_id': '', // trigger generate_server_code le remplit
        'verification_status': 'pending',
      });
    }
  }

  static Future<void> signOut() => client.auth.signOut();
}
