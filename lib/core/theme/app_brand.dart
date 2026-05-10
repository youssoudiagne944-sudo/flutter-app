import 'package:flutter/material.dart';

/// Brand identity centrale di Affyliate.
/// Questo file serve per evitare colori e stili sparsi nell'app.
/// L'obiettivo è avere un look premium, pulito, business e moderno.
class AppBrand {
  AppBrand._();

  /// Colori principali.
  static const Color primary = Color(0xFF6C5CE7);
  static const Color primaryDark = Color(0xFF4834D4);
  static const Color accent = Color(0xFF00CEC9);
  static const Color success = Color(0xFF00B894);
  static const Color warning = Color(0xFFFDCB6E);
  static const Color danger = Color(0xFFE84393);

  /// Colori neutri.
  static const Color background = Color(0xFFF7F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFF1F2F8);
  static const Color textPrimary = Color(0xFF15151F);
  static const Color textSecondary = Color(0xFF6B6B7A);
  static const Color border = Color(0xFFE5E6EF);

  /// Radius standard.
  static const double radiusSm = 12;
  static const double radiusMd = 18;
  static const double radiusLg = 26;
  static const double radiusXl = 34;

  /// Gradient principale usato per CTA, elementi hero e stati attivi.
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6C5CE7), Color(0xFF8E7CFF), Color(0xFF00CEC9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Gradient più scuro, utile per splash e sezioni importanti.
  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF15151F), Color(0xFF2D235F), Color(0xFF4834D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Ombra soft premium.
  static List<BoxShadow> softShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.08),
      blurRadius: 32,
      offset: const Offset(0, 18),
    ),
  ];

  /// Ombra più evidente per CTA e card selezionate.
  static List<BoxShadow> accentShadow = [
    BoxShadow(
      color: primary.withValues(alpha: 0.26),
      blurRadius: 26,
      offset: const Offset(0, 14),
    ),
  ];
}
