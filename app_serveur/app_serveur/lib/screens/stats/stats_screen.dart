import 'package:flutter/material.dart';
import 'package:app_serveur/data/app_images.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'package:app_serveur/screens/orders/history_screen.dart';

/// Onglet "Stats" — performance & avis (maquette « analytics & reviews »).
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('Performance', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  Row(
                    children: [
                      Text('Cette semaine', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                      SizedBox(width: 5),
                      Icon(Icons.keyboard_arrow_down, size: 17, color: AppColors.textMuted),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _revenueCard(),
                    _myOrders(context),
                    _smallStats(),
                    _sectionHeader('Avis récents', 'Voir tout'),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                      child: Column(
                        children: [
                          _reviewCard(Img.avatarLeilaM, 'Leïla M.', 'Table 2 · Biryani', '★★★★★',
                              '« Service rapide et le biryani était parfait. On revient ! »'),
                          const SizedBox(height: 11),
                          _reviewCard(Img.avatarYanisB, 'Yanis B.', 'Table 7 · Noodles', '★★★★☆',
                              '« Très bon, un peu d\'attente mais l\'accueil était top. »'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- carte revenu + mini bar chart --------------------------------------
  Widget _revenueCard() {
    const bars = [
      (0.42, false), (0.58, false), (0.50, false), (0.74, true), (0.64, false), (0.88, true), (1.0, true),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(color: AppColors.bgDeep, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Revenu généré', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Text('\$4,820', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1)),
              SizedBox(width: 9),
              Padding(
                padding: EdgeInsets.only(bottom: 5),
                child: Text('+18%', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.success)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 64,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (h, hot) in bars) ...[
                  Expanded(
                    child: Container(
                      height: 64 * h,
                      decoration: BoxDecoration(
                        color: hot ? AppColors.brand : const Color(0xFF252C35),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  if ((h, hot) != bars.last) const SizedBox(width: 9),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- mes commandes -------------------------------------------------------
  Widget _myOrders(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Mes commandes', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
          const SizedBox(height: 10),
          Row(
            children: [
              _orderStat('12', "Aujourd'hui", gradient: true),
              const SizedBox(width: 10),
              _orderStat('68', 'Cette semaine'),
              const SizedBox(width: 10),
              _orderStat('210', 'Total'),
            ],
          ),
          const SizedBox(height: 10),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(color: AppColors.tint(AppColors.success, 0.15), borderRadius: BorderRadius.circular(9)),
                      child: const Icon(Icons.check, size: 16, color: AppColors.success),
                    ),
                    const SizedBox(width: 9),
                    const Expanded(
                      child: Text('9 servies · 3 en cours', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    ),
                    const Text('Voir', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.brand)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _orderStat(String value, String label, {bool gradient = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: gradient ? AppColors.brandGradient : null,
          color: gradient ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: gradient ? Colors.white : AppColors.textPrimary, height: 1.1)),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: gradient ? Colors.white.withValues(alpha: 0.9) : AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  // ---- note moyenne / avis clients -----------------------------------------
  Widget _smallStats() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Row(
                    children: [
                      Icon(Icons.star, size: 16, color: AppColors.star),
                      SizedBox(width: 5),
                      Text('4.8', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    ],
                  ),
                  SizedBox(height: 2),
                  Text('Note moyenne', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('126', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  SizedBox(height: 2),
                  Text('Avis clients', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, String action) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          Text(action, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.brand)),
        ],
      ),
    );
  }

  Widget _reviewCard(String avatar, String name, String sub, String stars, String quote) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppImage(avatar, width: 34, height: 34, radius: 17),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    Text(sub, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Text(stars, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.star)),
            ],
          ),
          const SizedBox(height: 8),
          Text(quote, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.textSecondary, height: 1.45)),
        ],
      ),
    );
  }
}
