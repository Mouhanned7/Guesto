import 'package:flutter/material.dart';

/// Palette de l'écran de poste.
///
/// Sombre, et ce n'est pas une préférence esthétique : le téléphone reste
/// allumé en permanence au passe, souvent dans un couloir sombre, parfois face
/// à un cuisinier ébloui par les plaques. Un fond blanc permanent fatigue et
/// consomme.
///
/// Les couleurs reprennent celles de l'App Serveur — une salle où la caisse,
/// le serveur et la cuisine se ressemblent s'apprend en un service.
class Cuisine {
  Cuisine._();

  static const fond = Color(0xFF120F16);
  static const carte = Color(0xFF1C1822);
  static const marque = Color(0xFFF4682E);

  static const texte = Color(0xFFF5F2F7);
  static const texteAttenue = Color(0xFF9A93A3);

  /// Consignes du convive — allergies comprises. Le seul accent chaud de
  /// l'écran : s'il y en avait deux, aucun ne sauterait aux yeux.
  static const alerte = Color(0xFFE2A33A);

  static const succes = Color(0xFF3FB27F);
  static const danger = Color(0xFFDC7474);

  static Color voile(Color c, [double o = 0.16]) => c.withValues(alpha: o);

  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: fond,
    colorScheme: ColorScheme.fromSeed(
      seedColor: marque,
      brightness: Brightness.dark,
      surface: carte,
    ),
    fontFamily: 'Roboto',
  );
}
