import 'package:flutter/material.dart';

/// Jetons de design de la caisse. AUCUN écran n'écrit une couleur ou une
/// taille en dur : tout passe par ici. Identité Guesto : fond sombre teinté
/// violet (comme le back-office, `#17131C`), accent orange `#F4682E`.
class CaisseTokens {
  CaisseTokens._();

  // Couleurs d'identité
  static const accent = Color(0xFFF4682E);
  static const fond = Color(0xFF17131C);
  static const surface = Color(0xFF1F1A26);
  static const surfaceHaute = Color(0xFF2A2433);
  static const contour = Color(0xFF3A3345);
  static const texteDiscret = Color(0xFFA9A1B5);

  // Couleurs d'état
  static const succes = Color(0xFF5FCF8A);
  static const attention = Color(0xFFFFD27A);
  static const danger = Color(0xFFDC7474);
  static const info = Color(0xFF4285F4);

  // Tailles tactiles (56 px au minimum, 64 de préférence).
  static const touche = 64.0;
  static const toucheMin = 56.0;
  static const rayon = 14.0;
  static const rayonCarte = 18.0;
  static const espace = 12.0;
  static const largeurTicket = 440.0;

  // Texte
  static const totalGeant = 40.0;
}

ThemeData construireTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: CaisseTokens.accent,
        brightness: Brightness.dark,
      ).copyWith(
        primary: CaisseTokens.accent,
        onPrimary: Colors.white,
        surface: CaisseTokens.fond,
        surfaceContainerLowest: CaisseTokens.fond,
        surfaceContainerLow: CaisseTokens.surface,
        surfaceContainer: CaisseTokens.surface,
        surfaceContainerHigh: CaisseTokens.surfaceHaute,
        surfaceContainerHighest: CaisseTokens.surfaceHaute,
        primaryContainer: const Color(0xFF4A2A1C),
        onPrimaryContainer: const Color(0xFFFFDBCB),
        outline: CaisseTokens.contour,
        outlineVariant: CaisseTokens.contour,
        error: CaisseTokens.danger,
      );
  final rondeur = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(CaisseTokens.rayon),
  );
  const tailleMin = Size(CaisseTokens.toucheMin, CaisseTokens.toucheMin);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: CaisseTokens.fond,
    visualDensity: VisualDensity.standard,
    // Pas d'animation de transition entre les écrans de vente.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.windows: _SansTransition(),
        TargetPlatform.macOS: _SansTransition(),
        TargetPlatform.linux: _SansTransition(),
      },
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: CaisseTokens.surface,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    ),
    cardTheme: CardThemeData(
      color: CaisseTokens.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayonCarte),
        side: const BorderSide(color: CaisseTokens.contour),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: CaisseTokens.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayonCarte),
        side: const BorderSide(color: CaisseTokens.contour),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: CaisseTokens.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(CaisseTokens.rayonCarte),
        ),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: CaisseTokens.contour,
      space: 1,
      thickness: 1,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: CaisseTokens.texteDiscret,
      minVerticalPadding: 10,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CaisseTokens.surfaceHaute,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayon),
        borderSide: const BorderSide(color: CaisseTokens.contour),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayon),
        borderSide: const BorderSide(color: CaisseTokens.contour),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayon),
        borderSide: const BorderSide(color: CaisseTokens.accent, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: CaisseTokens.surfaceHaute,
      selectedColor: CaisseTokens.accent,
      side: const BorderSide(color: CaisseTokens.contour),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      labelStyle: const TextStyle(fontWeight: FontWeight.w600),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: CaisseTokens.surfaceHaute,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 15),
      shape: rondeur,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: tailleMin,
        shape: rondeur,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: tailleMin,
        shape: rondeur,
        side: const BorderSide(color: CaisseTokens.contour),
        backgroundColor: CaisseTokens.surface,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(CaisseTokens.toucheMin, 48),
        shape: rondeur,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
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
