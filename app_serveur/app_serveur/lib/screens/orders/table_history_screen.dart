import 'package:flutter/material.dart';

import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'order_detail_screen.dart';

/// « Historique des tables » — les tables déjà servies et encaissées.
///
/// L'écran d'une table ne montre plus que le service en cours : tout ce qui est
/// clos se retrouve ici, groupé par table, de la plus récemment servie à la
/// plus ancienne.
class TableHistoryScreen extends StatefulWidget {
  const TableHistoryScreen({super.key});

  @override
  State<TableHistoryScreen> createState() => _TableHistoryScreenState();
}

/// Périodes proposées. Le filtre est appliqué DANS la requête : les totaux
/// affichés correspondent toujours à la période choisie.
enum _Period { all, today, week, month }

extension _PeriodX on _Period {
  String get label => switch (this) {
    _Period.all => 'Tout',
    _Period.today => "Aujourd'hui",
    _Period.week => '7 jours',
    _Period.month => '30 jours',
  };

  /// Borne basse envoyée à Supabase — `null` = pas de borne.
  DateTime? get since {
    final now = DateTime.now();
    return switch (this) {
      _Period.all => null,
      // Depuis minuit, pas « il y a 24 h » : le serveur raisonne en service.
      _Period.today => DateTime(now.year, now.month, now.day),
      _Period.week => now.subtract(const Duration(days: 7)),
      _Period.month => now.subtract(const Duration(days: 30)),
    };
  }
}

class _TableHistoryScreenState extends State<TableHistoryScreen> {
  final _repo = ServerRepo.instance;
  final _search = TextEditingController();
  _Period _period = _Period.all;

  /// Recherche par numéro de table — filtrée à l'affichage, sans requête.
  String _query = '';
  late Future<List<TableHistoryEntry>> _future = _repo.tableHistory();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final next = _repo.tableHistory(since: _period.since);
    setState(() {
      _future = next;
    });
    await next;
  }

  void _setPeriod(_Period p) {
    if (p == _period) return;
    setState(() {
      _period = p;
      _future = _repo.tableHistory(since: p.since);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: FutureBuilder<List<TableHistoryEntry>>(
        future: _future,
        builder: (context, snap) {
          final loaded = snap.data ?? const <TableHistoryEntry>[];
          final rows = _query.isEmpty
              ? loaded
              : loaded
                    .where(
                      (e) =>
                          e.label.toLowerCase().contains(_query.toLowerCase()),
                    )
                    .toList();
          final orders = rows.fold<int>(0, (s, e) => s + e.orders);
          final total = rows.fold<double>(0, (s, e) => s + e.total);

          return Column(
            children: [
              DeepHeader(
                title: 'Historique des tables',
                subtitle: snap.connectionState == ConnectionState.waiting
                    ? 'Chargement…'
                    : '${rows.length} table${rows.length > 1 ? 's' : ''} · '
                          '$orders commande${orders > 1 ? 's' : ''} · '
                          '${total.toStringAsFixed(2)} DT encaissés',
                bottom: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    // Rangée DÉFILANTE : quatre périodes ne tiennent pas de
                    // front sur un téléphone étroit.
                    SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final p in _Period.values) ...[
                            _periodChip(p),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _searchField(),
                  ],
                ),
              ),
              if (snap.connectionState == ConnectionState.waiting)
                const Expanded(
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  ),
                )
              else
                Expanded(
                  // Tirer pour rafraîchir : l'historique évolue au fil du
                  // service, sans qu'on quitte l'écran.
                  child: RefreshIndicator(
                    color: AppColors.brand,
                    onRefresh: _refresh,
                    child: rows.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 60),
                              EmptyState(
                                icon: Icons.history,
                                title: _period == _Period.all && _query.isEmpty
                                    ? 'Aucune table clôturée'
                                    : 'Aucune table sur cette sélection',
                                subtitle:
                                    _period == _Period.all && _query.isEmpty
                                    ? 'Les tables apparaissent ici une fois '
                                          'leur addition réglée.'
                                    : 'Élargissez la période ou effacez la '
                                          'recherche.',
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                            itemCount: rows.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 11),
                            itemBuilder: (_, i) => _tableCard(rows[i]),
                          ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _periodChip(_Period p) {
    final on = p == _period;
    return Material(
      color: on ? AppColors.brand : Colors.white.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _setPeriod(p),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Center(
            child: Text(
              p.label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: on ? Colors.white : AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _searchField() {
    return SizedBox(
      height: 40,
      child: TextField(
        controller: _search,
        onChanged: (v) => setState(() => _query = v.trim()),
        style: const TextStyle(fontSize: 13.5, color: Colors.white),
        cursorColor: AppColors.brand,
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Chercher une table (ex. 6)',
          hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          prefixIcon: const Icon(
            Icons.search,
            size: 18,
            color: AppColors.textMuted,
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 38),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(
                    Icons.close,
                    size: 17,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () {
                    _search.clear();
                    setState(() => _query = '');
                  },
                ),
          filled: true,
          fillColor: Colors.white.withValues(alpha: .10),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _tableCard(TableHistoryEntry e) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                _ClosedOrdersScreen(tableId: e.tableId, tableLabel: e.label),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.tint(AppColors.brand, 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    e.label.replaceFirst('T', ''),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.brand,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Table ${e.label.replaceFirst('T', '')}',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${e.orders} commande${e.orders > 1 ? 's' : ''} · '
                      'dernière ${_day(e.lastAt)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${e.total.toStringAsFixed(2)} DT',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.brand,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Les commandes réglées d'UNE table de l'historique.
class _ClosedOrdersScreen extends StatefulWidget {
  final String tableId;
  final String tableLabel;

  const _ClosedOrdersScreen({required this.tableId, required this.tableLabel});

  @override
  State<_ClosedOrdersScreen> createState() => _ClosedOrdersScreenState();
}

class _ClosedOrdersScreenState extends State<_ClosedOrdersScreen> {
  final _repo = ServerRepo.instance;
  late Future<List<Order>> _future = _load();

  // `onlyOpen: false` rapatrie tout l'historique de la table ; on ne garde que
  // ce qui est réglé — l'en-cours a son propre écran, depuis le plan de salle.
  Future<List<Order>> _load() async {
    final all = await _repo.ordersForTable(widget.tableId, onlyOpen: false);
    return all.where((o) => o.status == OrderStatus.paid).toList();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.tableLabel.replaceFirst('T', '');
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snap) {
          final orders = snap.data ?? const <Order>[];
          final total = orders.fold<double>(0, (s, o) => s + o.subtotal);
          return Column(
            children: [
              DeepHeader(
                title: 'Table $label',
                subtitle: snap.connectionState == ConnectionState.waiting
                    ? 'Chargement…'
                    : '${orders.length} commande${orders.length > 1 ? 's' : ''} '
                          'réglée${orders.length > 1 ? 's' : ''} · '
                          '${total.toStringAsFixed(2)} DT',
              ),
              if (snap.connectionState == ConnectionState.waiting)
                const Expanded(
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  ),
                )
              else
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.brand,
                    onRefresh: () async {
                      final next = _load();
                      setState(() {
                        _future = next;
                      });
                      await next;
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                      itemCount: orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 11),
                      itemBuilder: (_, i) => _orderCard(orders[i]),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _orderCard(Order o) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Commande #${o.number}',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${o.itemCount} article${o.itemCount > 1 ? 's' : ''} · '
                      '${_day(o.placedAt)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${o.subtotal.toStringAsFixed(2)} DT',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.brand,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « aujourd'hui », « hier », sinon la date courte — plus lisible qu'un
/// horodatage complet dans une liste.
String _day(DateTime d) {
  final now = DateTime.now();
  final at = d.toLocal();
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(at.year, at.month, at.day)).inDays;
  final hh = at.hour.toString().padLeft(2, '0');
  final mm = at.minute.toString().padLeft(2, '0');
  if (days == 0) return "aujourd'hui à $hh:$mm";
  if (days == 1) return 'hier à $hh:$mm';
  return '${at.day}/${at.month} à $hh:$mm';
}
