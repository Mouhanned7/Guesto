import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import 'package:app_serveur/data/session.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Inscription serveur (maquette « inscription serveur »), branchée sur Supabase Auth.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  // Champs VIDES au départ : des exemples pré-remplis finissaient enregistrés
  // tels quels sur de vrais comptes. L'exemple vit dans le hint, pas la valeur.
  final _name = TextEditingController();
  final _cin = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _cin.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    // Les champs partent vides : sans ce contrôle, un compte sans nom ni CIN
    // arriverait tel quel dans le dossier de vérification.
    if (_name.text.trim().isEmpty || _cin.text.trim().isEmpty) {
      _toast('Renseignez votre nom complet et votre n° de carte d\'identité.');
      return;
    }
    if (_email.text.trim().isEmpty || _password.text.length < 6) {
      _toast('Renseignez un e-mail et un mot de passe (6+ caractères).');
      return;
    }
    setState(() => _loading = true);
    try {
      await Session.signUpServer(
        email: _email.text,
        password: _password.text,
        fullName: _name.text.trim(),
        cin: _cin.text,
        phone: _phone.text.trim(),
      );
      if (!mounted) return;
      Navigator.pushNamed(context, '/verify');
    } on AuthException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('Inscription impossible. Réessayez.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String m) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(m), backgroundColor: AppColors.danger));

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
                _field(
                  icon: Icons.person_outline,
                  controller: _name,
                  hint: 'Votre nom et prénom',
                ),
                const SizedBox(height: 16),
                _label('CIN (n° carte d\'identité)'),
                _field(
                  icon: Icons.badge_outlined,
                  iconColor: AppColors.brand,
                  controller: _cin,
                  hint: 'N° de votre carte d\'identité',
                  letterSpacing: 1,
                  bordered: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.check, size: 12, color: AppColors.success),
                      SizedBox(width: 4),
                      Text(
                        'Unique',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Identifiant national — garantit un compte unique par personne.',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textFaint,
                  ),
                ),
                const SizedBox(height: 16),
                _label('Téléphone'),
                _field(
                  icon: Icons.phone_outlined,
                  controller: _phone,
                  hint: '+216 …',
                ),
                const SizedBox(height: 16),
                _label('Email'),
                _field(
                  icon: Icons.mail_outline,
                  controller: _email,
                  hint: 'vous@exemple.com',
                ),
                const SizedBox(height: 16),
                _label('Mot de passe'),
                _field(
                  icon: Icons.lock_outline,
                  controller: _password,
                  hint: '••••••••',
                  obscured: true,
                ),
                const SizedBox(height: 22),
                Material(
                  color: AppColors.brand,
                  borderRadius: BorderRadius.circular(15),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(15),
                    onTap: _loading ? null : _submit,
                    child: SizedBox(
                      height: 54,
                      child: Center(
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Créer mon compte',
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
                const SizedBox(height: 14),
                Center(
                  child: InkWell(
                    onTap: () => Navigator.pushNamed(context, '/login'),
                    child: const Text.rich(
                      TextSpan(
                        text: 'Déjà inscrit ? ',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                        children: [
                          TextSpan(
                            text: 'Se connecter',
                            style: TextStyle(color: AppColors.brand),
                          ),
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
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.textMuted,
      ),
    ),
  );

  Widget _field({
    required IconData icon,
    TextEditingController? controller,
    String? hint,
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
            child: TextField(
              controller: controller,
              obscureText: obscured,
              cursorColor: AppColors.brand,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
                letterSpacing: letterSpacing,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: hint,
                hintStyle: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
