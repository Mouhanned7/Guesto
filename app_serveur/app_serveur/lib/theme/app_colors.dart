import 'package:flutter/material.dart';

/// Guesto serveur app — dark design system, aligné sur la maquette HTML
/// (« guestu version heml.html », frames Server*).
/// Accent orange sur surfaces bleu-nuit neutres.
class AppColors {
  AppColors._();

  // Brand
  static const brand = Color(0xFFF4682E);
  static const brand2 = Color(0xFFF8964F);
  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brand, brand2],
  );

  // Dark surfaces (maquette : #0E1116 fond, #080A0D zones profondes, #171C23 cartes)
  static const bg = Color(0xFF0E1116); // app background
  static const bgDeep = Color(0xFF080A0D); // headers, zones les plus sombres
  static const nav = Color(0xFF0B0E12); // bottom navigation
  static const surface = Color(0xFF171C23); // cards
  static const surfaceOnDeep = Color(0xFF1B212A); // cards posées sur bgDeep
  static const surfaceAlt = Color(0xFF232A33); // raised / pressed
  static const surfaceHi = Color(0xFF2E3540); // chips, dividers on cards

  // Lines
  static const line = Color(0x14FFFFFF); // ~8% white
  static const lineStrong = Color(0x24FFFFFF);

  // Text (maquette : titres #FFF, corps #E6EAF0, secondaire #AEB6C0, muted #9A9A9A, inactif #6D665E)
  static const textPrimary = Color(0xFFE6EAF0);
  static const textSecondary = Color(0xFFAEB6C0);
  static const textMuted = Color(0xFF9A9A9A);
  static const textWarm = Color(0xFF8C857E); // libellés sur zones bgDeep
  static const textFaint = Color(0xFF6D665E);
  static const textHint = Color(0xFF6B7480); // placeholders, heures

  // Status / semantic
  static const success = Color(0xFF5FCF8A);
  static const successDeep = Color(0xFF3C8F5F);
  static const info = Color(0xFF4285F4);
  static const amber = Color(0xFFFFD27A);
  static const violet = Color(0xFF8A4FBE);
  static const danger = Color(0xFFDC7474);
  static const star = Color(0xFFFBC02D);
  static const teal = Color(0xFF14A8A0);

  /// Soft translucent tint of a semantic color for badge backgrounds on dark.
  static Color tint(Color c, [double opacity = 0.16]) =>
      c.withValues(alpha: opacity);
}
