import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/util/format.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'order_detail_screen.dart';

/// "Commandes" tab body + the '/orders' route.
/// Live board of incoming / active / closed orders across the 6-status lifecycle.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  int _tab = 0;

  List<Order> get _bucket => switch (_tab) {
        0 => MockData.incomingOrders,
        1 => MockData.activeOrders,
        _ => MockData.closedOrders,
      };

  @override
  Widget build(BuildContext context) {
    final orders = _bucket;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.pushNamed(context, '/server-menu'),
        icon: const Icon(Icons.restaurant_menu),
        label: const Text('Menu serveur',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(),
            const SizedBox(height: 6),
            _tabs(),
            const SizedBox(height: 12),
            Expanded(
              child: orders.isEmpty
                  ? const EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'Aucune commande',
                      subtitle:
                          'Les commandes de vos tables apparaîtront ici en temps réel.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
                      itemCount: orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (_, i) => _orderCard(orders[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Header ---------------------------------------------------------------
  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Commandes', style: AppText.h2),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                          color: AppColors.success, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    const Text('En direct',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.success)),
                  ],
                ),
              ],
            ),
          ),
          _bell(),
        ],
      ),
    );
  }

  Widget _bell() {
    final unread = MockData.unreadNotifications;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleIconButton(
          icon: Icons.notifications_none,
          onPressed: () => Navigator.pushNamed(context, '/notifications'),
        ),
        if (unread > 0)
          Positioned(
            top: -3,
            right: -3,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.brand,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.bg, width: 2),
              ),
              alignment: Alignment.center,
              child: Text('$unread',
                  style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
            ),
          ),
      ],
    );
  }

  // ---- Segmented tabs -------------------------------------------------------
  Widget _tabs() {
    final labels = [
      'À confirmer (${MockData.incomingOrders.length})',
      'En cours (${MockData.activeOrders.length})',
      'Terminées (${MockData.closedOrders.length})',
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++) ...[
            AppChip(labels[i],
                selected: _tab == i, onTap: () => setState(() => _tab = i)),
            if (i != labels.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  // ---- Order card -----------------------------------------------------------
  Widget _orderCard(Order o) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        SurfaceCard(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _tableChip(o.tableLabel),
                  const SizedBox(width: 10),
                  Text('#${o.number}', style: AppText.title),
                  const Spacer(),
                  StatusBadge(o.status),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _avatarStack(o.participants),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${o.itemCount} articles · ${_ago(o.placedAt)}',
                      style: AppText.small,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, thickness: 1, color: AppColors.line),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    money(o.subtotal),
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary),
                  ),
                  const Spacer(),
                  if (_tab == 2) PaymentBadge(o.paymentStatus),
                  if (_tab == 0)
                    PrimaryButton(
                      label: 'Confirmer',
                      icon: Icons.check,
                      expand: false,
                      height: 40,
                      onPressed: () =>
                          ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Commande ${o.tableLabel} confirmée → cuisine'),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (o.hot)
          Positioned(
            top: -8,
            right: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: const Text('Nouveau',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
            ),
          ),
      ],
    );
  }

  Widget _tableChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.tint(AppColors.brand),
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Text(label,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.brand)),
    );
  }

  Widget _avatarStack(List<Participant> participants) {
    final shown = participants.take(3).toList();
    if (shown.isEmpty) return const SizedBox(width: 30, height: 30);
    const double sz = 30;
    const double step = 20;
    return SizedBox(
      width: step * (shown.length - 1) + sz,
      height: sz,
      child: Stack(
        children: [
          for (int i = 0; i < shown.length; i++)
            Positioned(left: i * step, child: _disk(shown[i])),
        ],
      ),
    );
  }

  Widget _disk(Participant p) {
    const double sz = 30;
    if (p.isGuest) {
      return Container(
        width: sz,
        height: sz,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceHi,
          border: Border.all(color: AppColors.surface, width: 2),
        ),
        child: const Icon(Icons.person, size: 15, color: AppColors.textMuted),
      );
    }
    return Avatar(name: p.name, size: sz, ringColor: AppColors.surface);
  }

  String _ago(DateTime d) {
    final m = DateTime.now().difference(d).inMinutes;
    if (m < 1) return "à l'instant";
    if (m < 60) return 'il y a $m min';
    final h = m ~/ 60;
    return 'il y a $h h';
  }
}
