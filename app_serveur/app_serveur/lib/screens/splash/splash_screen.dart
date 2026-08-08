import 'dart:async';
import 'package:flutter/material.dart';
import 'package:app_serveur/data/verification_gate.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';

/// Brand splash → routes to login after a short beat.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1600), () async {
      if (!mounted) return;
      // Un serveur non vérifié par l'équipe Guesto est renvoyé vers son
      // dossier d'identité, pas vers l'espace de travail.
      final route = await verificationRoute();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, route);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.brandGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Logo officiel en version BLANCHE, posé directement sur le
              // dégradé : il porte déjà le mot « guesto » et sa signature.
              // Le cartouche blanc et le texte qui l'accompagnaient faisaient
              // doublon — on lisait la marque deux fois.
              Image.asset(
                'assets/design/guesto_logo_white.png',
                width: 260,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 10),
              Text(
                'Espace serveur',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
