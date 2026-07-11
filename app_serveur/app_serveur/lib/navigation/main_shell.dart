import 'package:flutter/material.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/screens/home/home_screen.dart';
import 'package:app_serveur/screens/orders/orders_screen.dart';
import 'package:app_serveur/screens/tables/tables_screen.dart';
import 'package:app_serveur/screens/profile/profile_screen.dart';

/// Bottom-nav host for the four primary tabs. Kept in state via IndexedStack.
class MainShell extends StatefulWidget {
  final int initialIndex;
  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index = widget.initialIndex;

  static const _tabs = [
    _Tab('Accueil', Icons.home_rounded, Icons.home_outlined),
    _Tab('Commandes', Icons.receipt_long, Icons.receipt_long_outlined),
    _Tab('Tables', Icons.table_bar_rounded, Icons.table_bar_outlined),
    _Tab('Profil', Icons.person_rounded, Icons.person_outline),
  ];

  final _screens = const [HomeScreen(), OrdersScreen(), TablesScreen(), ProfileScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.nav,
          border: Border(top: BorderSide(color: AppColors.line)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 24, offset: const Offset(0, -6))],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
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
    final showBadge = i == 1 && MockData.incomingOrders.isNotEmpty;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: () => setState(() => _index = i),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(active ? tab.activeIcon : tab.icon, size: 24, color: active ? AppColors.brand : AppColors.textFaint),
                if (showBadge)
                  Positioned(
                    right: -6,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(AppRadii.pill), border: Border.all(color: AppColors.surface, width: 1.5)),
                      child: Text('${MockData.incomingOrders.length}', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              tab.label,
              style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: active ? AppColors.brand : AppColors.textFaint),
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
