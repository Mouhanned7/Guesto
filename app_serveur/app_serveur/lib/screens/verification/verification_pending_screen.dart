import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/data/session.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';

/// Étape 3 : décision de l'équipe Guesto.
///
/// - `pending`  → dossier envoyé, en attente de contrôle par le superadmin.
/// - `verified` → le code serveur SRV-XXXX (réel, lu en base) est délivré.
/// - `rejected` → documents refusés, le serveur peut les reprendre.
///
/// L'écran écoute la fiche `servers` en Realtime : il bascule tout seul dès
/// que l'équipe Guesto tranche, sans que le serveur ait à rafraîchir.
class VerificationPendingScreen extends StatelessWidget {
  const VerificationPendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<ServerVerification>(
          stream: ServerRepo.instance.verificationStream(),
          builder: (context, snap) {
            final v = snap.data;
            if (v == null) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              );
            }
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
              child: switch (v.status) {
                VerificationStatus.verified => _Verified(v: v),
                VerificationStatus.rejected => const _Rejected(),
                _ => _Pending(v: v),
              },
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// En attente du contrôle de l'équipe Guesto
// ---------------------------------------------------------------------------
class _Pending extends StatelessWidget {
  final ServerVerification v;
  const _Pending({required this.v});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.tint(AppColors.amber, 0.15),
          ),
          child: const Icon(
            Icons.hourglass_top,
            size: 36,
            color: AppColors.amber,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Dossier envoyé',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.tint(AppColors.amber, 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.schedule, size: 13, color: AppColors.amber),
              const SizedBox(width: 5),
              Text(
                v.cin.isEmpty
                    ? 'Vérification en cours'
                    : 'CIN ${v.cin} en cours de contrôle',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.amber,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const SizedBox(
          width: 300,
          child: Text(
            "L'équipe Guesto contrôle votre pièce d'identité et votre selfie. "
            "Inutile de rester sur cet écran : vous recevrez la réponse "
            "directement dans l'application, par notification.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              height: 1.6,
              color: AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(height: 28),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              _CheckLine(done: true, label: 'Informations et mot de passe'),
              const SizedBox(height: 12),
              _CheckLine(
                done: v.hasRecto && v.hasVerso && v.hasSelfie,
                label: 'CIN recto/verso + selfie envoyés',
              ),
              const SizedBox(height: 12),
              const _CheckLine(
                done: false,
                label: 'Validation par l\'équipe Guesto',
                pendingLabel: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Accès au profil en LECTURE SEULE pendant l'attente : le serveur peut
        // relire ce qu'il a déclaré, mais aucune fonction métier n'est ouverte
        // (ni tables, ni commandes) tant que l'identité n'est pas vérifiée.
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: () => Navigator.pushNamed(context, '/limited-profile'),
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: const [
                  Icon(Icons.person_outline, size: 19, color: AppColors.brand),
                  SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      'Voir mon profil',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        TextButton(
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
      ],
    );
  }
}

class _CheckLine extends StatelessWidget {
  final bool done;
  final String label;
  final bool pendingLabel;
  const _CheckLine({
    required this.done,
    required this.label,
    this.pendingLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = done
        ? AppColors.success
        : (pendingLabel ? AppColors.amber : AppColors.textFaint);
    return Row(
      children: [
        Icon(
          done
              ? Icons.check_circle
              : (pendingLabel ? Icons.schedule : Icons.radio_button_unchecked),
          size: 18,
          color: color,
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Identité vérifiée → code serveur réel
// ---------------------------------------------------------------------------
class _Verified extends StatelessWidget {
  final ServerVerification v;
  const _Verified({required this.v});

  @override
  Widget build(BuildContext context) {
    final code = v.code.isEmpty ? '—' : v.code;
    return Column(
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.tint(AppColors.success, 0.15),
          ),
          child: const Icon(Icons.check, size: 38, color: AppColors.success),
        ),
        const SizedBox(height: 20),
        const Text(
          'Identité vérifiée !',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.tint(AppColors.success, 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 13,
                color: AppColors.success,
              ),
              const SizedBox(width: 5),
              Text(
                v.cin.isEmpty ? 'Compte confirmé' : 'CIN ${v.cin} confirmé',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const SizedBox(
          width: 280,
          child: Text(
            'Voici votre code serveur unique. Communiquez-le au restaurant qui souhaite vous ajouter à son équipe.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              height: 1.6,
              color: AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(height: 26),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mon code serveur',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                code,
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 3,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _codeAction(
                    Icons.copy_outlined,
                    'Copier',
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: code));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Code copié')),
                      );
                    },
                  ),
                  const SizedBox(width: 10),
                  _codeAction(Icons.ios_share, 'Partager'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: () => Navigator.pushNamedAndRemoveUntil(
              context,
              '/home',
              (r) => false,
            ),
            child: const SizedBox(
              height: 52,
              child: Center(
                child: Text(
                  'Accéder à mon espace',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          "En attente d'invitation d'un restaurant…",
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: AppColors.textFaint,
          ),
        ),
      ],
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
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Refusée → reprendre les photos
// ---------------------------------------------------------------------------
class _Rejected extends StatelessWidget {
  const _Rejected();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.tint(AppColors.danger, 0.15),
          ),
          child: const Icon(Icons.close, size: 36, color: AppColors.danger),
        ),
        const SizedBox(height: 20),
        const Text(
          'Vérification refusée',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        const SizedBox(
          width: 300,
          child: Text(
            "L'équipe Guesto n'a pas pu valider vos documents (photo illisible, "
            "numéro non concordant…). Reprenez les photos et renvoyez votre demande.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              height: 1.6,
              color: AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(height: 28),
        Material(
          color: AppColors.brand,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: () => Navigator.pushNamedAndRemoveUntil(
              context,
              '/verify',
              (r) => false,
            ),
            child: const SizedBox(
              height: 54,
              width: double.infinity,
              child: Center(
                child: Text(
                  'Reprendre mes photos',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
