import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// The server's notification feed (orders, invitations, tips, ratings, system).
/// "Tout lire" flips all unread rows locally (no backend).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  // Local, mutable copy so "Tout lire" can rebuild the rows as read.
  late List<AppNotification> _items;

  @override
  void initState() {
    super.initState();
    _items = List<AppNotification>.of(MockData.notifications);
  }

  int get _unread => _items.where((n) => n.unread).length;

  void _markAllRead() {
    if (_unread == 0) return;
    setState(() {
      _items = _items
          .map((n) => AppNotification(
                title: n.title,
                body: n.body,
                timeAgo: n.timeAgo,
                kind: n.kind,
                unread: false,
              ))
          .toList();
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Toutes les notifications sont lues')),
      );
  }

  IconData _iconFor(NotifKind kind) => switch (kind) {
        NotifKind.order => Icons.receipt_long,
        NotifKind.invitation => Icons.group_add,
        NotifKind.tip => Icons.volunteer_activism,
        NotifKind.rating => Icons.star,
        NotifKind.system => Icons.info_outline,
      };

  Color _colorFor(NotifKind kind) => switch (kind) {
        NotifKind.order => AppColors.brand,
        NotifKind.invitation => AppColors.info,
        NotifKind.tip => AppColors.amber,
        NotifKind.rating => AppColors.star,
        NotifKind.system => AppColors.textMuted,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            ScreenHeader(
              title: 'Notifications',
              subtitle: _unread > 0 ? '$_unread non lues' : 'Tout est à jour',
              actions: [
                TextButton.icon(
                  onPressed: _markAllRead,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brand,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.done_all, size: 18),
                  label: const Text(
                    'Tout lire',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (_items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: EmptyState(
                  icon: Icons.notifications_none,
                  title: 'Aucune notification',
                  subtitle: 'Vous êtes à jour.',
                ),
              )
            else
              for (final n in _items) ...[
                _notifRow(n),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }

  Widget _notifRow(AppNotification n) {
    final color = _colorFor(n.kind);
    return SurfaceCard(
      color: n.unread ? AppColors.surfaceAlt : AppColors.surface,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.tint(color),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Icon(_iconFor(n.kind), size: 20, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n.title, style: AppText.title),
                const SizedBox(height: 3),
                Text(n.body, style: AppText.small),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(n.timeAgo, style: AppText.tiny),
              const SizedBox(height: 8),
              if (n.unread)
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.brand,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
