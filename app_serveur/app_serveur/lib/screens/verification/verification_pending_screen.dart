import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_serveur/theme/app_colors.dart';

/// Code serveur généré après vérification (maquette « code serveur généré »).
class VerificationPendingScreen extends StatelessWidget {
  const VerificationPendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          child: Column(
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.tint(AppColors.success, 0.15)),
                child: const Icon(Icons.check, size: 38, color: AppColors.success),
              ),
              const SizedBox(height: 20),
              const Text('Identité vérifiée !', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                decoration: BoxDecoration(color: AppColors.tint(AppColors.success, 0.15), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.verified_user_outlined, size: 13, color: AppColors.success),
                    SizedBox(width: 5),
                    Text('CIN AB 128 4471 confirmé', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.success)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const SizedBox(
                width: 280,
                child: Text(
                  'Voici votre code serveur unique. Communiquez-le au restaurant qui souhaite vous ajouter à son équipe.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, height: 1.6, color: AppColors.textMuted),
                ),
              ),
              const SizedBox(height: 26),
              // ---- carte code -------------------------------------------------
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(gradient: AppColors.brandGradient, borderRadius: BorderRadius.circular(24)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mon code serveur', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.9))),
                    const SizedBox(height: 6),
                    const Text('SRV-4827', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 3, height: 1.1)),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _codeAction(
                          Icons.copy_outlined,
                          'Copier',
                          onTap: () {
                            Clipboard.setData(const ClipboardData(text: 'SRV-4827'));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code copié')));
                          },
                        ),
                        const SizedBox(width: 10),
                        _codeAction(Icons.ios_share, 'Partager'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // ---- QR ---------------------------------------------------------
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => Navigator.pushNamed(context, '/invitations'),
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
                  child: const Icon(Icons.qr_code_2, size: 86, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "En attente d'invitation d'un restaurant…",
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: AppColors.textFaint),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _codeAction(IconData icon, String label, {VoidCallback? onTap}) {
    return Expanded(
      child: Material(
        color: Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: Colors.white),
                const SizedBox(width: 7),
                Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
