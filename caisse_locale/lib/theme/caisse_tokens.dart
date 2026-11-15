import 'package:flutter/material.dart';

/// Jetons de design de la caisse. AUCUN écran n'écrit une couleur ou une
/// taille en dur : tout passe par ici (plan, §10.1). Valeurs NEUTRES
/// jusqu'à l'étape de design, qui ne changera que ce fichier et quelques
/// widgets partagés.
class CaisseTokens {
  CaisseTokens._();

  // Couleurs
  static const accent = Color(0xFFF4682E);
  static const succes = Color(0xFF5FCF8A);
  static const attention = Color(0xFFFFD27A);
  static const danger = Color(0xFFDC7474);
  static const info = Color(0xFF4285F4);

  // Tailles tactiles (plan §9.3 : 56 px au minimum, 64 de préférence).
  static const touche = 64.0;
  static const toucheMin = 56.0;
  static const rayon = 14.0;
  static const espace = 12.0;
  static const largeurTicket = 440.0;

  // Texte
  static const totalGeant = 40.0;
}

ThemeData construireTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: CaisseTokens.accent,
    brightness: Brightness.dark,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    visualDensity: VisualDensity.standard,
    // Pas d'animation de transition entre les écrans de vente (plan §9.3).
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.windows: _SansTransition(),
        TargetPlatform.macOS: _SansTransition(),
        TargetPlatform.linux: _SansTransition(),
      },
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(CaisseTokens.toucheMin, CaisseTokens.toucheMin),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CaisseTokens.rayon),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(CaisseTokens.toucheMin, CaisseTokens.toucheMin),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CaisseTokens.rayon),
        ),
      ),
    ),
  );
}

class _SansTransition extends PageTransitionsBuilder {
  const _SansTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
