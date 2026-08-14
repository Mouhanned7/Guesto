import 'dart:async';
import 'package:flutter/material.dart';
import 'package:app_serveur/data/verification_gate.dart';
import 'package:app_serveur/theme/app_colors.dart';

/// Écran de démarrage : le temps de savoir où envoyer le serveur.
///
/// Fond BLANC et logo dans ses couleurs : c'est le premier écran de la
/// journée, souvent en salle, lumières allumées — un aplat orange plein écran
/// était inutilement agressif.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  /// La destination n'arrive pas : le serveur peut repartir à la main.
  bool _stuck = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1600), _route);
  }

  /// Résout la destination et y va.
  ///
  /// `verificationRoute()` interroge Supabase. Sans borne de temps, une
  /// connexion qui ne répond PAS (wifi du restaurant qui accepte la connexion
  /// mais ne route rien, 4G en tunnel) laisse l'`await` en suspens pour
  /// toujours : le tourniquet tournait sans fin et l'app ne démarrait jamais.
  /// Le `catch` ne servait à rien — il n'y a pas d'erreur, il n'y a pas de
  /// réponse. D'où le délai maximum ci-dessous.
  Future<void> _route() async {
    if (!mounted) return;
    setState(() => _stuck = false);
    try {
      final route = await verificationRoute().timeout(
        const Duration(seconds: 8),
      );
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, route);
    } on TimeoutException {
      // On ne devine pas la destination sans la base : plutôt que d'ouvrir un
      // espace de travail qui serait vide, on rend la main.
      if (mounted) setState(() => _stuck = true);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Logo officiel dans ses couleurs — la version blanche serait
              // invisible sur ce fond.
              Image.asset(
                'assets/design/guesto_logo.png',
                width: 260,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 10),
              const Text(
                'Espace serveur',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF6B6560),
                ),
              ),
              const SizedBox(height: 40),
              if (!_stuck)
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: AppColors.brand,
                  ),
                )
              else ...[
                const Text(
                  'Connexion au serveur impossible.\n'
                  'Vérifiez le réseau, puis réessayez.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF6B6560),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _route,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    minimumSize: const Size(180, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Réessayer',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
