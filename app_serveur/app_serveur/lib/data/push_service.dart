import 'package:flutter/material.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import 'package:app_serveur/data/session.dart';
import 'package:app_serveur/screens/orders/order_detail_screen.dart';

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

  /// Navigateur de l'application, nécessaire pour ouvrir un écran depuis un
  /// clic sur une notification — c'est-à-dire hors de l'arbre de widgets.
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  /// Commande à ouvrir dès que l'application est prête.
  ///
  /// Un clic sur une notification peut RÉVEILLER l'app depuis un état fermé :
  /// le clic est alors traité avant que le navigateur n'existe. On mémorise la
  /// cible, et [consumePendingOrder] l'ouvre une fois l'interface montée.
  static String? _pendingOrderId;

  /// À appeler une fois au démarrage (après Supabase.initialize).
  static Future<void> init() async {
    if (!enabled || _started) return;
    _started = true;
    try {
      OneSignal.initialize(appId);
      // La permission est demandée à la connexion (cf. [linkCurrentUser]) :
      // au tout premier lancement, l'écran de login n'a encore rien à notifier.
      OneSignal.Notifications.addClickListener((event) {
        final data = event.notification.additionalData;
        final orderId = data?['order_id'];
        debugPrint('Push ouvert : $data');
        if (orderId is String && orderId.isNotEmpty) openOrder(orderId);
      });
    } catch (e) {
      debugPrint('OneSignal indisponible : $e');
    }
  }

  /// Ouvre le DÉTAIL de la commande visée par la notification — le serveur la
  /// voit et la confirme sur place, au lieu d'être renvoyé au plan de salle et
  /// de devoir la retrouver.
  static void openOrder(String orderId) {
    final nav = navigatorKey.currentState;
    if (nav == null) {
      // Interface pas encore montée (app réveillée par la notification).
      _pendingOrderId = orderId;
      return;
    }
    nav.push(
      MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: orderId)),
    );
  }

  /// À appeler quand l'espace de travail est affiché : ouvre la commande mise
  /// en attente par un clic reçu trop tôt.
  static void consumePendingOrder() {
    final id = _pendingOrderId;
    if (id == null) return;
    _pendingOrderId = null;
    openOrder(id);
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
