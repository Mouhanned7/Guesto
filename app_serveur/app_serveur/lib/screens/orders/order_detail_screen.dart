import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/util/format.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Full detail of a single order. Shows the 6-status lifecycle stepper, the
/// items grouped by diner, and the sticky action that advances the order.
/// The lifecycle is never short-circuited — nothing reaches the kitchen until
/// the server taps "Confirmer la commande" in the room.
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.order});
  final Order order;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late OrderStatus currentStatus;

  /// The lifecycle path shown in the stepper (cancelled excluded).
  static final _steps =
      OrderStatus.values.where((s) => s != OrderStatus.cancelled).toList();

  @override
  void initState() {
    super.initState();
    currentStatus = widget.order.status;
  }

  Order get order => widget.order;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: ScreenHeader(
                title: 'Commande #${order.number}',
                subtitle:
                    'Table ${order.tableLabel} · ${order.seatCount} couverts',
                actions: [
                  CircleIconButton(
                    icon: Icons.chat_bubble_outline,
                    onPressed: () =>
                        Navigator.pushNamed(context, '/messages'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  _stepper(),
                  const SizedBox(height: 20),
                  if (currentStatus == OrderStatus.pendingConfirmation) ...[
                    _confirmBanner(),
                    const SizedBox(height: 16),
                  ],
                  ..._dinerSections(),
                  const SizedBox(height: 4),
                  _summaryCard(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      GhostButton(
                        label: 'Ajouter des articles',
                        icon: Icons.add,
                        expand: false,
                        onPressed: () =>
                            Navigator.pushNamed(context, '/server-menu'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _bottomBar(),
          ],
        ),
      ),
    );
  }

  // ---- Status stepper -------------------------------------------------------
  Widget _stepper() {
    final currentIdx = _steps.indexOf(currentStatus);
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < _steps.length; i++)
            Expanded(
              child: Column(
                children: [
                  SizedBox(
                    height: 26,
                    child: Row(
                      children: [
                        Expanded(
                          child: i == 0
                              ? const SizedBox()
                              : _connector(i <= currentIdx),
                        ),
                        _dot(i, currentIdx),
                        Expanded(
                          child: i == _steps.length - 1
                              ? const SizedBox()
                              : _connector(i < currentIdx),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _steps[i].label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      height: 1.1,
                      fontWeight:
                          i == currentIdx ? FontWeight.w700 : FontWeight.w500,
                      color: i == currentIdx
                          ? AppColors.brand
                          : (i < currentIdx
                              ? AppColors.textSecondary
                              : AppColors.textFaint),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _connector(bool active) => Container(
        height: 2,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: active ? AppColors.success : AppColors.surfaceHi,
          borderRadius: BorderRadius.circular(2),
        ),
      );

  Widget _dot(int i, int currentIdx) {
    if (i < currentIdx) {
      return Container(
        width: 20,
        height: 20,
        decoration: const BoxDecoration(
            color: AppColors.success, shape: BoxShape.circle),
        child: const Icon(Icons.check, size: 12, color: Colors.white),
      );
    }
    if (i == currentIdx) {
      return Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: AppColors.brand,
          shape: BoxShape.circle,
          boxShadow: AppShadows.brand,
        ),
        child: Icon(_steps[i].icon, size: 14, color: Colors.white),
      );
    }
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.lineStrong),
      ),
    );
  }

  // ---- Confirmation banner --------------------------------------------------
  Widget _confirmBanner() {
    return SurfaceCard(
      color: AppColors.tint(AppColors.amber, 0.14),
      border: Border.all(color: AppColors.tint(AppColors.amber, 0.40)),
      child: Row(
        children: [
          const Icon(Icons.notifications_active_outlined,
              color: AppColors.amber, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Confirmation requise',
                    style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text('Cette commande attend votre confirmation en salle.',
                    style: AppText.small),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Items grouped by diner ----------------------------------------------
  List<Widget> _dinerSections() {
    final widgets = <Widget>[];
    for (final entry in order.byDiner.entries) {
      final items = entry.value;
      if (items.isEmpty) continue;
      final isGuest = order.participants
          .any((p) => p.name == entry.key && p.isGuest);
      widgets
        ..add(_dinerCard(entry.key, items, isGuest))
        ..add(const SizedBox(height: 12));
    }
    return widgets;
  }

  Widget _dinerCard(String name, List<OrderItem> items, bool isGuest) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(name: name, size: 28),
              const SizedBox(width: 10),
              Text(name,
                  style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              const SizedBox(width: 8),
              if (isGuest)
                const SoftBadge(
                    label: 'Invité',
                    color: AppColors.textMuted,
                    fontSize: 10),
            ],
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < items.length; i++) ...[
            _itemRow(items[i]),
            if (i != items.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child:
                    Divider(height: 1, thickness: 1, color: AppColors.line),
              ),
          ],
        ],
      ),
    );
  }

  Widget _itemRow(OrderItem item) {
    return Row(
      children: [
        AppImage(item.image, width: 48, height: 48, radius: 12),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.name,
                  style: AppText.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              if (item.note != null) ...[
                const SizedBox(height: 4),
                SoftBadge(
                    label: item.note!,
                    color: AppColors.amber,
                    fontSize: 10),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text('x${item.qty}',
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary)),
        const SizedBox(width: 12),
        Text(money(item.total),
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
      ],
    );
  }

  // ---- Summary --------------------------------------------------------------
  Widget _summaryCard() {
    return SurfaceCard(
      child: Column(
        children: [
          Row(
            children: [
              const Text('Sous-total', style: AppText.body),
              const Spacer(),
              Text(money(order.subtotal),
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.info_outline,
                  size: 13, color: AppColors.textMuted),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                    'Commission de service 8 % appliquée à la confirmation',
                    style: AppText.tiny),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- Sticky bottom action -------------------------------------------------
  Widget _bottomBar() {
    final next = currentStatus.next;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: const BoxDecoration(
        color: AppColors.bg,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: next != null
          ? PrimaryButton(
              label: currentStatus.actionLabel,
              icon: _actionIcon(currentStatus),
              onPressed: () {
                final from = currentStatus;
                setState(() => currentStatus = next);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(_snackFor(from))),
                );
              },
            )
          : Row(
              children: [
                const Expanded(
                  child: Opacity(
                    opacity: 0.7,
                    child: GhostButton(
                      label: 'Commande terminée',
                      icon: Icons.check_circle_outline,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                PaymentBadge(order.paymentStatus),
              ],
            ),
    );
  }

  IconData _actionIcon(OrderStatus s) => switch (s) {
        OrderStatus.pendingConfirmation => Icons.check_circle_outline,
        OrderStatus.confirmed => Icons.local_fire_department_outlined,
        OrderStatus.preparing => Icons.room_service_outlined,
        OrderStatus.served => Icons.payments_outlined,
        _ => Icons.check,
      };

  String _snackFor(OrderStatus from) => switch (from) {
        OrderStatus.pendingConfirmation =>
          'Commande confirmée — envoyée en cuisine',
        OrderStatus.confirmed => 'Commande en préparation en cuisine',
        OrderStatus.preparing => 'Commande marquée comme servie',
        OrderStatus.served => 'Commande encaissée — merci !',
        _ => 'Statut mis à jour',
      };
}
