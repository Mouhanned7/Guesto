import 'package:flutter/material.dart';
import 'package:app_serveur/data/app_images.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Step 2 of onboarding — capture CIN (recto + verso) and a verification selfie.
class IdCaptureScreen extends StatefulWidget {
  const IdCaptureScreen({super.key});

  @override
  State<IdCaptureScreen> createState() => _IdCaptureScreenState();
}

class _IdCaptureScreenState extends State<IdCaptureScreen> {
  bool _recto = false;
  bool _verso = false;
  bool _selfie = false;

  bool get _allCaptured => _recto && _verso && _selfie;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScreenHeader(
                title: "Vérification d'identité",
                subtitle: 'Étape 2 sur 3',
              ),
              const SizedBox(height: 22),
              const Text(
                "Pour valider votre profil serveur, photographiez votre carte "
                "d'identité nationale (recto et verso), puis prenez un selfie "
                'de vérification.',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),
              _CaptureCard(
                title: "Carte d'identité — recto",
                icon: Icons.badge_outlined,
                captured: _recto,
                isSelfie: false,
                onTap: () => setState(() => _recto = !_recto),
              ),
              const SizedBox(height: 14),
              _CaptureCard(
                title: "Carte d'identité — verso",
                icon: Icons.badge_outlined,
                captured: _verso,
                isSelfie: false,
                onTap: () => setState(() => _verso = !_verso),
              ),
              const SizedBox(height: 14),
              _CaptureCard(
                title: 'Selfie de vérification',
                icon: Icons.camera_alt_outlined,
                captured: _selfie,
                isSelfie: true,
                onTap: () => setState(() => _selfie = !_selfie),
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lock_outline,
                      size: 16, color: AppColors.textMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Vos documents sont chiffrés et visibles uniquement par "
                      "l'équipe Guesto.",
                      style: AppText.small,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Envoyer pour vérification',
                icon: Icons.check_circle_outline,
                onPressed: _allCaptured
                    ? () =>
                        Navigator.pushNamed(context, '/verify-pending')
                    : null,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

/// A single tappable document-capture card with captured / empty states.
class _CaptureCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool captured;
  final bool isSelfie;
  final VoidCallback onTap;

  const _CaptureCard({
    required this.title,
    required this.icon,
    required this.captured,
    required this.isSelfie,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      onTap: onTap,
      border: Border.all(
        color: captured
            ? AppColors.success.withValues(alpha: 0.55)
            : AppColors.lineStrong,
        width: 1.4,
      ),
      child: Row(
        children: [
          _leading(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.title),
                const SizedBox(height: 8),
                if (captured)
                  const SoftBadge(
                    label: 'Capturée',
                    color: AppColors.success,
                    icon: Icons.check,
                  )
                else
                  Row(
                    children: const [
                      Icon(Icons.camera_alt_outlined,
                          size: 15, color: AppColors.brand),
                      SizedBox(width: 6),
                      Text(
                        'Prendre une photo',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.brand,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (captured)
            const Text(
              'Reprendre',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.brand,
              ),
            )
          else
            const Icon(Icons.chevron_right,
                color: AppColors.textFaint, size: 22),
        ],
      ),
    );
  }

  Widget _leading() {
    if (!captured) {
      return Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: AppColors.tint(AppColors.brand),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.brand, size: 24),
      );
    }
    if (isSelfie) {
      return AppImage(Img.man1, width: 54, height: 54, radius: 12);
    }
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: AppColors.tint(AppColors.success),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.description,
          color: AppColors.success, size: 24),
    );
  }
}
