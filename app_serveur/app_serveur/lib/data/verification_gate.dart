import 'dart:async';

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
    // Borne de temps : sans elle, une connexion qui n'aboutit pas laisse
    // l'appel en suspens indéfiniment et l'écran de démarrage tourne sans fin.
    // L'appelant traite le `TimeoutException` — c'est le seul cas où l'on ne
    // sait vraiment rien, et où deviner une route serait pire que d'attendre.
    final v = await ServerRepo.instance.myVerification().timeout(
      const Duration(seconds: 8),
    );
    if (v.isVerified) return '/home';
    if (v.awaitingReview || v.isRejected) return '/verify-pending';
    return '/verify';
  } on TimeoutException {
    // Laissé remonter : l'appelant propose de réessayer. Renvoyer une route
    // par défaut enverrait un serveur déjà vérifié refaire son dossier.
    rethrow;
  } catch (_) {
    // Base joignable mais réponse en erreur : on ne bloque pas le serveur sur
    // un écran mort.
    return '/verify';
  }
}
