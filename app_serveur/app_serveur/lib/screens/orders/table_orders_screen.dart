import 'package:flutter/material.dart';

import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'order_detail_screen.dart';
import 'server_menu_screen.dart';

/// Toutes les commandes d'UNE table, filtrables par statut.
///
/// Ouvert en appuyant sur une table du plan de salle : le serveur voit
/// l'historique complet de la table (en cours ET passées) au lieu d'être
/// envoyé directement sur la seule commande active. Mise à jour en temps réel.
class TableOrdersScreen extends StatefulWidget {
  final String tableId;
  final String tableLabel;

  const TableOrdersScreen({
    super.key,
    required this.tableId,
    required this.tableLabel,
  });

  @override
  State<TableOrdersScreen> createState() => _TableOrdersScreenState();
}

/// Filtres proposés au serveur. `null` = tous les statuts.
enum _Filter { all, toDo, inProgress, served, paid }

extension _FilterX on _Filter {
  String get label => switch (this) {
    _Filter.all => 'Toutes',
    _Filter.toDo => 'À confirmer',
    _Filter.inProgress => 'En cours',
    _Filter.served => 'Servies',
    _Filter.paid => 'Payées',
  };

  bool matches(Order o) => switch (this) {
    _Filter.all => true,
    _Filter.toDo => o.status == OrderStatus.pendingConfirmation,
    _Filter.inProgress =>
      o.status == OrderStatus.confirmed || o.status == OrderStatus.preparing,
    _Filter.served => o.status == OrderStatus.served,
    _Filter.paid => o.status == OrderStatus.paid,
  };
}

class _TableOrdersScreenState extends State<TableOrdersScreen> {
  late final Stream<List<Order>> _stream = ServerRepo.instance
      .tableOrdersStream(widget.tableId);
  _Filter _filter = _Filter.all;
  bool _creating = false;

  /// Ouvre une commande à la place du client (commande de vive voix, client
  /// sans téléphone…), enchaîne sur le menu pour saisir les produits, puis
  /// CONFIRME AUTOMATIQUEMENT au retour.
  ///
  /// La confirmation automatique se justifie ici : c'est le serveur lui-même
  /// qui prend la commande, à la table — l'étape « validation en salle » est
  /// donc réalisée au moment de la saisie. La commande passe malgré tout par
  /// `pending_confirmation` puis `confirmed` : le cycle et l'horodatage
  /// restent intacts, rien n'est court-circuité en base.
  ///
  /// Le passage à `confirmed` intervient APRÈS la saisie : confirmer à la
  /// création enverrait une commande vide en cuisine.
  Future<void> _newOrder() async {
    if (_creating) return;
    setState(() => _creating = true);

    final repo = ServerRepo.instance;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final orderId = await repo.createOrderForTable(widget.tableId);
      if (!mounted) return;
      setState(() => _creating = false);

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ServerMenuScreen(orderId: orderId, tableLabel: widget.tableLabel),
        ),
      );

      final order = await repo.orderDetail(orderId);
      if (order == null) return;

      if (order.itemCount == 0) {
        // Le serveur a fait demi-tour sans rien saisir : on annule plutôt que
        // de laisser une commande fantôme sur la table.
        await repo.advanceOrder(orderId, OrderStatus.cancelled);
        return;
      }

      if (order.status == OrderStatus.pendingConfirmation) {
        await repo.advanceOrder(orderId, OrderStatus.confirmed);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Commande confirmée · ${order.itemCount} article'
              '${order.itemCount > 1 ? 's' : ''} — envoyée en cuisine',
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _creating = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Commande non enregistrée : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: StreamBuilder<List<Order>>(
        stream: _stream,
        builder: (context, snap) {
          final all = snap.data ?? const <Order>[];
          final shown = all.where(_filter.matches).toList();
          final unpaid = all
              .where(
                (o) =>
                    o.status != OrderStatus.paid &&
                    o.status != OrderStatus.cancelled,
              )
              .fold<double>(0, (s, o) => s + o.subtotal);

          return Column(
            children: [
              _header(all.length, unpaid),
              _newOrderButton(),
              _filters(all),
              if (snap.connectionState == ConnectionState.waiting)
                const Expanded(
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  ),
                )
              else if (shown.isEmpty)
                Expanded(
                  child: EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: _filter == _Filter.all
                        ? 'Aucune commande'
                        : 'Aucune commande « ${_filter.label.toLowerCase()} »',
                    subtitle: _filter == _Filter.all
                        ? "Cette table n'a pas encore commandé."
                        : 'Changez de filtre pour voir les autres commandes.',
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 11),
                    itemBuilder: (context, i) => _orderCard(shown[i]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(int count, double unpaid) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.of(context).padding.top + 14,
        24,
        18,
      ),
      decoration: const BoxDecoration(
        color: AppColors.bgDeep,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            child: const Icon(
              Icons.arrow_back_ios_new,
              size: 20,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Table ${widget.tableLabel.replaceFirst('T', '')}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '$count commande${count > 1 ? 's' : ''}'
                  '${unpaid > 0 ? ' · ${unpaid.toStringAsFixed(2)} DT à encaisser' : ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// « Prendre la commande » — le serveur ouvre lui-même une commande pour
  /// cette table, sans attendre que le client la passe depuis son téléphone.
  Widget _newOrderButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 14),
      child: SizedBox(
        width: double.infinity,
        child: Material(
          color: AppColors.brand,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: _creating ? null : _newOrder,
            child: SizedBox(
              height: 50,
              child: Center(
                child: _creating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add, size: 19, color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            'Prendre la commande',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Chips de filtre avec le compteur de chaque statut.
  Widget _filters(List<Order> all) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
        children: [
          for (final f in _Filter.values) ...[
            _chip(f, all.where(f.matches).length),
            const SizedBox(width: 9),
          ],
        ],
      ),
    );
  }

  Widget _chip(_Filter f, int count) {
    final on = f == _filter;
    return Material(
      color: on ? AppColors.brand : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _filter = f),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Center(
            child: Text(
              count > 0 ? '${f.label} · $count' : f.label,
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Commande #${o.number}',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  StatusBadge(o.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${o.itemCount} article${o.itemCount > 1 ? 's' : ''} · '
                '${o.seatCount} convive${o.seatCount > 1 ? 's' : ''} · ${_timeAgo(o.placedAt)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              // Qui a commandé quoi, sans ouvrir le détail. Un convive sans
              // compte apparaît « client_anonyme » — c'est tout ce qu'on sait
              // de lui.
              if (o.participants.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in o.participants)
                      _dinerChip(
                        p,
                        o.items
                            .where((i) => i.dinerName == p.name)
                            .fold(0, (s, i) => s + i.qty),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.tint(o.paymentStatus.color, 0.14),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      o.paymentStatus.label,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: o.paymentStatus.color,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${o.subtotal.toStringAsFixed(2)} DT',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.brand,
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

  /// Pastille « nom du convive · nb d'articles ».
  Widget _dinerChip(Participant p, int items) {
    final color = p.isGuest ? AppColors.textMuted : AppColors.success;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.tint(color, 0.13),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            p.isGuest ? Icons.person_outline : Icons.person,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 5),
          // `ConstrainedBox` : un nom long ne doit pas pousser la pastille
          // hors de la carte.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 130),
            child: Text(
              items > 0 ? '${p.name} · $items' : p.name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return "à l'instant";
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
    return 'il y a ${diff.inDays} j';
  }
}
