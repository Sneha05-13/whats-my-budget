import 'package:flutter/material.dart';

/// WhatsMyBudget brand and semantic color tokens.
class AppColors {
  const AppColors._();

  // Brand Core Palette
  static const Color forestGreen = Color(0xFF173D32);
  static const Color forestGreenLight = Color(0xFF235748);
  static const Color softMint = Color(0xFFE9F2EA);
  static const Color warmCream = Color(0xFFF6F3EC);
  static const Color softAmber = Color(0xFFE9A45B);
  static const Color white = Color(0xFFFFFFFF);
  static const Color primaryText = Color(0xFF202923);
  static const Color secondaryText = Color(0xFF7C877F);

  // Subtle borders & surfaces
  static const Color outline = Color(0xFFE4E7DF);
  static const Color surfaceTint = Color(0xFFF1F5F0);

  // Semantic Status Colors
  static const Color success = Color(0xFF1F6A4A);
  static const Color successSurface = Color(0xFFE5F3EC);
  static const Color warning = Color(0xFFC97822);
  static const Color warningSurface = Color(0xFFFBF0E1);
  static const Color danger = Color(0xFFC24A3E);
  static const Color dangerSurface = Color(0xFFFBEAE8);

  // Dark Mode Counterparts
  static const Color darkBackground = Color(0xFF101815);
  static const Color darkSurface = Color(0xFF17221E);
  static const Color darkSurfaceElevated = Color(0xFF1F2D28);
  static const Color darkOutline = Color(0xFF2B3B35);
  static const Color darkPrimaryText = Color(0xFFF2F5F2);
  static const Color darkSecondaryText = Color(0xFFA0ADA4);

  /// Curated chart palette harmonizing with Forest Green, Mint, Cream, and Amber.
  static const List<Color> chartPalette = <Color>[
    Color(0xFF173D32),
    Color(0xFFE9A45B),
    Color(0xFF3E7B67),
    Color(0xFFD27D46),
    Color(0xFF6B9E8A),
    Color(0xFF5A7394),
    Color(0xFF9E7B9B),
    Color(0xFF7D9A6B),
    Color(0xFFC25E5B),
    Color(0xFF8A948D),
  ];
}
