import 'package:flutter/material.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'order_detail_screen.dart';

/// Historique des commandes du serveur (maquette « historique de mes commandes »).
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  static const _today = [
    _HistoryRow('T4', '#2208', '10:38 · 6 articles', '\$34.50', 'En cours', true),
    _HistoryRow('T7', '#2203', '09:42 · 4 articles', '\$48.20', 'Servie', false),
    _HistoryRow('T1', '#2199', '09:05 · 3 articles', '\$18.00', 'Servie', false),
  ];
  static const _yesterday = [
    _HistoryRow('T1', '#2198', '21:10 · 5 articles', '\$28.00', 'Servie', false),
    _HistoryRow('T9', '#2192', '20:24 · 7 articles', '\$62.00', 'Servie', false),
    _HistoryRow('T6', '#2188', '19:48 · 2 articles', '\$16.00', 'Servie', false),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          DeepHeader(
            title: 'Mes commandes',
            subtitle: 'Sofiane · 210 au total',
            bottom: Row(
              children: [
                _chip('Toutes', active: true),
                const SizedBox(width: 8),
                _chip('Servies'),
                const SizedBox(width: 8),
                _chip('En cours'),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
              children: [
                _sectionLabel("AUJOURD'HUI"),
                const SizedBox(height: 10),
                for (final r in _today) ...[_orderRow(context, r), const SizedBox(height: 11)],
                const SizedBox(height: 7),
                _sectionLabel('HIER'),
                const SizedBox(height: 10),
                for (final r in _yesterday) ...[_orderRow(context, r), const SizedBox(height: 11)],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, {bool active = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: active ? AppColors.brand : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? Colors.white : AppColors.textSecondary),
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textFaint, letterSpacing: 0.66),
    );
  }

  Widget _orderRow(BuildContext context, _HistoryRow r) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: r.active
            ? () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => OrderDetailScreen(order: MockData.orders.first)),
                )
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: r.active ? AppColors.brand : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  r.table,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: r.active ? Colors.white : AppColors.textSecondary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Commande ${r.number}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    const SizedBox(height: 1),
                    Text(r.sub, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(r.amount, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  const SizedBox(height: 1),
                  Text(
                    r.status,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: r.active ? AppColors.info : AppColors.success,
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
}

class _HistoryRow {
  final String table;
  final String number;
  final String sub;
  final String amount;
  final String status;
  final bool active;
  const _HistoryRow(this.table, this.number, this.sub, this.amount, this.status, this.active);
}
