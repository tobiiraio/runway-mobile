import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'colors.dart';
import 'typography.dart';
import 'spacing.dart';

class AppTheme {
  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    surface: RunwayColors.darkSurface,
    surfaceElevated: RunwayColors.darkSurfaceElevated,
    scaffoldBg: RunwayColors.darkSurfaceAlt,
    border: RunwayColors.darkBorder,
    textPrimary: RunwayColors.darkTextPrimary,
    textSecondary: RunwayColors.darkTextSecondary,
    textTheme: RunwayTypography.textTheme,
    statusBarBrightness: Brightness.dark,
    statusBarIconBrightness: Brightness.light,
  );

  static ThemeData get light => _build(
    brightness: Brightness.light,
    surface: RunwayColors.lightSurface,
    surfaceElevated: RunwayColors.lightSurfaceElevated,
    scaffoldBg: RunwayColors.lightSurfaceAlt,
    border: RunwayColors.lightBorder,
    textPrimary: RunwayColors.lightTextPrimary,
    textSecondary: RunwayColors.lightTextSecondary,
    textTheme: RunwayTypography.lightTextTheme,
    statusBarBrightness: Brightness.light,
    statusBarIconBrightness: Brightness.dark,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color surface,
    required Color surfaceElevated,
    required Color scaffoldBg,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
    required TextTheme textTheme,
    required Brightness statusBarBrightness,
    required Brightness statusBarIconBrightness,
  }) {
    final isDark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: RunwayTypography.fontFamily,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: RunwayColors.brand,
        onPrimary: Colors.white,
        secondary: RunwayColors.accentBlue,
        onSecondary: Colors.white,
        surface: surface,
        onSurface: textPrimary,
        outline: border,
        error: RunwayColors.accentPink,
        onError: Colors.white,
        surfaceContainerHighest: surfaceElevated,
        onSurfaceVariant: textSecondary,
      ),
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarBrightness: statusBarBrightness,
          statusBarIconBrightness: statusBarIconBrightness,
          statusBarColor: Colors.transparent,
        ),
        titleTextStyle: TextStyle(
          fontFamily: RunwayTypography.fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      cardTheme: CardThemeData(
        color: surfaceElevated,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Spacing.radiusLg),
          side: BorderSide(color: border, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: RunwayColors.brand,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: const TextStyle(fontFamily: RunwayTypography.fontFamily, fontSize: 14, fontWeight: FontWeight.w600),
          shape: const StadiumBorder(),
          minimumSize: const Size.fromHeight(52),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: RunwayColors.brand,
          side: BorderSide(color: border),
          textStyle: const TextStyle(fontFamily: RunwayTypography.fontFamily, fontSize: 13, fontWeight: FontWeight.w500),
          shape: const StadiumBorder(),
          minimumSize: const Size.fromHeight(44),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? RunwayColors.darkSurfaceElevated : RunwayColors.lightSurfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.base, vertical: Spacing.md),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(Spacing.radiusSm), borderSide: BorderSide(color: border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Spacing.radiusSm), borderSide: BorderSide(color: border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Spacing.radiusSm), borderSide: const BorderSide(color: RunwayColors.brand, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Spacing.radiusSm), borderSide: const BorderSide(color: RunwayColors.accentPink)),
        labelStyle: TextStyle(fontFamily: RunwayTypography.fontFamily, color: textSecondary),
        hintStyle: TextStyle(fontFamily: RunwayTypography.fontFamily, color: textSecondary),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      tabBarTheme: TabBarThemeData(
        labelColor: RunwayColors.brand,
        unselectedLabelColor: textSecondary,
        indicatorColor: RunwayColors.brand,
        dividerColor: border,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Spacing.radiusLg)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? RunwayColors.darkSurfaceElevated : RunwayColors.lightSurfaceElevated,
        contentTextStyle: TextStyle(fontFamily: RunwayTypography.fontFamily, color: textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Spacing.radiusSm)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
