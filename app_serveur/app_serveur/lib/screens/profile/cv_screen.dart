import 'package:flutter/material.dart';
import 'package:app_serveur/data/app_images.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// CV public du serveur (maquette « CV du serveur »).
class CvScreen extends StatelessWidget {
  const CvScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---- couverture + avatar ----------------------------------------
            Stack(
              clipBehavior: Clip.none,
              children: [
                SizedBox(
                  height: 210,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppImage(Img.cvCover),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.bg.withValues(alpha: 0.4),
                              AppColors.bg.withValues(alpha: 0.95),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: MediaQuery.of(context).padding.top + 10,
                        left: 24,
                        child: InkWell(
                          onTap: () => Navigator.of(context).maybePop(),
                          child: const Icon(Icons.arrow_back_ios_new, size: 20, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 24,
                  bottom: -56,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.bg, width: 3),
                    ),
                    child: AppImage(Img.avatarSofiane, width: 86, height: 86, radius: 21),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 66),
            // ---- nom + note --------------------------------------------------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sofiane Rahmani', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: Colors.white)),
                        SizedBox(height: 2),
                        Text('Serveur · SRV-4827', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: const [
                        Icon(Icons.star, size: 15, color: AppColors.star),
                        SizedBox(width: 5),
                        Text('4.9', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // ---- stats -------------------------------------------------------
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(
                children: [
                  _stat('210', 'Commandes'),
                  const SizedBox(width: 10),
                  _stat('3 ans', 'Expérience'),
                  const SizedBox(width: 10),
                  _stat('128', 'Avis'),
                ],
              ),
            ),
            // ---- expériences -------------------------------------------------
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 22, 24, 12),
              child: Text('Expériences', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  _experience('C', 'Le Canari', '2024 — présent', 'Serveur · Paris 11e'),
                  const SizedBox(height: 14),
                  _experience('B', 'Bistrot Marso', '2022 — 2024', 'Serveur · Lyon'),
                  const SizedBox(height: 14),
                  _experience('O', 'Café Oria', '2021 — 2022', 'Commis de salle · Lyon'),
                ],
              ),
            ),
            // ---- avis reçus --------------------------------------------------
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 22, 24, 12),
              child: Text('Avis reçus', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  _review(Img.avatarLeilaM, 'Leïla M.', 'Le Canari', '★★★★★', '« Souriant et rapide, un service impeccable. »'),
                  const SizedBox(height: 11),
                  _review(Img.avatarYanisB, 'Yanis B.', 'Le Canari', '★★★★☆', '« Très professionnel et attentionné. »'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }

  Widget _experience(String letter, String name, String period, String sub) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(13)),
          child: Text(letter, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.brand)),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  Text(period, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textFaint)),
                ],
              ),
              const SizedBox(height: 2),
              Text(sub, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _review(String avatar, String name, String place, String stars, String quote) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppImage(avatar, width: 32, height: 32, radius: 16),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    Text(place, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Text(stars, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.star)),
            ],
          ),
          const SizedBox(height: 8),
          Text(quote, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
