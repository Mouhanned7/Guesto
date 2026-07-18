import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/util/format.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// "Accueil" tab body — dashboard hero + KPIs + incoming orders + shortcuts.
/// No back button (it is a root tab).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Relative time since [d]: "à l'instant" / "il y a X min" / "il y a X h".
  String _ago(DateTime d) {
    final mins = DateTime.now().difference(d).inMinutes;
    if (mins < 1) return 'à l\'instant';
    if (mins < 60) return 'il y a $mins min';
    final h = mins ~/ 60;
    return 'il y a $h h';
  }

  @override
  Widget build(BuildContext context) {
    final incoming = MockData.incomingOrders;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _hero(context),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader('Aujourd\'hui'),
                _statsGrid(),
                if (MockData.invitations.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _invitationBanner(context),
                ],
                const SizedBox(height: 24),
                SectionHeader(
                  'À confirmer',
                  actionLabel: 'Voir tout',
                  onAction: () => Navigator.pushNamed(context, '/orders'),
                ),
                if (incoming.isEmpty)
                  _emptyIncoming()
                else
                  ...incoming.map((o) => _orderCard(context, o)),
                const SizedBox(height: 24),
                const SectionHeader('Raccourcis'),
                _shortcuts(context),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Hero header ----------------------------------------------------------
  Widget _hero(BuildContext context) {
    return GradientHeader(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(
                url: MockData.serverAvatar,
                name: MockData.server.name,
                size: 46,
                ringColor: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bonsoir,',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                    Text(
                      MockData.server.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              _bell(context),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _glassChip(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.badge, size: 14, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(MockData.server.srvCode, style: _chipText),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _glassChip(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text('En service', style: _chipText),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${MockData.tablesActive} tables actives · ${MockData.incomingOrders.length} à confirmer',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  static const _chipText = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );

  Widget _glassChip({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: child,
    );
  }

  Widget _bell(BuildContext context) {
    final count = MockData.unreadNotifications;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleIconButton(
          icon: Icons.notifications_none,
          background: Colors.white24,
          iconColor: Colors.white,
          onPressed: () => Navigator.pushNamed(context, '/notifications'),
        ),
        if (count > 0)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(color: AppColors.brand, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.1,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ---- Stats ---------------------------------------------------------------
  Widget _statsGrid() {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 128,
      ),
      children: [
        StatTile(
          icon: Icons.receipt_long,
          value: '${MockData.ordersToday}',
          label: 'Commandes',
          color: AppColors.brand,
        ),
        StatTile(
          icon: Icons.payments_outlined,
          value: money(MockData.salesToday),
          label: 'Ventes',
          color: AppColors.success,
        ),
        StatTile(
          icon: Icons.volunteer_activism_outlined,
          value: money(MockData.tipsToday),
          label: 'Pourboires',
          color: AppColors.amber,
        ),
        StatTile(
          icon: Icons.table_bar_outlined,
          value: '${MockData.tablesActive}',
          label: 'Tables actives',
          color: AppColors.info,
        ),
      ],
    );
  }

  // ---- Invitations banner --------------------------------------------------
  Widget _invitationBanner(BuildContext context) {
    return SurfaceCard(
      onTap: () => Navigator.pushNamed(context, '/invitations'),
      color: AppColors.tint(AppColors.brand, 0.12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.tint(AppColors.brand),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: const Icon(Icons.group_add, color: AppColors.brand, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${MockData.invitations.length} invitations d\'équipe',
                  style: AppText.title,
                ),
                const SizedBox(height: 2),
                Text('Touchez pour voir les restaurants', style: AppText.small),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
    );
  }

  // ---- Incoming orders -----------------------------------------------------
  Widget _emptyIncoming() {
    return SurfaceCard(
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: AppColors.success, size: 20),
          const SizedBox(width: 10),
          Text('Aucune commande à confirmer', style: AppText.small),
        ],
      ),
    );
  }

  Widget _orderCard(BuildContext context, Order o) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SurfaceCard(
        onTap: () => Navigator.pushNamed(context, '/orders'),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.tint(AppColors.brand),
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: Text(
                o.tableLabel,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.brand,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('#${o.number}', style: AppText.title),
                      if (o.hot) ...[
                        const SizedBox(width: 8),
                        _pulseDot(),
                        const SizedBox(width: 4),
                        const Text(
                          'Nouveau',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${o.itemCount} articles · ${_ago(o.placedAt)}',
                    style: AppText.small,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            StatusBadge(o.status),
          ],
        ),
      ),
    );
  }

  Widget _pulseDot() {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: AppColors.danger,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.danger.withValues(alpha: 0.5),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }

  // ---- Shortcuts -----------------------------------------------------------
  Widget _shortcuts(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _shortcut(
            context,
            icon: Icons.stars,
            label: 'Points',
            route: '/points',
            color: AppColors.amber,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _shortcut(
            context,
            icon: Icons.chat_bubble_outline,
            label: 'Messages',
            route: '/messages',
            color: AppColors.info,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _shortcut(
            context,
            icon: Icons.history,
            label: 'Historique',
            route: '/history',
            color: AppColors.violet,
          ),
        ),
      ],
    );
  }

  Widget _shortcut(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String route,
    required Color color,
  }) {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      onTap: () => Navigator.pushNamed(context, route),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.tint(color),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
