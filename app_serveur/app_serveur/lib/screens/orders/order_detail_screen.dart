import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'server_menu_screen.dart';

/// Détail d'une commande (données Supabase) — groupée par convive, avec les
/// actions du cycle de vie (Accepter → confirmée → cuisine → servie → encaisser).
class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _repo = ServerRepo.instance;
  Order? _order;
  bool _loading = true;
  bool _acting = false;

  /// Statut EN DIRECT : la commande peut avancer ailleurs (back-office,
  /// collègue, paiement du client) pendant que cet écran est ouvert.
  StreamSubscription<Order?>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = _repo
        .orderDetailStream(widget.orderId)
        .listen(
          (o) {
            if (!mounted) return;
            setState(() {
              _order = o;
              _loading = false;
            });
          },
          onError: (_) {
            if (mounted) setState(() => _loading = false);
          },
        );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  /// Rechargement MANUEL (tirer pour rafraîchir / bouton) : le flux temps réel
  /// couvre le cas normal, ceci rend la main quand le websocket est tombé
  /// (veille du téléphone, wifi du restaurant, tunnel).
  Future<void> _load() async {
    try {
      final o = await _repo.orderDetail(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = o;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _timeAgo {
    final o = _order;
    if (o == null) return '';
    final m = DateTime.now().difference(o.placedAt).inMinutes;
    return m < 60 ? 'il y a $m min' : 'il y a ${m ~/ 60} h';
  }

  String _actionLabel(OrderStatus s) => s == OrderStatus.pendingConfirmation
      ? 'Accepter la commande'
      : s.actionLabel;

  Future<void> _advance() async {
    final o = _order;
    final next = o?.status.next;
    if (o == null || next == null || _acting) return;
    setState(() => _acting = true);
    try {
      await _repo.advanceOrder(o.id, next);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_confirmMessage(next))));
      Navigator.of(context).maybePop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _acting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Action impossible : $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  /// Annulation — possible à toutes les étapes sauf encaissée / déjà annulée.
  /// Le motif est obligatoire : une annulation après passage en cuisine est une
  /// perte sèche, elle doit être justifiée et imputable.
  Future<void> _cancel() async {
    final o = _order;
    if (o == null || _acting) return;

    final reason = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      // Sans `isScrollControlled`, la feuille est plafonnée à ~56 % de la
      // hauteur de l'écran : les motifs et le pied de page débordaient sur un
      // téléphone court (« BOTTOM OVERFLOWED BY … »).
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceHi,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Annuler la commande',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  o.status == OrderStatus.pendingConfirmation
                      ? "La commande n'est pas encore partie en cuisine."
                      : 'La cuisine a déjà commencé — prévenez-la après cette annulation.',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                for (final r in ServerRepo.cancelReasons)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.of(ctx).pop(r),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Text(
                            r,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Garder la commande',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (reason == null || !mounted) return;

    setState(() => _acting = true);
    try {
      await _repo.cancelOrder(o.id, reason);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Commande annulée')));
      Navigator.of(context).maybePop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _acting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Annulation impossible : $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  String _confirmMessage(OrderStatus to) => switch (to) {
    OrderStatus.confirmed => 'Commande confirmée — envoyée en cuisine',
    OrderStatus.preparing => 'Commande envoyée en cuisine',
    OrderStatus.served => 'Commande marquée comme prête',
    OrderStatus.paid => 'Paiement confirmé — table libérée',
    _ => 'Commande mise à jour',
  };

  @override
  Widget build(BuildContext context) {
    final o = _order;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          _headerBar(o),
          if (_loading)
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
            )
          else if (o == null)
            const Expanded(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Commande introuvable',
                subtitle: "Cette commande n'existe plus ou a été retirée.",
              ),
            )
          else ...[
            // Le détail suit la commande en TEMPS RÉEL ; ce tirer-pour-
            // rafraîchir reste le filet de sécurité quand le websocket est
            // tombé sans prévenir.
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                color: AppColors.brand,
                child: _body(o),
              ),
            ),
            _actions(o),
          ],
        ],
      ),
    );
  }

  Widget _headerBar(Order? o) {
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
                  o == null
                      ? 'Commande'
                      : 'Table ${o.tableLabel.replaceFirst('T', '')}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  o == null ? '…' : 'Commande #${o.number} · $_timeAgo',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (o != null) StatusBadge(o.status),
          const SizedBox(width: 10),
          // Actualisation manuelle, en plus du tirer-pour-rafraîchir.
          InkWell(
            onTap: _load,
            borderRadius: BorderRadius.circular(10),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.refresh, size: 21, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// Bandeau « ajouts à valider » : le client a commandé depuis son téléphone
  /// alors que la commande était déjà partie en salle/cuisine.
  Widget _pendingBanner(Order o) {
    final n = o.pendingCount;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.tint(AppColors.amber, 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.amber, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$n ajout${n > 1 ? 's' : ''} du client à valider',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Accepter les envoie en cuisine sur la même commande. '
            'Refuser prévient le client avec le motif.',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'Accepter',
                  icon: Icons.check,
                  onPressed: _acting ? null : () => _decideAdditions(true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(15),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(15),
                    onTap: _acting ? null : _askRejectReason,
                    child: const SizedBox(
                      height: 50,
                      child: Center(
                        child: Text(
                          'Refuser…',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Motif de refus — obligatoire : c'est lui que le client reçoit.
  Future<void> _askRejectReason() async {
    const reasons = [
      'Produit épuisé',
      'Cuisine fermée',
      'Commande déjà en préparation',
      'Autre raison',
    ];
    final reason = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      // Sans `isScrollControlled`, la feuille est plafonnée à ~56 % de la
      // hauteur de l'écran : les motifs et le pied de page débordaient sur un
      // téléphone court (« BOTTOM OVERFLOWED BY … »).
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Refuser les ajouts',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Le client sera prévenu immédiatement, avec ce motif.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                for (final r in reasons) ...[
                  Material(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(13),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () => Navigator.pop(ctx, r),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        child: Text(
                          r,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (reason != null) await _decideAdditions(false, reason: reason);
  }

  Future<void> _decideAdditions(bool accept, {String? reason}) async {
    if (_acting) return;
    setState(() => _acting = true);
    try {
      await _repo.decidePendingAdditions(
        widget.orderId,
        accept: accept,
        reason: reason,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? 'Ajouts acceptés — ils rejoignent la commande.'
                : 'Ajouts refusés — le client est prévenu.',
          ),
          backgroundColor: accept ? AppColors.success : AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Action impossible : $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Widget _body(Order o) {
    return ListView(
      // Toujours scrollable, même quand le contenu tient à l'écran : sans
      // cela le geste tirer-pour-rafraîchir ne se déclenche pas.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      children: [
        // Commentaire transmis par le client AVEC sa commande : en tête, avant
        // même les articles — c'est souvent une allergie, la cuisine doit le
        // lire avant de lancer quoi que ce soit.
        if (o.note.trim().isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.tint(AppColors.amber, 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.amber.withValues(alpha: .55)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'COMMENTAIRE DU CLIENT',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .6,
                    color: AppColors.amber,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  o.note,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        // Ajouts du client APRÈS confirmation : le serveur tranche ici.
        // Accepter → même commande, même addition. Refuser → motif obligatoire,
        // transmis au client par notification (trigger SQL).
        if (o.pendingCount > 0) ...[
          _pendingBanner(o),
          const SizedBox(height: 12),
        ],
        // Liste À PLAT : le regroupement par convive a été retiré (le concept
        // de « personnes » n'apparaît plus dans les apps).
        for (final item in o.items) ...[
          _itemCard(item),
          const SizedBox(height: 9),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total · ${o.itemCount} articles',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                '${o.subtotal.toStringAsFixed(2)} DT',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.brand,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Étapes que le SERVEUR pilote depuis l'app : accepter la commande et
  /// encaisser. « Passer en préparation » et « Marquer prête » appartiennent
  /// à la cuisine, via le back-office — les proposer ici faisait avancer des
  /// tickets que la cuisine n'avait pas encore traités.
  static const _serverSteps = {
    OrderStatus.pendingConfirmation,
    OrderStatus.served,
  };

  /// Peut-on encore AJOUTER des produits ? Oui tant que la commande n'est ni
  /// prête, ni encaissée, ni annulée : après « Prête », l'addition est censée
  /// être figée — le serveur ouvre alors une nouvelle commande sur la table.
  bool _canAddProducts(Order o) => switch (o.status) {
    OrderStatus.selection ||
    OrderStatus.pendingConfirmation ||
    OrderStatus.confirmed ||
    OrderStatus.preparing => true,
    _ => false,
  };

  /// Ouvre les écrans de saisie (catégories → produits → panier) SUR cette
  /// commande, puis relit le détail au retour.
  Future<void> _addProducts(Order o) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ServerMenuScreen(orderId: o.id, tableLabel: o.tableLabel),
      ),
    );
    if (mounted) await _load();
  }

  Widget _actions(Order o) {
    final canAdvance = o.status.next != null && _serverSteps.contains(o.status);
    // Une commande encaissée ne s'annule pas : elle se rembourse.
    final canCancel =
        o.status != OrderStatus.paid && o.status != OrderStatus.cancelled;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        MediaQuery.of(context).padding.bottom + 16,
      ),
      child: Column(
        children: [
          Row(
            children: [
              // AJOUTER DES PRODUITS à la commande — mêmes écrans que la
              // saisie serveur (« Prendre la commande ») : catégories,
              // steppers, panier. Réservé aux commandes pas encore prêtes.
              if (_canAddProducts(o)) ...[
                Material(
                  color: AppColors.tint(AppColors.brand, 0.16),
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: _acting ? null : () => _addProducts(o),
                    child: const SizedBox(
                      width: 56,
                      height: 56,
                      child: Icon(Icons.add, size: 24, color: AppColors.brand),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.pushNamed(context, '/messages'),
                  child: const SizedBox(
                    width: 56,
                    height: 56,
                    child: Icon(
                      Icons.chat_bubble_outline,
                      size: 22,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Opacity(
                  opacity: canAdvance ? 1 : 0.5,
                  child: Material(
                    color: AppColors.brand,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: canAdvance && !_acting ? _advance : null,
                      child: SizedBox(
                        height: 56,
                        child: Center(
                          child: _acting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  canAdvance
                                      ? _actionLabel(o.status)
                                      : o.status == OrderStatus.confirmed ||
                                            o.status == OrderStatus.preparing
                                      ? 'En cuisine — suivi par la caisse'
                                      : o.status.label,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (canCancel) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: _acting ? null : _cancel,
              child: const Text(
                'Annuler la commande',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.danger,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _itemCard(OrderItem item) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        // Ajout en attente : cadre ambre pour le repérer d'un coup d'œil.
        border: item.isPending
            ? Border.all(color: AppColors.amber, width: 1.4)
            : null,
      ),
      child: Row(
        children: [
          Opacity(
            opacity: item.isRejected ? 0.45 : 1,
            child: AppImage(item.image, width: 54, height: 54, radius: 13),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: item.isRejected
                        ? AppColors.textMuted
                        : AppColors.textPrimary,
                    decoration: item.isRejected
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                if (item.note != null)
                  Text(
                    item.note!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                if (item.isPending || item.isRejected)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.tint(
                          item.isPending
                              ? AppColors.amber
                              : AppColors.textMuted,
                          0.15,
                        ),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        item.isPending ? 'Ajout à valider' : 'Refusé',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: item.isPending
                              ? AppColors.amber
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '×${item.qty}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${item.total.toStringAsFixed(2)} DT',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brand,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
