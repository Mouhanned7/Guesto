import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/util/format.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Detail of a single table: current status + active order (or empty state).
class TableDetailScreen extends StatelessWidget {
  const TableDetailScreen({super.key, required this.table});

  final TableModel table;

  Color _statusColor(TableStatus s) => switch (s) {
        TableStatus.free => AppColors.textMuted,
        TableStatus.seated => AppColors.info,
        TableStatus.ordering => AppColors.brand,
        TableStatus.awaitingPayment => AppColors.amber,
      };

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(table.status);
    final orderId = table.activeOrderId;
    final order = orderId != null ? MockData.orderById(orderId) : null;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(
                title: 'Table ${table.label}',
                subtitle: '${table.guests} convives · ${table.seats} places',
              ),
              const SizedBox(height: 22),
              SurfaceCard(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.tint(color),
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                      ),
                      child: Icon(Icons.table_restaurant_outlined, color: color, size: 22),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(child: Text('Statut de la table', style: AppText.title)),
                    SoftBadge(label: table.status.label, color: color),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (order != null) _orderCard(context, order) else _emptyBlock(context),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: GhostButton(
                      label: 'Message',
                      icon: Icons.chat_bubble_outline,
                      expand: false,
                      onPressed: () => Navigator.pushNamed(context, '/messages'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GhostButton(
                      label: table.status == TableStatus.free ? 'Marquer occupée' : 'Marquer libre',
                      icon: table.status == TableStatus.free ? Icons.event_seat : Icons.check_circle_outline,
                      expand: false,
                      onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Statut de la table mis à jour')),
                      ),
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

  Widget _orderCard(BuildContext context, Order order) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('#${order.number}', style: AppText.h3),
                    const SizedBox(height: 4),
                    Text('${order.itemCount} articles', style: AppText.small),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    money(order.subtotal),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  StatusBadge(order.status),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Voir la commande',
            icon: Icons.receipt_long,
            onPressed: () => Navigator.pushNamed(context, '/orders'),
          ),
        ],
      ),
    );
  }

  Widget _emptyBlock(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SurfaceCard(
          child: const EmptyState(
            icon: Icons.table_restaurant_outlined,
            title: 'Table libre',
            subtitle: 'Aucune commande en cours.',
          ),
        ),
        const SizedBox(height: 14),
        PrimaryButton(
          label: 'Nouvelle commande',
          icon: Icons.add,
          onPressed: () => Navigator.pushNamed(context, '/server-menu'),
        ),
      ],
    );
  }
}
