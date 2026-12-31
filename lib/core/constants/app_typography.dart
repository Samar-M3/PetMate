// PetMate Design System - Typography Tokens
// Based on MASTER.md: Varela Round (headings) + Nunito Sans (body)
// 
// Font Families:
// - Heading: Varela Round (soft, rounded, friendly) - loaded via Google Fonts
// - Body: Nunito Sans (friendly, legible, warm) - loaded via Google Fonts
// 
// Note: For production, add google_fonts package to pubspec.yaml
// For now, using system fonts that approximate the design system feel

import 'package:flutter/material.dart';

class AppTypography {
  // Font Families (when google_fonts is available)
  static const String headingFamily = 'Varela Round';
  static const String bodyFamily = 'Nunito Sans';

  // Text Themes using system fonts (fallback when google_fonts not available)
  // These approximate the design system font characteristics
  static TextTheme get textTheme => TextTheme(
        displayLarge: _headingStyle(fontSize: 57, weight: FontWeight.w400, letterSpacing: -0.25),
        displayMedium: _headingStyle(fontSize: 45, weight: FontWeight.w400),
        displaySmall: _headingStyle(fontSize: 36, weight: FontWeight.w400),
        headlineLarge: _headingStyle(fontSize: 32, weight: FontWeight.w700, letterSpacing: -0.5),
        headlineMedium: _headingStyle(fontSize: 28, weight: FontWeight.w700, letterSpacing: -0.3),
        headlineSmall: _headingStyle(fontSize: 24, weight: FontWeight.w700, letterSpacing: -0.2),
        titleLarge: _headingStyle(fontSize: 22, weight: FontWeight.w600, letterSpacing: 0),
        titleMedium: _headingStyle(fontSize: 18, weight: FontWeight.w600, letterSpacing: 0.1),
        titleSmall: _headingStyle(fontSize: 14, weight: FontWeight.w600, letterSpacing: 0.1),
        bodyLarge: _bodyStyle(fontSize: 16, weight: FontWeight.w400, letterSpacing: 0.15),
        bodyMedium: _bodyStyle(fontSize: 14, weight: FontWeight.w400, letterSpacing: 0.25),
        bodySmall: _bodyStyle(fontSize: 12, weight: FontWeight.w400, letterSpacing: 0.4),
        labelLarge: _bodyStyle(fontSize: 14, weight: FontWeight.w600, letterSpacing: 0.1),
        labelMedium: _bodyStyle(fontSize: 12, weight: FontWeight.w500, letterSpacing: 0.5),
        labelSmall: _bodyStyle(fontSize: 11, weight: FontWeight.w500, letterSpacing: 0.5),
      );

  // Heading Style Helper (uses rounded system font)
  static TextStyle _headingStyle({
    required double fontSize,
    FontWeight weight = FontWeight.w700,
    double letterSpacing = 0,
    double height = 1.2,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: 'SF Pro Rounded', // iOS rounded / Android fallback
      fontSize: fontSize,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: height,
      color: color,
    );
  }

  // Body Style Helper (uses clean system font)
  static TextStyle _bodyStyle({
    required double fontSize,
    FontWeight weight = FontWeight.w400,
    double letterSpacing = 0,
    double height = 1.5,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: 'SF Pro Text', // iOS / Android fallback
      fontSize: fontSize,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: height,
      color: color,
    );
  }

  // Convenience getters for common styles
  // Display / Hero
  static TextStyle get displayLarge => _headingStyle(fontSize: 57, weight: FontWeight.w400, letterSpacing: -0.25);
  static TextStyle get displayMedium => _headingStyle(fontSize: 45, weight: FontWeight.w400);
  static TextStyle get displaySmall => _headingStyle(fontSize: 36, weight: FontWeight.w400);

  // Headlines
  static TextStyle get headingLarge => _headingStyle(fontSize: 32, weight: FontWeight.w700, letterSpacing: -0.5);
  static TextStyle get headingMedium => _headingStyle(fontSize: 28, weight: FontWeight.w700, letterSpacing: -0.3);
  static TextStyle get headingSmall => _headingStyle(fontSize: 24, weight: FontWeight.w700, letterSpacing: -0.2);

  // Titles
  static TextStyle get titleLarge => _headingStyle(fontSize: 22, weight: FontWeight.w600);
  static TextStyle get titleMedium => _headingStyle(fontSize: 18, weight: FontWeight.w600, letterSpacing: 0.1);
  static TextStyle get titleSmall => _headingStyle(fontSize: 14, weight: FontWeight.w600, letterSpacing: 0.1);

  // Body
  static TextStyle get bodyLarge => _bodyStyle(fontSize: 16, weight: FontWeight.w400, letterSpacing: 0.15);
  static TextStyle get bodyMedium => _bodyStyle(fontSize: 14, weight: FontWeight.w400, letterSpacing: 0.25);
  static TextStyle get bodySmall => _bodyStyle(fontSize: 12, weight: FontWeight.w400, letterSpacing: 0.4);

  // Labels / UI
  static TextStyle get labelLarge => _bodyStyle(fontSize: 14, weight: FontWeight.w600, letterSpacing: 0.1);
  static TextStyle get labelMedium => _bodyStyle(fontSize: 12, weight: FontWeight.w500, letterSpacing: 0.5);
  static TextStyle get labelSmall => _bodyStyle(fontSize: 11, weight: FontWeight.w500, letterSpacing: 0.5);

  // Custom styles for specific use cases
  static TextStyle get statValue => _headingStyle(fontSize: 32, weight: FontWeight.w700, letterSpacing: -0.5, height: 1.1);
  static TextStyle get statLabel => _bodyStyle(fontSize: 12, weight: FontWeight.w500, letterSpacing: 0.5, height: 1.3);
  static TextStyle get buttonText => _bodyStyle(fontSize: 14, weight: FontWeight.w600, letterSpacing: 0.1, height: 1.2);
  static TextStyle get captionText => _bodyStyle(fontSize: 11, weight: FontWeight.w400, letterSpacing: 0.4, height: 1.4);
  static TextStyle get overlineText => _bodyStyle(fontSize: 10, weight: FontWeight.w600, letterSpacing: 1.5, height: 1.2);

  // Helper to create text styles with color
  static TextStyle heading({
    required double fontSize,
    FontWeight weight = FontWeight.w700,
    double letterSpacing = 0,
    double height = 1.2,
    Color? color,
  }) => _headingStyle(fontSize: fontSize, weight: weight, letterSpacing: letterSpacing, height: height, color: color);

  static TextStyle body({
    required double fontSize,
    FontWeight weight = FontWeight.w400,
    double letterSpacing = 0,
    double height = 1.5,
    Color? color,
  }) => _bodyStyle(fontSize: fontSize, weight: weight, letterSpacing: letterSpacing, height: height, color: color);

  // Google Fonts CSS Import (for web - when using google_fonts package)
  static const String googleFontsCss = '''
@import url('https://fonts.googleapis.com/css2?family=Nunito+Sans:wght@300;400;500;600;700&family=Varela+Round&display=swap');
''';
}