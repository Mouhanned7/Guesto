import 'package:flutter/material.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Step 3 — profile submitted, awaiting Guesto verification. Shows server code.
class VerificationPendingScreen extends StatelessWidget {
  const VerificationPendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: AppColors.tint(AppColors.amber),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.hourglass_top,
                              size: 44, color: AppColors.amber),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Profil en cours de vérification',
                        style: AppText.h2,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Nous vérifions votre pièce d\'identité. Vous recevrez '
                        'une notification dès la validation (généralement sous '
                        '24 h).',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),
                      SurfaceCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Text('Votre identifiant serveur',
                                style: AppText.small),
                            const SizedBox(height: 8),
                            Text(
                              MockData.server.srvCode,
                              style: AppText.h1.copyWith(
                                fontSize: 30,
                                color: AppColors.brand,
                                letterSpacing: 4,
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Communiquez ce code aux restaurants pour '
                              'recevoir leurs invitations d\'équipe.',
                              style: AppText.small,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            GhostButton(
                              label: 'Copier le code',
                              icon: Icons.copy,
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Code copié')),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      PrimaryButton(
                        label: "Accéder à l'application",
                        icon: Icons.arrow_forward,
                        onPressed: () => Navigator.pushNamedAndRemoveUntil(
                            context, '/home', (r) => false),
                      ),
                      const SizedBox(height: 12),
                      GhostButton(
                        label: 'Se déconnecter',
                        icon: Icons.logout,
                        onPressed: () => Navigator.pushNamedAndRemoveUntil(
                            context, '/login', (r) => false),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
