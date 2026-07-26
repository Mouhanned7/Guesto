import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import 'package:app_serveur/data/session.dart';

/// Notifications push de l'App Serveur (OneSignal).
///
/// Reçoit les alertes envoyées par l'Edge Function `push-notification` :
/// nouvelle commande sur une table assignée, demande d'encaissement, décision
/// de vérification d'identité.
///
/// ⚠️ RENSEIGNER L'APP ID ci-dessous (tableau de bord OneSignal → Settings →
/// Keys & IDs). Tant qu'il est vide, le service ne fait rien : l'app
/// fonctionne normalement, simplement sans push.
class PushService {
  PushService._();

  /// App ID OneSignal — identique à celui des apps web (même projet).
  /// Surchargeable au build : --dart-define=ONESIGNAL_APP_ID=xxxx
  static const appId = String.fromEnvironment(
    'ONESIGNAL_APP_ID',
    defaultValue: 'cca86234-8df6-48a2-a7ab-51ce0b567045',
  );

  static bool get enabled => appId.isNotEmpty;

  static bool _started = false;

  /// À appeler une fois au démarrage (après Supabase.initialize).
  static Future<void> init() async {
    if (!enabled || _started) return;
    _started = true;
    try {
      OneSignal.initialize(appId);
      // La permission est demandée à la connexion (cf. [linkCurrentUser]) :
      // au tout premier lancement, l'écran de login n'a encore rien à notifier.
      OneSignal.Notifications.addClickListener((event) {
        debugPrint('Push ouvert : ${event.notification.additionalData}');
      });
    } catch (e) {
      debugPrint('OneSignal indisponible : $e');
    }
  }

  /// Rattache l'appareil au serveur connecté : l'Edge Function cible les
  /// notifications par `external_id` = uuid Supabase du profil.
  static Future<void> linkCurrentUser() async {
    if (!enabled) return;
    final id = Session.serverId;
    if (id == null) return;
    try {
      await OneSignal.login(id);
      // Demande la permission maintenant : le serveur vient de se connecter,
      // l'intérêt des alertes de commande est évident.
      await OneSignal.Notifications.requestPermission(true);
    } catch (e) {
      debugPrint('Rattachement OneSignal impossible : $e');
    }
  }

  /// Détache l'appareil à la déconnexion — sinon le serveur suivant sur ce
  /// téléphone recevrait les alertes du précédent.
  static Future<void> unlink() async {
    if (!enabled) return;
    try {
      await OneSignal.logout();
    } catch (e) {
      debugPrint('Détachement OneSignal impossible : $e');
    }
  }
}
