import 'package:flutter/material.dart';

class RunwayColors {
  // Brand — same in both themes
  static const Color brand = Color(0xFF9B5CFF);
  static const Color brandLight = Color(0xFFB885FF);
  static const Color brandGlow = Color(0x339B5CFF);

  // Accents — same in both themes
  static const Color accentBlue = Color(0xFF36C5F0);
  static const Color accentGreen = Color(0xFF2EB67D);
  static const Color accentYellow = Color(0xFFECB22E);
  static const Color accentPink = Color(0xFFE01E5A);
  static const Color accentGray = Color(0xFF9AA0A6);

  // Status
  static const Color statusComplete = accentGreen;
  static const Color statusOnPace = accentGreen;
  static const Color statusAhead = accentBlue;
  static const Color statusBehind = accentPink;
  static const Color statusNoData = accentGray;

  // Dark palette
  static const Color darkSurface = Color(0xFF16131A);
  static const Color darkSurfaceElevated = Color(0xFF1E1A24);
  static const Color darkSurfaceAlt = Color(0xFF120F17);
  static const Color darkBorder = Color(0xFF2C2733);
  static const Color darkTextPrimary = Color(0xFFF2EEF8);
  static const Color darkTextSecondary = Color(0xFF8A8296);

  // Light palette
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF9F9FB);
  static const Color lightSurfaceAlt = Color(0xFFF2F2F7);
  static const Color lightBorder = Color(0xFFE4E4E8);
  static const Color lightTextPrimary = Color(0xFF1A1A2E);
  static const Color lightTextSecondary = Color(0xFF6B6B80);

  // Gradients
  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF9B5CFF), Color(0xFF5C8FFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient cardGradientDark = const LinearGradient(
    colors: [Color(0xFF1E1A24), Color(0xFF18151E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient cardGradientLight = const LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF9F9FB)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Slack full color palette — used for track color variety
  static const Color slackAubergine  = Color(0xFF4A154B);
  static const Color slackBlue       = Color(0xFF36C5F0);
  static const Color slackGreen      = Color(0xFF2EB67D);
  static const Color slackYellow     = Color(0xFFECB22E);
  static const Color slackRed        = Color(0xFFE01E5A);
  static const Color slackOrange     = Color(0xFFE8A838);
  static const Color slackTeal       = Color(0xFF1BA1A1);
  static const Color slackIndigo     = Color(0xFF6264A7);
  static const Color slackCoral      = Color(0xFFDE5046);
  static const Color slackMint       = Color(0xFF62A560);

  static const List<Color> _palette = [
    brand,
    slackBlue,
    slackGreen,
    slackYellow,
    slackRed,
    slackOrange,
    slackTeal,
    slackIndigo,
    slackCoral,
    slackMint,
  ];

  static Color forTrackTitle(String title, {Color? fallback}) {
    // Deterministic color from title hash — cycles through the full Slack palette
    final hash = title.codeUnits.fold(0, (h, c) => h * 31 + c);
    return _palette[hash.abs() % _palette.length];
  }

  static Color forTrack(String title, String? hexColor) {
    if (hexColor != null && hexColor.isNotEmpty) {
      try {
        final hex = hexColor.replaceFirst('#', '');
        return Color(int.parse('FF$hex', radix: 16));
      } catch (_) {}
    }
    return forTrackTitle(title);
  }

  static Color forStatus(String status) {
    switch (status) {
      case 'complete': return statusComplete;
      case 'on-pace': return statusOnPace;
      case 'ahead': return statusAhead;
      case 'behind': return statusBehind;
      default: return statusNoData;
    }
  }
}

/// Theme-aware color accessors — use these in widgets instead of RunwayColors constants.
extension RunwayTheme on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get rwSurface => isDark ? RunwayColors.darkSurface : RunwayColors.lightSurface;
  Color get rwSurfaceElevated => isDark ? RunwayColors.darkSurfaceElevated : RunwayColors.lightSurfaceElevated;
  Color get rwSurfaceAlt => isDark ? RunwayColors.darkSurfaceAlt : RunwayColors.lightSurfaceAlt;
  Color get rwBorder => isDark ? RunwayColors.darkBorder : RunwayColors.lightBorder;
  Color get rwTextPrimary => isDark ? RunwayColors.darkTextPrimary : RunwayColors.lightTextPrimary;
  Color get rwTextSecondary => isDark ? RunwayColors.darkTextSecondary : RunwayColors.lightTextSecondary;
  LinearGradient get rwCardGradient => isDark ? RunwayColors.cardGradientDark : RunwayColors.cardGradientLight;
}
