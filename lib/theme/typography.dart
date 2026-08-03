import 'package:flutter/material.dart';

class RunwayTypography {
  static const String fontFamily = 'Poppins';

  static TextTheme get textTheme => const TextTheme(
    displayLarge: TextStyle(fontFamily: fontFamily, fontSize: 28, fontWeight: FontWeight.w600, color: Color(0xFFF2EEF8)),
    titleLarge: TextStyle(fontFamily: fontFamily, fontSize: 20, fontWeight: FontWeight.w600, color: Color(0xFFF2EEF8)),
    titleMedium: TextStyle(fontFamily: fontFamily, fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFFF2EEF8)),
    bodyMedium: TextStyle(fontFamily: fontFamily, fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFFF2EEF8)),
    bodySmall: TextStyle(fontFamily: fontFamily, fontSize: 12, fontWeight: FontWeight.w400, color: Color(0xFF8A8296)),
    labelLarge: TextStyle(fontFamily: fontFamily, fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white),
  );

  static TextTheme get lightTextTheme => const TextTheme(
    displayLarge: TextStyle(fontFamily: fontFamily, fontSize: 28, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E)),
    titleLarge: TextStyle(fontFamily: fontFamily, fontSize: 20, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E)),
    titleMedium: TextStyle(fontFamily: fontFamily, fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFF1A1A2E)),
    bodyMedium: TextStyle(fontFamily: fontFamily, fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFF1A1A2E)),
    bodySmall: TextStyle(fontFamily: fontFamily, fontSize: 12, fontWeight: FontWeight.w400, color: Color(0xFF6B6B80)),
    labelLarge: TextStyle(fontFamily: fontFamily, fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white),
  );
}
