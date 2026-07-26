import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_serveur/data/server_repository.dart';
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

  @override
  void initState() {
    super.initState();
    _ordersSub = ServerRepo.instance.ordersStream().listen(_onOrders);
  }

  void _onOrders(List<Order> orders) {
    final pending = orders.where((o) => o.status == OrderStatus.pendingConfirmation).toList();
    // Nouvelles commandes arrivées depuis le dernier lot (hors 1er chargement).
    if (!_firstBatch) {
      final fresh = pending.where((o) => !_seenPending.contains(o.id)).toList();
      for (final o in fresh) {
        _notify(
          'Nouvelle commande · ${o.tableLabel} · ${o.itemCount} article${o.itemCount > 1 ? 's' : ''}',
          orderId: o.id,
        );
      }
    }
    _seenPending
      ..clear()
      ..addAll(pending.map((o) => o.id));
    _firstBatch = false;
    if (mounted) setState(() => _pendingCount = pending.length);
  }

  /// Alerte « nouvelle commande ». Avec [orderId], le bouton « Voir » ouvre
  /// DIRECTEMENT le détail de la commande : le serveur la confirme en deux
  /// taps, sans avoir à la retrouver dans le plan de salle.
  void _notify(String message, {String? orderId}) {
    if (!mounted) return;

    // Alerte SONORE + VIBRATION : le téléphone du serveur est souvent en
    // poche ou posé sur une console — un bandeau visuel seul passe inaperçu
    // en plein service. On utilise les retours natifs du système (aucun
    // fichier audio à embarquer, volume géré par l'OS).
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();

    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.brand,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
          label: 'Voir',
          textColor: Colors.white,
          onPressed: () {
            messenger.hideCurrentSnackBar();
            if (orderId == null) {
              setState(() => _index = 0); // repli : plan de salle
              return;
            }
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => OrderDetailScreen(orderId: orderId),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _ordersSub?.cancel();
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
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 24, offset: const Offset(0, -6))],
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
                Icon(active ? tab.activeIcon : tab.icon, size: 23, color: color),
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
                      child: Text('$_pendingCount',
                          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white, height: 1)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(tab.label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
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
