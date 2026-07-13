import 'package:flutter/material.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Inscription serveur (maquette « inscription serveur »).
class SignupScreen extends StatelessWidget {
  const SignupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const DeepHeader(
            title: 'Créer mon compte serveur',
            subtitle: 'Vos informations restent uniques & vérifiées',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              children: [
                _label('Nom complet'),
                _field(icon: Icons.person_outline, initial: 'Sofiane Rahmani'),
                const SizedBox(height: 16),
                _label('CIN (n° carte d\'identité)'),
                _field(
                  icon: Icons.badge_outlined,
                  iconColor: AppColors.brand,
                  initial: 'AB 128 4471',
                  letterSpacing: 1,
                  bordered: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.check, size: 12, color: AppColors.success),
                      SizedBox(width: 4),
                      Text('Unique', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.success)),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Identifiant national — garantit un compte unique par personne.',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: AppColors.textFaint),
                ),
                const SizedBox(height: 16),
                _label('Téléphone'),
                _field(icon: Icons.phone_outlined, initial: '+33 6 12 34 56 78'),
                const SizedBox(height: 16),
                _label('Email'),
                _field(icon: Icons.mail_outline, initial: 'sofiane@email.com'),
                const SizedBox(height: 16),
                _label('Mot de passe'),
                _field(icon: Icons.lock_outline, initial: '••••••••', letterSpacing: 3, obscured: true),
                const SizedBox(height: 22),
                Material(
                  color: AppColors.brand,
                  borderRadius: BorderRadius.circular(15),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(15),
                    onTap: () => Navigator.pushNamed(context, '/verify'),
                    child: const SizedBox(
                      height: 54,
                      child: Center(
                        child: Text('Créer mon compte', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: InkWell(
                    onTap: () => Navigator.pushNamed(context, '/login'),
                    child: const Text.rich(
                      TextSpan(
                        text: 'Déjà inscrit ? ',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted),
                        children: [
                          TextSpan(text: 'Se connecter', style: TextStyle(color: AppColors.brand)),
                        ],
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

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
      );

  Widget _field({
    required IconData icon,
    required String initial,
    Color iconColor = AppColors.textFaint,
    double letterSpacing = 0,
    bool bordered = false,
    bool obscured = false,
    Widget? trailing,
  }) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: bordered ? Border.all(color: AppColors.surfaceHi) : null,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 11),
          Expanded(
            child: TextFormField(
              initialValue: initial,
              obscureText: obscured,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary, letterSpacing: letterSpacing),
              decoration: const InputDecoration(border: InputBorder.none, isDense: true),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
