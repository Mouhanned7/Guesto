import 'package:flutter/material.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Onglet "Alertes" — notifications (maquette « notifications »).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<AppNotification>> _future;
  bool _pushOn = true;

  @override
  void initState() {
    super.initState();
    _future = ServerRepo.instance.notifications();
  }

  void _reload() {
    setState(() {
      _future = ServerRepo.instance.notifications();
    });
  }

  Future<void> _markAllRead() async {
    await ServerRepo.instance.markAllNotificationsRead();
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 18, 24, 0),
                child: Text('Notifications', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              ),
              // ---- alertes push (toggle) -----------------------------------
              Container(
                margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(22)),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: AppColors.surfaceOnDeep, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.notifications_none, size: 20, color: AppColors.brand),
                    ),
                    const SizedBox(width: 13),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Alertes push', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                          SizedBox(height: 1),
                          Text('Son + vibration', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    _toggle(),
                  ],
                ),
              ),
              // ---- récentes -------------------------------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Récentes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    GestureDetector(
                      onTap: _markAllRead,
                      child: const Text('Tout marquer lu', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.brand)),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                child: FutureBuilder<List<AppNotification>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.only(top: 48),
                        child: Center(child: CircularProgressIndicator(color: AppColors.brand)),
                      );
                    }
                    final items = snapshot.data ?? const <AppNotification>[];
                    if (items.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.only(top: 24),
                        child: EmptyState(
                          icon: Icons.notifications_none,
                          title: 'Aucune notification',
                          subtitle: 'Vous serez alerté ici des nouvelles commandes, avis et invitations.',
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          if (i > 0) const SizedBox(height: 11),
                          _notifRow(items[i]),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggle() {
    return GestureDetector(
      onTap: () => setState(() => _pushOn = !_pushOn),
      child: Container(
        width: 44,
        height: 26,
        padding: const EdgeInsets.all(3),
        alignment: _pushOn ? Alignment.centerRight : Alignment.centerLeft,
        decoration: BoxDecoration(
          color: _pushOn ? AppColors.brand : AppColors.surfaceOnDeep,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.surface),
        ),
      ),
    );
  }

  Widget _notifRow(AppNotification n) {
    final IconData iconBox;
    final Color boxColor;
    switch (n.kind) {
      case NotifKind.order:
        iconBox = Icons.shopping_cart_outlined;
        boxColor = AppColors.brand;
        break;
      case NotifKind.invitation:
        iconBox = Icons.group_add_outlined;
        boxColor = AppColors.info;
        break;
      case NotifKind.tip:
        iconBox = Icons.volunteer_activism_outlined;
        boxColor = AppColors.success;
        break;
      case NotifKind.rating:
        iconBox = Icons.star;
        boxColor = AppColors.star;
        break;
      case NotifKind.system:
        iconBox = Icons.info_outline;
        boxColor = AppColors.textMuted;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: boxColor, borderRadius: BorderRadius.circular(11)),
            child: Icon(iconBox, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const SizedBox(height: 1),
                Text(n.timeAgo, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
              ],
            ),
          ),
          if (n.unread)
            Container(width: 9, height: 9, decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.brand)),
        ],
      ),
    );
  }
}
