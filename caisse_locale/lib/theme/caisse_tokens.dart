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

  // Pages du back-office (zone de contenu claire, `.admin-shell` en ligne)
  static const clairFond = Color(0xFFF5F3F1);
  static const clairCarte = Colors.white;
  static const encre = Color(0xFF1A1520);
  static const encreDouce = Color(0xFF5C5560);
  static const encreMuette = Color(0xFF9A9299);
  static const ligne = Color(0xFFECE8E4);
  static const bordChamp = Color(0xFFE4DFDA);
  static const vertLibre = Color(0xFFE7F6EC);
  static const vertTexte = Color(0xFF1F9D5B);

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
  static const pastille = 999.0;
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
      labelStyle: const TextStyle(fontWeight: gras, color: CaisseTokens.texte),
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

/// Thème CLAIR des pages, celui du back-office en ligne : fond `#F5F3F1`,
/// en-tête blanc de 76 px souligné d'un filet, cartes blanches arrondies,
/// texte encre `#1A1520`. L'écran de vente, lui, garde le thème sombre de la
/// caisse en ligne ([construireTheme]).
ThemeData construireThemeClair() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: CaisseTokens.accent,
        brightness: Brightness.light,
      ).copyWith(
        primary: CaisseTokens.accent,
        onPrimary: Colors.white,
        surface: CaisseTokens.clairCarte,
        onSurface: CaisseTokens.encre,
        onSurfaceVariant: CaisseTokens.encreDouce,
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: const Color(0xFFFAF9F5),
        surfaceContainer: CaisseTokens.clairFond,
        surfaceContainerHigh: const Color(0xFFEFECE9),
        surfaceContainerHighest: CaisseTokens.ligne,
        primaryContainer: const Color(0xFFFDE3D7),
        onPrimaryContainer: const Color(0xFF7A2E0E),
        outline: CaisseTokens.bordChamp,
        outlineVariant: CaisseTokens.ligne,
        error: const Color(0xFFD64545),
      );
  final rondeur = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(CaisseTokens.rayonNav),
  );
  const tailleMin = Size(CaisseTokens.toucheMin, 48);
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    colorScheme: scheme,
    scaffoldBackgroundColor: CaisseTokens.clairFond,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.windows: _SansTransition(),
        TargetPlatform.macOS: _SansTransition(),
        TargetPlatform.linux: _SansTransition(),
      },
    ),
    // `.admin-header` : blanc, 76 px, filet `#ECE8E4`, titre 20 px gras.
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: CaisseTokens.encre,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 76,
      titleSpacing: 32,
      shape: Border(bottom: BorderSide(color: CaisseTokens.ligne)),
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: CaisseTokens.encre,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shadowColor: const Color(0x1417131C),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayonCarte),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    dividerTheme: const DividerThemeData(
      color: CaisseTokens.ligne,
      space: 1,
      thickness: 1,
    ),
    // Listes des pages (stock, rapports, historique, appareils, pointage) :
    // lignes blanches sur le fond crème, marges du back-office (32 px).
    listTileTheme: const ListTileThemeData(
      iconColor: CaisseTokens.encreDouce,
      textColor: CaisseTokens.encre,
      tileColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 32),
      minVerticalPadding: 12,
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: CaisseTokens.accent,
      unselectedLabelColor: CaisseTokens.encreDouce,
      indicatorColor: CaisseTokens.accent,
      dividerColor: CaisseTokens.ligne,
    ),
    // Champs du back-office : fond blanc, bord `#E4DFDA`, arrondi 13.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      labelStyle: const TextStyle(color: CaisseTokens.encreDouce),
      hintStyle: const TextStyle(color: CaisseTokens.encreMuette),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayonNav),
        borderSide: const BorderSide(color: CaisseTokens.bordChamp),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayonNav),
        borderSide: const BorderSide(color: CaisseTokens.bordChamp),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.rayonNav),
        borderSide: const BorderSide(color: CaisseTokens.accent, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: CaisseTokens.accent,
      side: const BorderSide(color: CaisseTokens.bordChamp),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CaisseTokens.pastille),
      ),
      labelStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontWeight: FontWeight.w600,
        color: CaisseTokens.encreDouce,
      ),
      secondaryLabelStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: CaisseTokens.encre,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 15),
      shape: rondeur,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: tailleMin,
        shape: rondeur,
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    // Bouton secondaire du back-office : blanc, bord `#E4DFDA`, texte `#5C5560`.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: tailleMin,
        shape: rondeur,
        side: const BorderSide(color: CaisseTokens.bordChamp),
        backgroundColor: Colors.white,
        foregroundColor: CaisseTokens.encreDouce,
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: tailleMin,
        shape: rondeur,
        foregroundColor: CaisseTokens.accent,
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: CaisseTokens.accent,
      foregroundColor: Colors.white,
      elevation: 4,
      focusElevation: 4,
      hoverElevation: 6,
    ),
  );
}
