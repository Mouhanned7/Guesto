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

  static const _avatarColors = [AppColors.brand, AppColors.info, Color(0xFF8A4FBE)];

  @override
  void initState() {
    super.initState();
    _load();
  }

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

  String _actionLabel(OrderStatus s) =>
      s == OrderStatus.pendingConfirmation ? 'Accepter la commande' : s.actionLabel;

  Future<void> _advance() async {
    final o = _order;
    final next = o?.status.next;
    if (o == null || next == null || _acting) return;
    setState(() => _acting = true);
    try {
      await _repo.advanceOrder(o.id, next);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_confirmMessage(next))),
      );
      Navigator.of(context).maybePop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _acting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Action impossible : $e'), backgroundColor: AppColors.danger),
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
            const Expanded(child: Center(child: CircularProgressIndicator(color: AppColors.brand)))
          else if (o == null)
            const Expanded(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Commande introuvable',
                subtitle: "Cette commande n'existe plus ou a été retirée.",
              ),
            )
          else ...[
            Expanded(child: _body(o)),
            _actions(o),
          ],
        ],
      ),
    );
  }

  Widget _headerBar(Order? o) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 14, 24, 18),
      decoration: const BoxDecoration(
        color: AppColors.bgDeep,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            child: const Icon(Icons.arrow_back_ios_new, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  o == null ? 'Commande' : 'Table ${o.tableLabel.replaceFirst('T', '')} · ${o.seatCount} convives',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                Text(
                  o == null ? '…' : 'Commande #${o.number} · $_timeAgo',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          if (o != null) StatusBadge(o.status),
        ],
      ),
    );
  }

  Widget _body(Order o) {
    final diners = o.byDiner;
    return ListView(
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
              Text('Total · ${o.itemCount} articles',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
              Text('${o.subtotal.toStringAsFixed(2)} DT',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.brand)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _actions(Order o) {
    final canAdvance = o.status.next != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, MediaQuery.of(context).padding.bottom + 16),
      child: Column(
        children: [
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ServerMenuScreen(orderId: o.id, tableLabel: o.tableLabel),
                ),
              ).then((_) => _load()),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.surfaceHi),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.restaurant_menu, size: 18, color: AppColors.brand),
                    SizedBox(width: 9),
                    Text('Ouvrir le menu · ajouter des produits',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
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
                    child: Icon(Icons.chat_bubble_outline, size: 22, color: AppColors.textPrimary),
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
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                              : Text(
                                  canAdvance ? _actionLabel(o.status) : o.status.label,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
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

  Widget _dinerHeader(Participant p, int index) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.isGuest ? const Color(0xFF2A3038) : _avatarColors[index % _avatarColors.length],
          ),
          child: p.isGuest
              ? const Icon(Icons.person_outline, size: 14, color: AppColors.textMuted)
              : Text(p.name.characters.first.toUpperCase(),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
        ),
        const SizedBox(width: 9),
        Text(p.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        const SizedBox(width: 9),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: p.isGuest ? AppColors.tint(AppColors.textMuted, 0.14) : AppColors.tint(AppColors.success, 0.15),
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
                Text(item.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                if (item.note != null)
                  Text(item.note!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('×${item.qty}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              const SizedBox(height: 2),
              Text('${item.total.toStringAsFixed(2)} DT',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.brand)),
            ],
          ),
        ],
      ),
    );
  }
}
