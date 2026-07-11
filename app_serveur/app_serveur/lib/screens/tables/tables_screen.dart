import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'table_detail_screen.dart';

/// "Tables" tab body / '/tables' route — a grid of the server's assigned tables.
class TablesScreen extends StatelessWidget {
  const TablesScreen({super.key});

  Color _statusColor(TableStatus s) => switch (s) {
        TableStatus.free => AppColors.textMuted,
        TableStatus.seated => AppColors.info,
        TableStatus.ordering => AppColors.brand,
        TableStatus.awaitingPayment => AppColors.amber,
      };

  @override
  Widget build(BuildContext context) {
    final tables = MockData.tables;
    final free = tables.where((t) => t.status == TableStatus.free).length;
    final occupied = tables.length - free;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Mes tables', style: AppText.h2),
              const SizedBox(height: 4),
              Text('$occupied occupées · $free libres', style: AppText.small),
              const SizedBox(height: 18),
              Wrap(
                spacing: 16,
                runSpacing: 10,
                children: [
                  _legend(AppColors.textMuted, 'Libre'),
                  _legend(AppColors.info, 'Occupée'),
                  _legend(AppColors.brand, 'Commande'),
                  _legend(AppColors.amber, 'À encaisser'),
                ],
              ),
              const SizedBox(height: 20),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: tables.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 148,
                ),
                itemBuilder: (context, i) => _tableCard(context, tables[i]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legend(Color color, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 6),
          Text(label, style: AppText.tiny),
        ],
      );

  Widget _tableCard(BuildContext context, TableModel t) {
    final color = _statusColor(t.status);
    final isFree = t.status == TableStatus.free;

    final card = SurfaceCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TableDetailScreen(table: t)),
      ),
      border: Border.all(color: color.withValues(alpha: .5)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(t.label, style: AppText.h2)),
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              ),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.people_outline, size: 18, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Text(
                '${t.guests}/${t.seats}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
            ],
          ),
          SoftBadge(label: t.status.label, color: color),
        ],
      ),
    );

    return isFree ? Opacity(opacity: 0.72, child: card) : card;
  }
}
