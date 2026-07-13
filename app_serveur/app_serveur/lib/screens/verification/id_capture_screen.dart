import 'package:flutter/material.dart';
import 'package:app_serveur/data/app_images.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Vérification d'identité CIN (maquette « vérification d'identité »).
class IdCaptureScreen extends StatelessWidget {
  const IdCaptureScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          DeepHeader(
            title: 'Vérification d\'identité',
            subtitle: 'Étape obligatoire avant d\'obtenir votre code',
            bottom: Column(
              children: [
                Row(
                  children: [
                    _step('1', AppColors.success, textColor: AppColors.bg),
                    _line(AppColors.brand),
                    _step('2', AppColors.brand),
                    _line(AppColors.surfaceHi),
                    _step('3', AppColors.surfaceAlt, textColor: AppColors.textFaint),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text('Infos', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.success)),
                    Text('Identité', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.brand)),
                    Text('Code', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.textFaint)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
              children: [
                const Text.rich(
                  TextSpan(
                    text: 'Photographiez votre CIN (recto et verso) et prenez un selfie. Nous vérifions que la photo correspond au numéro ',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.55, color: AppColors.textMuted),
                    children: [
                      TextSpan(text: 'AB 128 4471', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                      TextSpan(text: ' déclaré.'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // ---- recto capturé -------------------------------------------
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      AppImage(Img.cinRecto, width: 66, height: 48, radius: 10),
                      const SizedBox(width: 13),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('CIN — Recto', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                            SizedBox(height: 1),
                            Text('Photo ajoutée', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.success)),
                          ],
                        ),
                      ),
                      const Icon(Icons.check_circle_outline, size: 20, color: AppColors.success),
                    ],
                  ),
                ),
                const SizedBox(height: 11),
                _captureCard(Icons.badge_outlined, 'CIN — Verso', 'Appuyez pour photographier'),
                const SizedBox(height: 11),
                _captureCard(Icons.person_outline, 'Selfie de vérification', 'Pour confirmer que c\'est bien vous'),
                const SizedBox(height: 18),
                // ---- note sécurité -------------------------------------------
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.shield_outlined, size: 18, color: Color(0xFF6BA0F5)),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Vos documents sont chiffrés et utilisés uniquement pour la vérification d\'unicité.',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w400, height: 1.45, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Material(
                  color: AppColors.brand,
                  borderRadius: BorderRadius.circular(15),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(15),
                    onTap: () => Navigator.pushNamed(context, '/verify-pending'),
                    child: const SizedBox(
                      height: 54,
                      child: Center(
                        child: Text('Vérifier & obtenir mon code',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _step(String n, Color bg, {Color textColor = Colors.white}) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
      child: Text(n, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: textColor)),
    );
  }

  Widget _line(Color color) => Expanded(
        child: Container(height: 2, margin: const EdgeInsets.symmetric(horizontal: 6), color: color),
      );

  Widget _captureCard(IconData icon, String title, String sub) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceHi),
      ),
      child: Row(
        children: [
          Container(
            width: 66,
            height: 48,
            decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 22, color: AppColors.textFaint),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const SizedBox(height: 1),
                Text(sub, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
              ],
            ),
          ),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(11)),
            child: const Icon(Icons.photo_camera_outlined, size: 17, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
