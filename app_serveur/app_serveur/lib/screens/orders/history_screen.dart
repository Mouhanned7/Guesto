import 'package:flutter/material.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'order_detail_screen.dart';

/// « Mes commandes » — historique réel des commandes du restaurant (Supabase),
/// groupé par jour, avec filtres Toutes / Servies / En cours.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _repo = ServerRepo.instance;
  late Future<List<Order>> _future = _repo.fetchOrders();
  int _filter = 0; // 0=toutes, 1=servies, 2=en cours

  bool _matches(Order o) => switch (_filter) {
    1 => o.status == OrderStatus.served || o.status == OrderStatus.paid,
    2 =>
      o.status == OrderStatus.pendingConfirmation ||
          o.status == OrderStatus.confirmed ||
          o.status == OrderStatus.preparing,
    _ => true,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snap) {
          final all = (snap.data ?? const <Order>[]).where(_matches).toList();
          final total = snap.data?.length ?? 0;
          final today = all.where((o) => _isToday(o.placedAt)).toList();
          final earlier = all.where((o) => !_isToday(o.placedAt)).toList();
          return Column(
            children: [
              DeepHeader(
                title: 'Mes commandes',
                subtitle: '$total au total',
                bottom: Row(
                  children: [
                    _chip('Toutes', 0),
                    const SizedBox(width: 8),
                    _chip('Servies', 1),
                    const SizedBox(width: 8),
                    _chip('En cours', 2),
                  ],
                ),
              ),
              Expanded(
                child: snap.connectionState == ConnectionState.waiting
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.brand,
                        ),
                      )
                    : all.isEmpty
                    ? const EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'Aucune commande',
                        subtitle:
                            'Les commandes de vos tables apparaîtront ici.',
                      )
                    : RefreshIndicator(
                        color: AppColors.brand,
                        onRefresh: () async {
                          setState(() => _future = _repo.fetchOrders());
                          await _future;
                        },
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
                          children: [
                            if (today.isNotEmpty) ...[
                              _sectionLabel("AUJOURD'HUI"),
                              const SizedBox(height: 10),
                              for (final o in today) ...[
                                _orderRow(o),
                                const SizedBox(height: 11),
                              ],
                              const SizedBox(height: 7),
                            ],
                            if (earlier.isNotEmpty) ...[
                              _sectionLabel('PLUS TÔT'),
                              const SizedBox(height: 10),
                              for (final o in earlier) ...[
                                _orderRow(o),
                                const SizedBox(height: 11),
                              ],
                            ],
                          ],
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(String label, int value) {
    final active = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.brand : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) => Text(
    label,
    style: const TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: AppColors.textFaint,
      letterSpacing: 0.66,
    ),
  );

  Widget _orderRow(Order o) {
    final live =
        o.status != OrderStatus.paid && o.status != OrderStatus.cancelled;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: live ? AppColors.brand : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  o.tableLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: live ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Commande #${o.number}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${_clock(o.placedAt)} · ${o.itemCount} articles',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${o.subtotal.toStringAsFixed(2)} DT',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    o.status.label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: o.status.color,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  static String _clock(DateTime d) {
    final l = d.toLocal();
    return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }
}
