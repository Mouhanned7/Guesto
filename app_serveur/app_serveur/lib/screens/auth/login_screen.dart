import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;
import 'package:app_serveur/data/session.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Server login screen — dark, brand-accented, single centered column.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _obscure = true;
  bool _loading = false;
  bool _navigated = false;
  StreamSubscription<AuthState>? _authSub;
  // Pré-rempli avec le compte serveur de test (seed) pour faciliter l'essai.
  final _email = TextEditingController(text: 'server2@guesto.tn');
  final _password = TextEditingController(text: 'guesto123');

  @override
  void initState() {
    super.initState();
    // Retour de connexion (email/mdp ou OAuth Google via deep link) → accueil.
    _authSub = Session.client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.signedIn) _goHome();
    });
  }

  void _goHome() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.pushNamedAndRemoveUntil(context, '/home', (r) => false);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _enter() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      await Session.signIn(_email.text, _password.text);
      _goHome();
    } on AuthException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Connexion impossible. Vérifiez votre réseau.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.danger),
    );
  }

  Future<void> _google() async {
    try {
      await Session.signInWithGoogle();
      // La session revient via deep link → _authSub navigue vers l'accueil.
    } on AuthException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Connexion Google indisponible (à activer côté Supabase).');
    }
  }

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
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 32),
                      // Brand logo + wordmark
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: AppColors.brandGradient,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: AppShadows.brand,
                            ),
                            child: const Icon(Icons.restaurant_menu,
                                color: Colors.white, size: 28),
                          ),
                          const SizedBox(width: 12),
                          const Text('Guesto', style: AppText.h2),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text('Espace serveur',
                          style: AppText.small, textAlign: TextAlign.center),
                      const SizedBox(height: 40),
                      // Hero
                      const Text('Bon retour 👋', style: AppText.h1),
                      const SizedBox(height: 8),
                      const Text('Connectez-vous à votre espace serveur',
                          style: AppText.small),
                      const SizedBox(height: 28),
                      // Fields
                      _LoginField(
                        label: 'Email',
                        hint: 'vous@exemple.com',
                        icon: Icons.mail_outline,
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 16),
                      _LoginField(
                        label: 'Mot de passe',
                        hint: '••••••••',
                        icon: Icons.lock_outline,
                        controller: _password,
                        obscure: _obscure,
                        trailing: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          splashRadius: 20,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: () {},
                          child: const Text(
                            'Mot de passe oublié ?',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.brand,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      PrimaryButton(
                        label: _loading ? 'Connexion…' : 'Se connecter',
                        icon: Icons.arrow_forward,
                        onPressed: _loading ? null : _enter,
                      ),
                      const SizedBox(height: 22),
                      // Divider with "ou"
                      Row(
                        children: [
                          Expanded(
                              child: Container(
                                  height: 1, color: AppColors.line)),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 14),
                            child: Text('ou', style: AppText.small),
                          ),
                          Expanded(
                              child: Container(
                                  height: 1, color: AppColors.line)),
                        ],
                      ),
                      const SizedBox(height: 22),
                      GhostButton(
                        label: 'Continuer avec Google',
                        icon: Icons.g_mobiledata,
                        onPressed: _google,
                      ),
                      const SizedBox(height: 28),
                      // Bottom sign-up prompt
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Pas encore de compte ?',
                              style: AppText.small),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () =>
                                Navigator.pushNamed(context, '/signup'),
                            child: const Text(
                              'Créer un compte',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.brand,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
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

/// Reusable labeled text field on a dark surface with a leading icon.
class _LoginField extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final Widget? trailing;
  final TextEditingController? controller;

  const _LoginField({
    required this.label,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.keyboardType,
    this.trailing,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboardType,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
            cursorColor: AppColors.brand,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(
                fontSize: 14,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
              prefixIcon: Icon(icon, color: AppColors.textMuted, size: 20),
              suffixIcon: trailing,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
            ),
          ),
        ),
      ],
    );
  }
}
