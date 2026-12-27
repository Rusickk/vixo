import 'package:flutter/material.dart';

/// Vixo AMOLED Minimalist Color Palette.
/// Pure monochrome black & white, flat surfaces, 1px hairline borders, zero shadows.
abstract final class VixoColors {
  // Base canvas
  static const Color background = Color(0xFF000000);
  static const Color sidebarBackground = Color(0xFF070707);

  // Flat surface hierarchy (no elevation shadows)
  static const Color surface = Color(0xFF121214);
  static const Color surfaceElevated = Color(0xFF1A1A1D);
  static const Color surfaceHover = Color(0xFF1F1F23);
  static const Color surfacePressed = Color(0xFF27272C);

  // Crisp 1px hairline borders & dividers
  static const Color border = Color(0xFF1C1C1F);
  static const Color borderStrong = Color(0xFF2C2C31);

  // Text hierarchy
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8E8E93);
  static const Color textMuted = Color(0xFF56565B);

  // Icons
  static const Color iconActive = Color(0xFFFFFFFF);
  static const Color iconInactive = Color(0xFF6E6E73);

  // Monochrome accent — pure white
  static const Color accent = Color(0xFFFFFFFF);
  static const Color accentHover = Color(0xFFE5E5EA);
  static const Color accentSubtle = Color(0x14FFFFFF);

  // Semantic
  static const Color success = Color(0xFF34C759);
  static const Color warning = Color(0xFFFFD60A);
  static const Color danger = Color(0xFFFF453A);
}
