import 'package:flutter/material.dart';

import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/data/session.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Profil en LECTURE SEULE affiché tant que l'équipe Guesto n'a pas vérifié
/// l'identité du serveur.
///
/// Volontairement limité : le serveur relit ce qu'il a déclaré et suit l'état
/// de sa demande, mais aucune fonction métier (tables, commandes, équipe,
/// points) n'est accessible avant la validation.
class LimitedProfileScreen extends StatelessWidget {
  const LimitedProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Session.user;
    return Scaffold(
      body: Column(
        children: [
          const DeepHeader(
            title: 'Mon profil',
            subtitle: 'Compte en cours de vérification',
          ),
          Expanded(
            child: FutureBuilder<ServerVerification>(
              future: ServerRepo.instance.myVerification(),
              builder: (context, snap) {
                final v = snap.data;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  children: [
                    // ---- bandeau d'état -------------------------------------
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.tint(AppColors.amber, 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: const [
                          Icon(
                            Icons.hourglass_top,
                            size: 20,
                            color: AppColors.amber,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Vérification en cours. Vous recevrez la réponse dans l'application.",
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                height: 1.45,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // ---- informations déclarées ------------------------------
                    const Text(
                      'Mes informations',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _row(
                      Icons.person_outline,
                      'Nom',
                      (user?.userMetadata?['full_name'] ?? '—').toString(),
                    ),
                    _row(Icons.mail_outline, 'Email', user?.email ?? '—'),
                    _row(
                      Icons.phone_outlined,
                      'Téléphone',
                      (user?.userMetadata?['phone'] ?? '—').toString(),
                    ),
                    _row(
                      Icons.badge_outlined,
                      'CIN déclarée',
                      (v?.cin.isNotEmpty ?? false) ? v!.cin : '—',
                    ),

                    const SizedBox(height: 22),
                    const Text(
                      'Documents envoyés',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _doc('CIN — Recto', v?.hasRecto ?? false),
                    _doc('CIN — Verso', v?.hasVerso ?? false),
                    _doc('Selfie de vérification', v?.hasSelfie ?? false),

                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Row(
                        children: const [
                          Icon(
                            Icons.lock_outline,
                            size: 18,
                            color: AppColors.textFaint,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Les tables, commandes et points seront débloqués dès la validation de votre identité.',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                                height: 1.45,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: TextButton(
                        onPressed: () async {
                          await Session.signOut();
                          if (context.mounted) {
                            Navigator.pushNamedAndRemoveUntil(
                              context,
                              '/login',
                              (r) => false,
                            );
                          }
                        },
                        child: const Text(
                          'Se déconnecter',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textFaint),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _doc(String label, bool sent) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            sent ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: sent ? AppColors.success : AppColors.textFaint,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            sent ? 'Envoyé' : 'Manquant',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: sent ? AppColors.success : AppColors.textFaint,
            ),
          ),
        ],
      ),
    );
  }
}
