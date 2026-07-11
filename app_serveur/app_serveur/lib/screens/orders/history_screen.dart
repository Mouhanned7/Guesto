import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/util/format.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'order_detail_screen.dart';

/// Read-only log of the day's orders with a brand-tinted summary card.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final total = MockData.orders.fold<double>(0, (s, o) => s + o.subtotal);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: ScreenHeader(
                title: 'Historique',
                subtitle: 'Vos commandes du jour',
                actions: [
                  CircleIconButton(
                    icon: Icons.download,
                    onPressed: () =>
                        ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Export CSV — bientôt disponible')),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  _summary(total),
                  const SizedBox(height: 20),
                  const SectionHeader('Aujourd’hui'),
                  for (final o in MockData.orders) ...[
                    _row(context, o),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summary(double total) {
    return SurfaceCard(
      color: AppColors.tint(AppColors.brand, 0.14),
      border: Border.all(color: AppColors.tint(AppColors.brand, 0.32)),
      child: Row(
        children: [
          Expanded(
              child:
                  _stat('Total du jour', money(total), Icons.payments_outlined)),
          Container(width: 1, height: 44, color: AppColors.lineStrong),
          Expanded(
              child: _stat('Commandes', '${MockData.orders.length}',
                  Icons.receipt_long_outlined)),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.brand, size: 20),
        const SizedBox(height: 8),
        Text(value,
            style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary)),
        const SizedBox(height: 2),
        Text(label, style: AppText.small),
      ],
    );
  }

  Widget _row(BuildContext context, Order o) {
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailScreen(order: o)),
      ),
      child: Row(
        children: [
          _tableChip(o.tableLabel),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('#${o.number}', style: AppText.title),
                const SizedBox(height: 2),
                Text('${o.itemCount} art. · ${_ago(o.placedAt)}',
                    style: AppText.small,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(money(o.subtotal),
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              o.status == OrderStatus.paid
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StatusBadge(o.status),
                        const SizedBox(width: 6),
                        PaymentBadge(o.paymentStatus),
                      ],
                    )
                  : StatusBadge(o.status),
            ],
          ),
        ],
      ),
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

  String _ago(DateTime d) {
    final m = DateTime.now().difference(d).inMinutes;
    if (m < 1) return "à l'instant";
    if (m < 60) return 'il y a $m min';
    final h = m ~/ 60;
    return 'il y a $h h';
  }
}
