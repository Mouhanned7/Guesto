import 'dart:async';

import 'package:flutter/material.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/data/session.dart';
import 'package:app_serveur/screens/messages/chat_screen.dart';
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

  /// `true` quand l'espace de travail est affiché : il écoute déjà Supabase en
  /// temps réel, joue son propre jingle et ouvre la pop-up « nouvelle
  /// commande ».
  ///
  /// APP FERMÉE OU EN ARRIÈRE-PLAN, c'est le système qui affiche et sonne (via
  /// les canaux de `GuestoApplication.kt`). Les deux mécanismes se recouvrent
  /// dans un seul cas : l'app au premier plan — et le serveur entendrait alors
  /// le jingle DEUX FOIS, décalé. Ce drapeau dit lequel des deux se tait.
  static bool inAppAlertsActive = false;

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
  static String? _pendingThreadId;
  static String? _pendingRoute;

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
        openFrom(event.notification.additionalData);
      });
      // Notification reçue APP OUVERTE : l'écran de travail annonce déjà
      // l'événement à sa façon (pop-up + jingle). Laisser en plus le système
      // poser sa bannière ferait sonner le même événement deux fois.
      OneSignal.Notifications.addForegroundWillDisplayListener((event) {
        if (inAppAlertsActive) event.preventDefault();
      });
    } catch (e) {
      debugPrint('OneSignal indisponible : $e');
    }
  }

  /// Route le clic sur une notification vers L'ÉCRAN CONCERNÉ — ouvrir l'app
  /// sur son écran d'accueil obligerait le serveur à retrouver lui-même la
  /// commande, le message ou l'invitation dont on vient de le prévenir.
  ///
  ///   commande    → détail de la commande (confirmation sur place) ;
  ///   message     → conversation du fil visé ;
  ///   invitation  → écran des invitations d'équipe.
  static void openFrom(Map<String, dynamic>? data) {
    if (data == null) return;
    final orderId = data['order_id'];
    final threadId = data['thread_id'];
    final kind = data['kind'];

    if (orderId is String && orderId.isNotEmpty) {
      openOrder(orderId);
    } else if (threadId is String && threadId.isNotEmpty) {
      openThread(threadId);
    } else if (data['audience'] == 'server' || data['server_id'] != null) {
      // Réponse de l'équipe Guesto (fil support serveur ↔ superadmin).
      _openRoute('/support');
    } else if (kind == 'invitation') {
      _openRoute('/invitations');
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

  /// Ouvre la CONVERSATION visée. Le fil est rechargé depuis Supabase : la
  /// notification ne transporte que son identifiant.
  static Future<void> openThread(String threadId) async {
    final nav = navigatorKey.currentState;
    if (nav == null) {
      _pendingThreadId = threadId;
      return;
    }
    try {
      final threads = await ServerRepo.instance.chatThreads();
      final thread = threads.where((t) => t.id == threadId).firstOrNull;
      if (thread == null) {
        // Fil introuvable (droits, suppression) : l'onglet Messages reste utile.
        nav.pushNamed('/messages');
        return;
      }
      nav.push(MaterialPageRoute(builder: (_) => ChatScreen(thread: thread)));
    } catch (e) {
      debugPrint('Ouverture du fil impossible : $e');
      nav.pushNamed('/messages');
    }
  }

  static void _openRoute(String route) {
    final nav = navigatorKey.currentState;
    if (nav == null) {
      _pendingRoute = route;
      return;
    }
    nav.pushNamed(route);
  }

  /// À appeler quand l'espace de travail est affiché : ouvre la cible mise en
  /// attente par un clic reçu avant que l'interface n'existe (app réveillée
  /// depuis un état fermé).
  static void consumePendingOrder() {
    final id = _pendingOrderId;
    if (id != null) {
      _pendingOrderId = null;
      openOrder(id);
      return;
    }
    final thread = _pendingThreadId;
    if (thread != null) {
      _pendingThreadId = null;
      unawaited(openThread(thread));
      return;
    }
    final route = _pendingRoute;
    if (route != null) {
      _pendingRoute = null;
      _openRoute(route);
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
