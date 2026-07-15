import 'package:flutter/material.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/screens/tables/tables_screen.dart';
import 'package:app_serveur/screens/messages/messages_screen.dart';
import 'package:app_serveur/screens/points/points_screen.dart';
import 'package:app_serveur/screens/notifications/notifications_screen.dart';
import 'package:app_serveur/screens/stats/stats_screen.dart';

/// Bottom-nav de la maquette : Tables / Messages / Points / Alertes / Stats.
class MainShell extends StatefulWidget {
  final int initialIndex;
  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index = widget.initialIndex;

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
            Icon(active ? tab.activeIcon : tab.icon, size: 23, color: color),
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
