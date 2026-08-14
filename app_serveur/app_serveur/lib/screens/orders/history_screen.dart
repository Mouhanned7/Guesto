import 'package:flutter/material.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'order_detail_screen.dart';

/// « Mes commandes » — journal complet des commandes du restaurant (Supabase) :
/// filtres par statut, par PRODUIT et par DATE, chaque commande listant ses
/// produits sans avoir à ouvrir le détail.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _repo = ServerRepo.instance;
  late Future<List<Order>> _future = _repo.fetchOrders();
  int _filter = 0; // 0=toutes, 1=servies, 2=en cours
  String? _product; // null = tous les produits
  DateTime? _day; // null = toutes les dates

  bool _matches(Order o) {
    final byStatus = switch (_filter) {
      1 => o.status == OrderStatus.served || o.status == OrderStatus.paid,
      2 =>
        o.status == OrderStatus.pendingConfirmation ||
            o.status == OrderStatus.confirmed ||
            o.status == OrderStatus.preparing,
      _ => true,
    };
    final byProduct =
        _product == null ||
        o.items.any((i) => !i.isRejected && i.name == _product);
    final byDay = _day == null || _sameDay(o.placedAt.toLocal(), _day!);
    return byStatus && byProduct && byDay;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snap) {
          final loaded = snap.data ?? const <Order>[];
          final all = loaded.where(_matches).toList();
          // Produits distincts de TOUTES les commandes chargées : la liste de
          // filtres ne rétrécit pas quand un filtre est déjà actif.
          final products =
              loaded
                  .expand((o) => o.items)
                  .where((i) => !i.isRejected)
                  .map((i) => i.name)
                  .toSet()
                  .toList()
                ..sort();
          final today = all.where((o) => _isToday(o.placedAt)).toList();
          final earlier = all.where((o) => !_isToday(o.placedAt)).toList();
          return Column(
            children: [
              DeepHeader(
                title: 'Mes commandes',
                subtitle:
                    '${all.length} affichée${all.length > 1 ? 's' : ''} · ${loaded.length} au total',
                bottom: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Rangée DÉFILANTE : avec la date active (« 11 août ✕ »),
                    // une Row fixe débordait de l'écran sur mobile étroit.
                    SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _chip('Toutes', 0),
                          const SizedBox(width: 8),
                          _chip('Prêtes', 1),
                          const SizedBox(width: 8),
                          _chip('En cours', 2),
                          const SizedBox(width: 8),
                          _dateChip(),
                        ],
                      ),
                    ),
                    if (products.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      // Filtre par produit : « quel plat est parti, quand,
                      // sur quelles commandes » — défilement horizontal.
                      SizedBox(
                        height: 34,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _productChip(null, 'Tous les produits'),
                            const SizedBox(width: 8),
                            for (final p in products) ...[
                              _productChip(p, p),
                              const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                    ],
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
                            'Aucune commande ne correspond à ces filtres.',
                      )
                    : RefreshIndicator(
                        color: AppColors.brand,
                        onRefresh: () async {
                          setState(() {
                            _future = _repo.fetchOrders();
                          });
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
                              _sectionLabel(
                                _day == null
                                    ? 'PLUS TÔT'
                                    : _dateLabel(_day!).toUpperCase(),
                              ),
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

  /// Sélecteur de JOUR : calendrier natif ; re-taper efface le filtre.
  Widget _dateChip() {
    final active = _day != null;
    return GestureDetector(
      onTap: () async {
        if (active) {
          setState(() => _day = null);
          return;
        }
        final picked = await showDatePicker(
          context: context,
          initialDate: DateTime.now(),
          firstDate: DateTime.now().subtract(const Duration(days: 365)),
          lastDate: DateTime.now(),
        );
        if (picked != null) setState(() => _day = picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.brand : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 13,
              color: active ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              active ? '${_dateLabel(_day!)} ✕' : 'Date',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _productChip(String? value, String label) {
    final active = _product == value;
    return GestureDetector(
      onTap: () => setState(() => _product = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.brand : AppColors.surface,
          borderRadius: BorderRadius.circular(13),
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
    // Produits de la commande, visibles sans ouvrir le détail.
    final summary = o.items
        .where((i) => !i.isRejected)
        .map((i) => '${i.qty}× ${i.name}')
        .join(' · ');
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
                      '${_dateLabel(o.placedAt.toLocal())} · ${_clock(o.placedAt)} · ${o.itemCount} articles',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (summary.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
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

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool _isToday(DateTime d) => _sameDay(d.toLocal(), DateTime.now());

  static String _dateLabel(DateTime d) {
    const months = [
      'janv.',
      'févr.',
      'mars',
      'avr.',
      'mai',
      'juin',
      'juil.',
      'août',
      'sept.',
      'oct.',
      'nov.',
      'déc.',
    ];
    return '${d.day} ${months[d.month - 1]}';
  }

  static String _clock(DateTime d) {
    final l = d.toLocal();
    return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }
}
