import 'package:flutter/material.dart';
import 'package:app_serveur/theme/app_colors.dart';

/// Onglet "Alertes" — notifications (maquette « notifications »).
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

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
                  children: const [
                    Text('Récentes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    Text('Tout marquer lu', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.brand)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                child: Column(
                  children: [
                    _notifRow(
                      iconBox: Icons.shopping_cart_outlined,
                      boxColor: AppColors.brand,
                      iconColor: Colors.white,
                      title: 'Nouvelle commande · Table 4',
                      time: 'il y a 2 min',
                      unread: true,
                    ),
                    const SizedBox(height: 11),
                    _notifRow(
                      iconBox: Icons.star,
                      boxColor: AppColors.star,
                      iconColor: Colors.white,
                      title: 'Nouvel avis · Table 2 ★★★★★',
                      time: 'il y a 14 min',
                      unread: false,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggle() {
    return Container(
      width: 44,
      height: 26,
      padding: const EdgeInsets.all(3),
      alignment: Alignment.centerRight,
      decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(13)),
      child: Container(
        width: 20,
        height: 20,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.surface),
      ),
    );
  }

  Widget _notifRow({
    required IconData iconBox,
    required Color boxColor,
    required Color iconColor,
    required String title,
    required String time,
    required bool unread,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: boxColor, borderRadius: BorderRadius.circular(11)),
            child: Icon(iconBox, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const SizedBox(height: 1),
                Text(time, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
              ],
            ),
          ),
          if (unread)
            Container(width: 9, height: 9, decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.brand)),
        ],
      ),
    );
  }
}
