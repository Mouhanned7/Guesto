import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/data/push_service.dart';
import 'package:app_serveur/data/notification_sounds.dart';
import 'package:app_serveur/data/update_service.dart';
import 'package:app_serveur/screens/updates/update_sheet.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/screens/tables/tables_screen.dart';
import 'package:app_serveur/screens/messages/messages_screen.dart';
import 'package:app_serveur/screens/points/points_screen.dart';
import 'package:app_serveur/screens/notifications/notifications_screen.dart';
import 'package:app_serveur/screens/stats/stats_screen.dart';
import 'package:app_serveur/screens/orders/order_detail_screen.dart';

/// Bottom-nav de la maquette : Tables / Messages / Points / Alertes / Stats.
class MainShell extends StatefulWidget {
  final int initialIndex;
  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index = widget.initialIndex;

  // Alerte temps réel : nouvelles commandes à confirmer (Supabase Realtime).
  StreamSubscription<List<Order>>? _ordersSub;
  final Set<String> _seenPending = {};
  bool _firstBatch = true;
  int _pendingCount = 0;

  // Jingles par type d'événement : chaque NOUVELLE notification joue le son
  // de sa famille (ajout à valider, paiement, message, statut…).
  StreamSubscription<List<Map<String, dynamic>>>? _notifSub;
  final Set<String> _seenNotifIds = {};
  bool _firstNotifBatch = true;

  /// Une pop-up d'alerte est déjà à l'écran — évite de les empiler.
  bool _alertOpen = false;

  @override
  void initState() {
    super.initState();
    // À partir d'ici, c'est CET écran qui annonce les événements (pop-up +
    // jingle) : le push met sa propre bannière en veilleuse tant qu'il est
    // monté, sinon le même événement sonnerait deux fois.
    PushService.inAppAlertsActive = true;
    _ordersSub = ServerRepo.instance.ordersStream().listen(_onOrders);
    _notifSub = ServerRepo.instance.notificationRowsStream().listen(
      _onNotificationRows,
    );
    // L'app vient peut-être d'être RÉVEILLÉE par un clic sur une notification :
    // le clic a été traité avant que le navigateur n'existe. On ouvre la
    // commande en attente une fois l'interface montée.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PushService.consumePendingOrder();
      // Mise à jour de l'application : elle n'est pas sur le Play Store, donc
      // personne ne la lui proposera à sa place. La vérification est
      // best-effort et silencieuse quand tout va bien — un serveur qui prend
      // son service ne doit voir cet écran que s'il y a vraiment du neuf.
      _verifierMiseAJour();
    });
  }

  /// Propose la mise à jour s'il y en a une. Aucune erreur n'est remontée :
  /// site injoignable, 4G capricieuse, manifeste malformé — l'application
  /// démarre normalement, le service passe avant.
  Future<void> _verifierMiseAJour() async {
    final maj = await UpdateService.chercher();
    if (!mounted || maj == null) return;
    // Pas par-dessus la pop-up « nouvelle commande » : une commande qui arrive
    // passe avant une mise à jour, toujours.
    if (_alertOpen) return;
    await afficherMiseAJour(context, maj);
  }

  /// Joue le jingle correspondant à chaque notification FRAÎCHE.
  ///
  /// Le premier lot ne fait qu'amorcer la mémoire des ids (ce sont des
  /// notifications passées). Si plusieurs tombent ensemble, on ne joue qu'un
  /// son — celui de la première — pour ne pas empiler les jingles.
  void _onNotificationRows(List<Map<String, dynamic>> rows) {
    if (_firstNotifBatch) {
      _firstNotifBatch = false;
      for (final r in rows) {
        _seenNotifIds.add('${r['id']}');
      }
      return;
    }
    Map<String, dynamic>? fresh;
    for (final r in rows) {
      if (_seenNotifIds.add('${r['id']}')) fresh ??= r;
    }
    if (fresh == null) return;
    final title = ('${fresh['title'] ?? ''}');
    // La pop-up « nouvelle commande » (_alertNewOrder) joue déjà son jingle :
    // ne pas doubler le son pour le même événement.
    if (title.toLowerCase().contains('nouvelle commande')) return;
    NotificationSounds.play(
      NotificationSounds.forNotification(
        kind: '${fresh['kind'] ?? ''}',
        title: title,
      ),
    );
  }

  void _onOrders(List<Order> orders) {
    final pending = orders
        .where((o) => o.status == OrderStatus.pendingConfirmation)
        .toList();
    // Nouvelles commandes arrivées depuis le dernier lot (hors 1er chargement).
    if (!_firstBatch) {
      final fresh = pending
          .where((o) => !_seenPending.contains(o.id))
          // Pas d'alerte pour une commande que CE serveur vient de saisir :
          // il est déjà devant, en train de la composer.
          .where((o) => !ServerRepo.instance.isSelfCreated(o.id))
          .toList();
      // Une seule pop-up à la fois : si deux commandes tombent ensemble, on
      // annonce la première — les suivantes restent dans le plan de salle et
      // le compteur de l'onglet Alertes.
      if (fresh.isNotEmpty && !_alertOpen) _alertNewOrder(fresh.first);
    }
    _seenPending
      ..clear()
      ..addAll(pending.map((o) => o.id));
    _firstBatch = false;
    if (mounted) setState(() => _pendingCount = pending.length);
  }

  /// Pop-up CENTRÉE « nouvelle commande ».
  ///
  /// Remplace l'ancien bandeau en bas d'écran : en plein service, un serveur
  /// qui a le téléphone en poche ne voit pas passer un bandeau de 6 secondes.
  /// La pop-up reste jusqu'à ce qu'il tranche, et propose les deux gestes
  /// utiles — consulter le détail, ou CONFIRMER immédiatement.
  Future<void> _alertNewOrder(Order order) async {
    if (!mounted) return;

    // Alerte SONORE (jingle dédié « nouvelle commande ») + VIBRATION.
    NotificationSounds.play(NotifSound.nouvelleCommande);
    HapticFeedback.heavyImpact();

    _alertOpen = true;
    await showDialog<void>(
      context: context,
      // `barrierDismissible: false` : une commande ne se balaie pas d'un tap
      // à côté — le serveur doit choisir une action.
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (dialogContext) => _NewOrderDialog(order: order),
    );
    if (mounted) _alertOpen = false;
  }

  @override
  void dispose() {
    // L'écran s'en va (déconnexion) : le système reprend la main sur
    // l'affichage et le son des notifications.
    PushService.inAppAlertsActive = false;
    _ordersSub?.cancel();
    _notifSub?.cancel();
    super.dispose();
  }

  static const _tabs = [
    _Tab('Tables', Icons.table_bar, Icons.table_bar_outlined),
    _Tab('Messages', Icons.chat_bubble, Icons.chat_bubble_outline),
    _Tab('Points', Icons.star, Icons.star_border),
    _Tab('Alertes', Icons.notifications, Icons.notifications_none),
    _Tab('Stats', Icons.show_chart, Icons.show_chart),
  ];

  final _screens = const [
    TablesScreen(),
    MessagesScreen(),
    PointsScreen(),
    NotificationsScreen(),
    StatsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.nav,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 24,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 70,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_tabs.length, (i) => _navItem(i)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int i) {
    final tab = _tabs[i];
    final active = i == _index;
    final color = active ? AppColors.brand : AppColors.textFaint;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _index = i),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  active ? tab.activeIcon : tab.icon,
                  size: 23,
                  color: color,
                ),
                if (i == 0 && _pendingCount > 0)
                  Positioned(
                    top: -4,
                    right: -8,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 16),
                      height: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.brand,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.nav, width: 2),
                      ),
                      child: Text(
                        '$_pendingCount',
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              tab.label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tab {
  final String label;
  final IconData activeIcon;
  final IconData icon;
  const _Tab(this.label, this.activeIcon, this.icon);
}

/// Pop-up centrée annonçant une nouvelle commande à confirmer.
///
/// Deux gestes possibles, dans l'ordre d'usage réel :
///   • « Confirmer la commande » — le cas courant : le serveur est à la table,
///     il valide sans quitter son écran (selection → confirmed) ;
///   • « Voir le détail » — pour vérifier les articles avant de trancher.
class _NewOrderDialog extends StatefulWidget {
  final Order order;
  const _NewOrderDialog({required this.order});

  @override
  State<_NewOrderDialog> createState() => _NewOrderDialogState();
}

class _NewOrderDialogState extends State<_NewOrderDialog> {
  bool _confirming = false;

  Future<void> _confirm() async {
    if (_confirming) return;
    setState(() => _confirming = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ServerRepo.instance.advanceOrder(
        widget.order.id,
        OrderStatus.confirmed,
      );
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Commande ${widget.order.tableLabel} confirmée — envoyée en cuisine',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _confirming = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Confirmation impossible : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.tint(AppColors.brand, 0.16),
              ),
              child: const Icon(
                Icons.notifications_active,
                size: 30,
                color: AppColors.brand,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Nouvelle commande',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Table ${o.tableLabel.replaceFirst('T', '')} · ${o.itemCount} article${o.itemCount > 1 ? 's' : ''}'
              '${o.number > 0 ? ' · #${o.number}' : ''}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 14),

            // Montant : le serveur sait tout de suite de quoi il s'agit.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '${o.subtotal.toStringAsFixed(2)} DT',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.brand,
                ),
              ),
            ),
            const SizedBox(height: 22),

            // ---- Action principale : confirmer sans quitter l'écran -------
            SizedBox(
              width: double.infinity,
              child: Material(
                color: AppColors.brand,
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: _confirming ? null : _confirm,
                  child: SizedBox(
                    height: 52,
                    child: Center(
                      child: _confirming
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Confirmer la commande',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // ---- Voir le détail (vérifier les articles avant de valider) --
            SizedBox(
              width: double.infinity,
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: _confirming
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => OrderDetailScreen(orderId: o.id),
                            ),
                          );
                        },
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: AppColors.surfaceHi),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 17,
                          color: AppColors.textPrimary,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Voir la commande',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),

            TextButton(
              onPressed: _confirming ? null : () => Navigator.of(context).pop(),
              child: const Text(
                'Plus tard',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
