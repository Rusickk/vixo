import 'package:flutter/material.dart';

import '../settings/vixo_settings.dart';
import 'vixo_colors.dart';
import 'vixo_spacing.dart';
import 'vixo_typography.dart';

/// Flat AMOLED dark theme for Vixo — strictly zero shadows, zero elevation tint.
abstract final class VixoTheme {
  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: VixoColors.accent,
      onPrimary: VixoColors.background,
      secondary: VixoColors.surfaceElevated,
      onSecondary: VixoColors.textPrimary,
      surface: VixoColors.background,
      onSurface: VixoColors.textPrimary,
      surfaceContainerHighest: VixoColors.surface,
      outline: VixoColors.border,
      outlineVariant: VixoColors.borderStrong,
      error: VixoColors.danger,
      onError: VixoColors.textPrimary,
    );

    final canvas = VixoSettings.instance.canvasColor;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: VixoTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      shadowColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: VixoColors.surfaceHover,
      focusColor: VixoColors.surfaceHover,
      textTheme: VixoTypography.textTheme,
      dividerTheme: const DividerThemeData(
        color: VixoColors.border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: VixoColors.background,
        foregroundColor: VixoColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: VixoTypography.heading,
      ),
      cardTheme: const CardThemeData(
        color: VixoColors.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(VixoSpacing.radiusLg),
          ),
          side: BorderSide(color: VixoColors.border, width: 1),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: VixoColors.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(VixoSpacing.radiusXl),
          ),
          side: BorderSide(color: VixoColors.border, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: VixoColors.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(VixoSpacing.radiusXl),
          ),
        ),
      ),
      tooltipTheme: const TooltipThemeData(
        waitDuration: Duration(milliseconds: 450),
        decoration: BoxDecoration(
          color: VixoColors.surfaceElevated,
          borderRadius: BorderRadius.all(
            Radius.circular(VixoSpacing.radiusSm),
          ),
          border: Border.fromBorderSide(
            BorderSide(color: VixoColors.borderStrong, width: 1),
          ),
        ),
        textStyle: VixoTypography.caption,
      ),
    );
  }
}
