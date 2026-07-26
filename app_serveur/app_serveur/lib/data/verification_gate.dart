import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/data/session.dart';

/// Route d'entrée d'un serveur connecté, selon l'avancement de son dossier
/// d'identité. Aucun serveur n'accède à l'espace de travail (`/home`) avant
/// que l'ÉQUIPE GUESTO (superadmin) n'ait vérifié sa CIN et son selfie.
///
///   pas de session ............................ /login
///   fiche absente ou pièces manquantes ........ /verify        (photographier)
///   pièces envoyées, en cours de contrôle ..... /verify-pending (attente)
///   refusée ................................... /verify-pending (à refaire)
///   vérifiée .................................. /home
Future<String> verificationRoute() async {
  if (!Session.isLoggedIn) return '/login';
  try {
    final v = await ServerRepo.instance.myVerification();
    if (v.isVerified) return '/home';
    if (v.awaitingReview || v.isRejected) return '/verify-pending';
    return '/verify';
  } catch (_) {
    // Réseau/base injoignable : on ne bloque pas le serveur sur un écran mort.
    return '/verify';
  }
}
