import 'package:flutter/material.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'package:app_serveur/screens/orders/order_detail_screen.dart';
import 'package:app_serveur/data/push_service.dart';

/// Onglet "Alertes" — notifications (maquette « notifications »).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  // Flux temps réel : une nouvelle commande apparaît sans rafraîchir.
  Stream<List<AppNotification>> _stream = ServerRepo.instance
      .notificationsStream();

  /// Dernière liste chargée à la main — sert d'`initialData` au flux recréé,
  /// pour que l'écran n'affiche pas un spinner alors qu'on vient de recevoir
  /// les données.
  List<AppNotification>? _seed;
  bool _pushOn = true;

  Future<void> _markAllRead() async {
    await ServerRepo.instance.markAllNotificationsRead();
  }

  /// Tirer pour rafraîchir : relit les notifications ET rouvre un flux neuf.
  ///
  /// Rouvrir le flux est le point important : un websocket Realtime tombé
  /// (veille du téléphone, changement de réseau) ne se reconnecte pas toujours,
  /// et l'écran reste alors muet sans rien signaler.
  Future<void> _refresh() async {
    final fresh = await ServerRepo.instance.notifications();
    if (!mounted) return;
    setState(() {
      _seed = fresh;
      _stream = ServerRepo.instance.notificationsStream();
    });
  }

  /// Ouvre l'écran VISÉ par la notification, sans détour : la commande à
  /// confirmer, la conversation du message reçu, ou les invitations d'équipe.
  void _open(AppNotification n) {
    if (n.hasOrder) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderDetailScreen(orderId: n.orderId!),
        ),
      );
      return;
    }
    if (n.hasThread) {
      PushService.openThread(n.threadId!);
      return;
    }
    // Réponse de l'équipe Guesto : ouvre le fil support.
    if (n.isSupport) {
      Navigator.pushNamed(context, '/support');
      return;
    }
    if (n.kind == NotifKind.invitation) {
      Navigator.pushNamed(context, '/invitations');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.brand,
          backgroundColor: AppColors.surface,
          onRefresh: _refresh,
          child: SingleChildScrollView(
            // Sans alerte, la page ne déborde pas : il faut forcer le
            // défilement pour que le geste reste possible.
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(24, 18, 24, 0),
                  child: Text(
                    'Notifications',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                // ---- alertes push (toggle) -----------------------------------
                Container(
                  margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceOnDeep,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.notifications_none,
                          size: 20,
                          color: AppColors.brand,
                        ),
                      ),
                      const SizedBox(width: 13),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Alertes push',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 1),
                            Text(
                              'Son + vibration',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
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
                      const Text(
                        'Récentes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      GestureDetector(
                        onTap: _markAllRead,
                        child: const Text(
                          'Tout marquer lu',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.brand,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                  child: StreamBuilder<List<AppNotification>>(
                    stream: _stream,
                    initialData: _seed,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Padding(
                          padding: EdgeInsets.only(top: 48),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.brand,
                            ),
                          ),
                        );
                      }
                      final items = snapshot.data ?? const <AppNotification>[];
                      if (items.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.only(top: 24),
                          child: EmptyState(
                            icon: Icons.notifications_none,
                            title: 'Aucune notification',
                            subtitle:
                                'Vous serez alerté ici des nouvelles commandes, avis et invitations.',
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
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surface,
          ),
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
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        // La carte entière est cliquable dès que la notification mène quelque
        // part (commande, conversation, invitation).
        onTap: n.isActionable ? () => _open(n) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: boxColor,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(iconBox, size: 18, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n.title,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (n.body.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            n.body,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                              height: 1.35,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 2),
                        Text(
                          n.timeAgo,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (n.unread)
                    Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.brand,
                      ),
                    ),
                ],
              ),
              // Raccourci explicite : le serveur confirme la commande en 2 taps.
              if (n.hasOrder) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: Material(
                    color: AppColors.tint(AppColors.brand, 0.14),
                    borderRadius: BorderRadius.circular(11),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(11),
                      onTap: () => _open(n),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 9),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 15,
                              color: AppColors.brand,
                            ),
                            SizedBox(width: 7),
                            Text(
                              'Voir la commande',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.brand,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
