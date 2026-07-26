import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:app_serveur/data/push_service.dart';

/// Accès centralisé à la session serveur courante et aux actions d'auth.
class Session {
  Session._();

  static SupabaseClient get client => Supabase.instance.client;

  static User? get user => client.auth.currentUser;
  static bool get isLoggedIn => client.auth.currentSession != null;

  /// UUID du serveur connecté (= id du profil = id de la ligne `servers`).
  static String? get serverId => user?.id;

  /// Connexion email / mot de passe.
  ///
  /// L'App Serveur n'accepte QUE ce mode : l'identité d'un serveur doit être
  /// contrôlée par l'équipe Guesto (CIN + selfie), ce qu'une connexion Google
  /// ne garantit pas. Aucun OAuth ici.
  static Future<void> signIn(String email, String password) async {
    await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Inscription serveur : crée le compte auth (role=server dans les métadonnées,
  /// lu par le trigger handle_new_user) puis la fiche `servers` en attente de
  /// vérification. Le code SRV-XXXX n'est communiqué qu'après validation par
  /// l'équipe Guesto (superadmin).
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

  /// Déconnexion : on détache d'abord l'appareil des notifications push, sinon
  /// le prochain serveur à se connecter sur ce téléphone recevrait les alertes
  /// destinées au précédent.
  static Future<void> signOut() async {
    await PushService.unlink();
    await client.auth.signOut();
  }
}
