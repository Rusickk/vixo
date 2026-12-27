import 'package:flutter/material.dart';

import 'vixo_colors.dart';

/// Vixo Typography System built exclusively on Google Fonts' Onest.
/// Weights mapped intentionally across brand, headings, cards, body, and controls.
abstract final class VixoTypography {
  static const String fontFamily = 'Onest';

  /// Brand wordmark — Onest ExtraBold (800)
  static const TextStyle logo = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    height: 1.0,
    letterSpacing: -0.6,
    color: VixoColors.textPrimary,
  );

  /// Hero / large display titles — Onest Bold (700)
  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.5,
    color: VixoColors.textPrimary,
  );

  /// Page headings ("Главная", "Каталог", "Библиотека") — Onest SemiBold (600)
  static const TextStyle heading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.35,
    color: VixoColors.textPrimary,
  );

  /// Section subheadings ("Продолжить просмотр", "По жанрам") — Onest SemiBold (600)
  static const TextStyle subheading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.2,
    color: VixoColors.textPrimary,
  );

  /// Poster & card titles — Onest Medium (500)
  static const TextStyle cardTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.3,
    letterSpacing: -0.1,
    color: VixoColors.textPrimary,
  );

  /// Primary body text — Onest Regular (400)
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.45,
    letterSpacing: 0,
    color: VixoColors.textPrimary,
  );

  /// Secondary body text & metadata ("2026 · Фильм") — Onest Regular (400)
  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0,
    color: VixoColors.textSecondary,
  );

  /// Buttons & interactive controls — Onest SemiBold (600)
  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.1,
    color: VixoColors.textPrimary,
  );

  /// Navigation menu labels — Onest Medium (500)
  static const TextStyle navLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: -0.1,
    color: VixoColors.textSecondary,
  );

  /// Active navigation menu labels — Onest SemiBold (600)
  static const TextStyle navLabelActive = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.1,
    color: VixoColors.textPrimary,
  );

  /// Captions, ratings, micro-badges — Onest Light/Regular (400)
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.3,
    letterSpacing: 0.1,
    color: VixoColors.textSecondary,
  );

  static TextTheme get textTheme => const TextTheme(
        displaySmall: display,
        headlineMedium: heading,
        titleMedium: subheading,
        titleSmall: cardTitle,
        bodyLarge: body,
        bodyMedium: bodySmall,
        labelLarge: button,
        labelSmall: caption,
      );
}
