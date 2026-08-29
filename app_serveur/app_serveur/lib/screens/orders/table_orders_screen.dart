import 'package:flutter/material.dart';

import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'order_detail_screen.dart';
import 'server_menu_screen.dart';

/// Les commandes EN COURS d'UNE table, filtrables par statut.
///
/// Ouvert en appuyant sur une table du plan de salle. On n'y voit que le
/// service en cours — ni payé, ni annulé : devant la table, seul compte ce
/// qu'il reste à faire, et les services précédents repoussaient l'addition en
/// cours hors de l'écran. L'historique se consulte depuis le profil.
/// Mise à jour en temps réel.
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

/// Filtres proposés au serveur.
///
/// Plus de chip « Payées » : l'écran ne charge plus que les commandes
/// ouvertes, elle serait toujours vide.
enum _Filter { all, toDo, inProgress, served }

extension _FilterX on _Filter {
  String get label => switch (this) {
    _Filter.all => 'Toutes',
    _Filter.toDo => 'À confirmer',
    _Filter.inProgress => 'En cours',
    _Filter.served => 'Prêtes',
  };

  bool matches(Order o) => switch (this) {
    _Filter.all => true,
    _Filter.toDo => o.status == OrderStatus.pendingConfirmation,
    _Filter.inProgress =>
      o.status == OrderStatus.confirmed || o.status == OrderStatus.preparing,
    _Filter.served => o.status == OrderStatus.served,
  };
}

class _TableOrdersScreenState extends State<TableOrdersScreen> {
  late final Stream<List<Order>> _stream = ServerRepo.instance
      .tableOrdersStream(widget.tableId);
  _Filter _filter = _Filter.all;
  bool _creating = false;
  bool _paying = false;

  /// Ouvre une commande à la place du client (commande de vive voix, client
  /// sans téléphone…), enchaîne sur le menu pour saisir les produits, puis
  /// RÉCAPITULE la saisie au retour pour que le serveur tranche.
  ///
  /// La commande passe par `pending_confirmation` puis `confirmed` : le cycle
  /// et l'horodatage restent intacts, rien n'est court-circuité en base.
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

      // Rien ne part en cuisine sans un geste explicite : on récapitule la
      // saisie et le serveur tranche.
      if (order.status == OrderStatus.pendingConfirmation) {
        await _reviewOrder(order);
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

  /// Récapitulatif de fin de saisie : les produits, puis « Rejeter » ou
  /// « Confirmer ».
  ///
  /// Remplace l'ancienne confirmation automatique au retour du menu. Une
  /// commande partait en cuisine sans que personne ne l'ait relue — une erreur
  /// de saisie ne se rattrapait qu'après coup, en annulant.
  ///
  /// Fermer la fenêtre sans choisir laisse la commande « à confirmer » : elle
  /// reste dans la liste de la table, rien n'est perdu.
  Future<void> _reviewOrder(Order o) async {
    final repo = ServerRepo.instance;
    final messenger = ScaffoldMessenger.of(context);
    final items = o.items.where((i) => !i.isRejected).toList();

    final choice = await showDialog<String>(
      context: context,
      builder: (dialog) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 40),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Commande #${o.number}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Table ${widget.tableLabel.replaceFirst('T', '')} · '
                '${o.itemCount} article${o.itemCount > 1 ? 's' : ''}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(dialog).size.height * .4,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _reviewLine(items[i]),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text(
                    'Total',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${o.subtotal.toStringAsFixed(2)} DT',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.brand,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  // REJETER d'abord, sans aplat : c'est le geste qu'on ne doit
                  // pas déclencher en visant son voisin.
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialog).pop('reject'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        side: const BorderSide(color: AppColors.danger),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Rejeter',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(dialog).pop('confirm'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.success,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Confirmer',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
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

    if (choice == null || !mounted) return;
    try {
      if (choice == 'confirm') {
        await repo.advanceOrder(o.id, OrderStatus.confirmed);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Commande confirmée · ${o.itemCount} article'
              '${o.itemCount > 1 ? 's' : ''} — envoyée en cuisine',
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        await repo.cancelOrder(o.id, 'Erreur de saisie');
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Commande rejetée — rien n\'est parti en cuisine'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Action impossible : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _reviewLine(OrderItem it) {
    return Row(
      children: [
        AppImage(it.image, width: 42, height: 42, radius: 11),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                it.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${it.qty} × ${it.price.toStringAsFixed(2)} DT',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              // Type et suppléments choisis (« Fraise, + Nutella ») : le
              // serveur doit les relire AVANT de confirmer.
              if ((it.note ?? '').trim().isNotEmpty)
                Text(
                  it.note!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    color: AppColors.brand,
                  ),
                ),
            ],
          ),
        ),
        Text(
          '${it.total.toStringAsFixed(2)} DT',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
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
              // Toutes les commandes de la table sont « Prêtes » : on propose
              // d'encaisser la table entière en un geste.
              if (all.isNotEmpty &&
                  all.every((o) => o.status == OrderStatus.served))
                _payAllButton(all),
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
                        ? 'Aucune commande en cours'
                        : 'Aucune commande « ${_filter.label.toLowerCase()} »',
                    subtitle: _filter == _Filter.all
                        ? 'Cette table est libre. Les commandes déjà réglées '
                              'sont dans l\'historique, depuis votre profil.'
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
          const DeepBackButton(),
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
                  '$count commande${count > 1 ? 's' : ''} en cours'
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

  /// « Payer tout » — visible quand TOUTES les commandes de la table sont
  /// prêtes : le récapitulatif complet s'affiche, puis un geste encaisse tout.
  Widget _payAllButton(List<Order> orders) {
    final total = orders.fold<double>(0, (s, o) => s + o.subtotal);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
      child: SizedBox(
        width: double.infinity,
        child: Material(
          color: AppColors.success,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: _paying ? null : () => _payAll(orders),
            child: SizedBox(
              height: 50,
              child: Center(
                child: _paying
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.payments_outlined,
                            size: 19,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Payer tout · ${total.toStringAsFixed(2)} DT',
                            style: const TextStyle(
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

  /// Récapitulatif d'encaissement : le total de la table, le total de CHAQUE
  /// commande et le prix de chaque produit — défilement vertical pour tout
  /// voir — puis la confirmation qui passe toutes les commandes « Payée ».
  Future<void> _payAll(List<Order> orders) async {
    final total = orders.fold<double>(0, (s, o) => s + o.subtotal);
    final messenger = ScaffoldMessenger.of(context);
    final repo = ServerRepo.instance;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 40),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Encaisser la table '
                '${widget.tableLabel.replaceFirst('T', '')}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${orders.length} commande${orders.length > 1 ? 's' : ''} '
                'prête${orders.length > 1 ? 's' : ''} à régler',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(dialog).size.height * .5,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: AppColors.surfaceHi),
                  ),
                  itemBuilder: (_, i) => _payAllOrderBlock(orders[i]),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text(
                    'Total de la table',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${total.toStringAsFixed(2)} DT',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.brand,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialog).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        side: const BorderSide(color: AppColors.surfaceHi),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Annuler',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(dialog).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.success,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Encaisser tout',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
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
    if (ok != true || !mounted) return;

    setState(() => _paying = true);
    try {
      // Encaissements SÉQUENTIELS : si l'un échoue (transition refusée), les
      // suivants ne partent pas et l'erreur dit où on en est.
      for (final o in orders) {
        await repo.advanceOrder(o.id, OrderStatus.paid);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Table encaissée · ${total.toStringAsFixed(2)} DT — '
            '${orders.length} commande${orders.length > 1 ? 's' : ''}',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Encaissement impossible : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  /// Une commande du récapitulatif : son numéro, son total, puis chaque
  /// produit avec quantité et prix.
  Widget _payAllOrderBlock(Order o) {
    final items = o.items.where((i) => !i.isRejected).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Commande #${o.number}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            Text(
              '${o.subtotal.toStringAsFixed(2)} DT',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.brand,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final it in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${it.qty} × ${it.name}'
                    '${(it.note ?? '').trim().isNotEmpty ? ' (${it.note})' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Text(
                  '${it.total.toStringAsFixed(2)} DT',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
      ],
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
                '${o.itemCount} article${o.itemCount > 1 ? 's' : ''} · ${_timeAgo(o.placedAt)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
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

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return "à l'instant";
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
    return 'il y a ${diff.inDays} j';
  }
}
