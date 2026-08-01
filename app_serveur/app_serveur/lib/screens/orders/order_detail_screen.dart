import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';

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

  static const _avatarColors = [
    AppColors.brand,
    AppColors.info,
    Color(0xFF8A4FBE),
  ];

  @override
  void initState() {
    super.initState();
    _sub = _repo.orderDetailStream(widget.orderId).listen(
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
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
    OrderStatus.served => 'Commande marquée comme servie',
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
                  o == null
                      ? 'Commande'
                      : 'Table ${o.tableLabel.replaceFirst('T', '')} · ${o.seatCount} convives',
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

  Widget _body(Order o) {
    final diners = o.byDiner;
    return ListView(
      // Toujours scrollable, même quand le contenu tient à l'écran : sans
      // cela le geste tirer-pour-rafraîchir ne se déclenche pas.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      children: [
        for (final (i, p) in o.participants.indexed) ...[
          _dinerHeader(p, i),
          const SizedBox(height: 9),
          for (final item in diners[p.name] ?? <OrderItem>[]) ...[
            _itemCard(item, dashed: p.isGuest),
            const SizedBox(height: 9),
          ],
          const SizedBox(height: 7),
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

  Widget _actions(Order o) {
    final canAdvance = o.status.next != null;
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
          // L'ajout de produits à une commande DÉJÀ ENVOYÉE a été retiré :
          // une commande confirmée part en cuisine, la compléter après coup
          // fausse la préparation et l'addition. Le serveur ouvre une
          // nouvelle commande depuis la table (« Prendre la commande »), et
          // le client peut lui-même ajouter depuis son téléphone.
          Row(
            children: [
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

  Widget _dinerHeader(Participant p, int index) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.isGuest
                ? const Color(0xFF2A3038)
                : _avatarColors[index % _avatarColors.length],
          ),
          child: p.isGuest
              ? const Icon(
                  Icons.person_outline,
                  size: 14,
                  color: AppColors.textMuted,
                )
              : Text(
                  p.name.characters.first.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
        ),
        const SizedBox(width: 9),
        Text(
          p.name,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(width: 9),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: p.isGuest
                ? AppColors.tint(AppColors.textMuted, 0.14)
                : AppColors.tint(AppColors.success, 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            p.isGuest ? 'Sans compte' : 'Compte',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: p.isGuest ? AppColors.textMuted : AppColors.success,
            ),
          ),
        ),
      ],
    );
  }

  Widget _itemCard(OrderItem item, {bool dashed = false}) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: dashed ? Border.all(color: AppColors.surfaceHi) : null,
      ),
      child: Row(
        children: [
          AppImage(item.image, width: 54, height: 54, radius: 13),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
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
