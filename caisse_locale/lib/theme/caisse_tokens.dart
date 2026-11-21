import 'package:flutter/material.dart';

/// Jetons de design de la caisse. AUCUN écran n'écrit une couleur ou une
/// taille en dur : tout passe par ici.
///
/// ── Même design qu'en ligne ────────────────────────────────────────────────
/// La caisse hors ligne reprend la caisse du BACK-OFFICE en ligne :
/// * la barre latérale du back-office (`AdminSidebar`, `#17131C`, entrée active
///   orange avec son ombre, sections « PILOTAGE » / « CAISSE ») ;
/// * la palette de l'écran de vente en ligne (`EcranVente`, classe `.pos` de
///   globals.css) : fond `#14111A`, touches `#241F2E`, texte `#E9E4F0`.
/// Un serveur qui passe d'un restaurant connecté à un restaurant hors ligne
/// retrouve donc les mêmes couleurs, les mêmes places, les mêmes gestes.
class CaisseTokens {
  CaisseTokens._();

  // Marque
  static const accent = Color(0xFFF4682E);
  static const accent2 = Color(0xFFF8964F);

  // Écran de vente (palette `.pos` en ligne)
  static const fond = Color(0xFF14111A);
  static const surface = Color(0xFF1B1723);
  static const surfaceHaute = Color(0xFF241F2E);
  static const surfaceTouche = Color(0xFF2E2839);
  static const contour = Color(0xFF241F2E);
  static const texte = Color(0xFFE9E4F0);
  static const texteDiscret = Color(0xFF9A93A8);
  static const texteFaible = Color(0xFF7C748C);

  // Barre latérale (back-office)
  static const barre = Color(0xFF17131C);
  static const barreTexte = Color(0xFFB9B2BE);
  static const barreSection = Color(0xFF6B6570);
  static const barrePied = Color(0xFF211B27);
  static const largeurBarre = 248.0;

  // Couleurs d'état (mêmes valeurs que `theme.ts`)
  static const succes = Color(0xFF5FCF8A);
  static const attention = Color(0xFFE2A33A);
  static const danger = Color(0xFFDC7474);
  static const info = Color(0xFF4285F4);

  // Tailles tactiles (56 px au minimum, 64 de préférence).
  static const touche = 64.0;
  static const toucheMin = 56.0;
  static const rayon = 12.0;
  static const rayonCarte = 18.0;
  static const rayonNav = 13.0;
  static const espace = 12.0;

  /// Largeur du ticket — 390 px, comme l'écran de vente en ligne.
  static const largeurTicket = 390.0;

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
        onSurface: CaisseTokens.texte,
        onSurfaceVariant: CaisseTokens.texteDiscret,
        surfaceContainerLowest: CaisseTokens.fond,
        surfaceContainerLow: CaisseTokens.surface,
        surfaceContainer: CaisseTokens.surface,
        surfaceContainerHigh: CaisseTokens.surfaceHaute,
        surfaceContainerHighest: CaisseTokens.surfaceHaute,
        primaryContainer: const Color(0xFF3A2219),
        onPrimaryContainer: const Color(0xFFFFDBCB),
        secondaryContainer: CaisseTokens.surfaceTouche,
        onSecondaryContainer: CaisseTokens.texte,
        outline: CaisseTokens.contour,
        outlineVariant: CaisseTokens.contour,
        error: CaisseTokens.danger,
      );
  final rondeur = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(CaisseTokens.rayon),
  );
  const tailleMin = Size(CaisseTokens.toucheMin, CaisseTokens.toucheMin);
  const gras = FontWeight.w700;
  return ThemeData(
    useMaterial3: true,
    // Roboto quand il est installé (Android, captures) ; sinon la police du
    // système (Segoe UI sous Windows). Poppins, la police en ligne, demande
    // d'embarquer ses fichiers : voir A-FAIRE.md.
    fontFamily: 'Roboto',
    colorScheme: scheme,
    scaffoldBackgroundColor: CaisseTokens.fond,
    visualDensity: VisualDensity.standard,
    textTheme: Typography.whiteMountainView.apply(
      bodyColor: CaisseTokens.texte,
      displayColor: CaisseTokens.texte,
    ),
    // Pas d'animation de transition entre les écrans de vente.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.windows: _SansTransition(),
        TargetPlatform.macOS: _SansTransition(),
        TargetPlatform.linux: _SansTransition(),
      },
    ),
    // Bandeau comme `.pos-tete` : sur le fond, séparé par un filet.
    appBarTheme: const AppBarTheme(
      backgroundColor: CaisseTokens.fond,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      shape: Border(bottom: BorderSide(color: CaisseTokens.contour)),
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    ),
    cardTheme: CardThemeData(
      color: CaisseTokens.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayonCarte),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: CaisseTokens.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayonCarte),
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
    popupMenuTheme: PopupMenuThemeData(
      color: CaisseTokens.surfaceHaute,
      shape: rondeur,
    ),
    dividerTheme: const DividerThemeData(
      color: CaisseTokens.contour,
      space: 1,
      thickness: 1,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: CaisseTokens.texteDiscret,
      textColor: CaisseTokens.texte,
      minVerticalPadding: 10,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CaisseTokens.surfaceHaute,
      labelStyle: const TextStyle(color: CaisseTokens.texteDiscret),
      hintStyle: const TextStyle(color: CaisseTokens.texteFaible),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayon),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayon),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayon),
        borderSide: const BorderSide(color: CaisseTokens.accent, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: CaisseTokens.surface,
      selectedColor: CaisseTokens.accent,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayon),
      ),
      labelStyle: const TextStyle(
        fontWeight: gras,
        color: CaisseTokens.texte,
      ),
      secondaryLabelStyle: const TextStyle(
        fontWeight: gras,
        color: Colors.white,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: CaisseTokens.surfaceTouche,
      contentTextStyle: const TextStyle(
        color: CaisseTokens.texte,
        fontSize: 15,
      ),
      shape: rondeur,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: tailleMin,
        shape: rondeur,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ),
    // Touche « secondaire » : `#241F2E`, comme les touches de l'écran en ligne.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: tailleMin,
        shape: rondeur,
        side: BorderSide.none,
        backgroundColor: CaisseTokens.surfaceHaute,
        foregroundColor: CaisseTokens.texte,
        textStyle: const TextStyle(fontSize: 15, fontWeight: gras),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(CaisseTokens.toucheMin, 48),
        shape: rondeur,
        foregroundColor: CaisseTokens.accent,
        textStyle: const TextStyle(fontSize: 15, fontWeight: gras),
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
