import 'package:flutter/material.dart';

/// PetMate Design System Colors
/// Based on MASTER.md: Warm, trustworthy, human-crafted interface
/// Primary: #F97316 (Playful Orange) | Accent/CTA: #2563EB (Trust Blue)
/// Background: #FFF7ED (Warm Cream) | Card: #FFFFFF | Border: #FED7AA
class AppColors {
  // Primary - Playful Orange
  static const Color primary = Color(0xFFF97316);
  static const Color primaryLight = Color(0xFFFB923C);
  static const Color primaryDark = Color(0xFFEA580C);
  static const Color primaryContainer = Color(0xFFFFEDD5);
  static const Color onPrimary = Color(0xFF0F172A);

  // Accent / CTA - Trust Blue
  static const Color accent = Color(0xFF2563EB);
  static const Color accentLight = Color(0xFF3B82F6);
  static const Color accentDark = Color(0xFF1D4ED8);
  static const Color accentContainer = Color(0xFFDBEAFE);
  static const Color onAccent = Color(0xFFFFFFFF);

  // Secondary - Warm Orange
  static const Color secondary = Color(0xFFFB923C);
  static const Color secondaryLight = Color(0xFFFDBA74);
  static const Color secondaryDark = Color(0xFFF97316);
  static const Color onSecondary = Color(0xFF0F172A);

  // Background & Surfaces
  static const Color background = Color(0xFFFFF7ED);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFFFF1E6);
  static const Color surfaceContainer = Color(0xFFFFECD9);

  // Text & Neutral Tones
  static const Color textPrimary = Color(0xFF9A3412);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textOnSurface = Color(0xFF1E293B);

  // Border & Dividers
  static const Color border = Color(0xFFFED7AA);
  static const Color borderStrong = Color(0xFFF97316);
  static const Color divider = Color(0xFFFED7AA);

  // Form & Input
  static const Color inputFill = Color(0xFFFFFFFF);
  static const Color inputBorder = Color(0xFFFED7AA);
  static const Color inputBorderFocus = Color(0xFFF97316);
  static const Color inputBorderError = Color(0xFFDC2626);

  // State Colors
  static const Color success = Color(0xFF16A34A);
  static const Color successContainer = Color(0xFFDCFCE7);
  static const Color error = Color(0xFFDC2626);
  static const Color errorContainer = Color(0xFFFEF2F2);
  static const Color warning = Color(0xFFD97706);
  static const Color warningContainer = Color(0xFFFFFBE6);
  static const Color info = Color(0xFF2563EB);
  static const Color infoContainer = Color(0xFFDBEAFE);

  // Shadow
  static const Color shadowColor = Color(0xFF000000);

  // Overlay / Scrim
  static const Color scrim = Color(0x80000000);
  static const Color modalScrim = Color(0x99000000);

  // ============================================================
  // BACKWARD COMPATIBILITY ALIASES (Legacy Color Names)
  // These maintain compatibility with existing code
  // ============================================================
  
  // Legacy Sage Green palette -> mapped to new orange/blue palette
  static const Color terracotta = primary;           // #F97316 (was #D97757)
  static const Color terracottaLight = primaryLight; // #FB923C (was #E89376)
  static const Color terracottaDark = primaryDark;   // #EA580C (was #BA5F40)
  
  // Legacy Cream palette -> mapped to new warm cream palette
  static const Color cream = background;        // #FFF7ED (was #FBF8F2)
  static const Color creamDark = surfaceVariant; // #FFF1E6 (was #F2ECE1)
  
  // Legacy primary (Sage Green) -> mapped to new primary (Orange)
  // Kept for backward compatibility where old primary was used
  static const Color primaryLegacy = Color(0xFF7C9082);
  static const Color primaryLightLegacy = Color(0xFF9FB2A5);
  static const Color primaryDarkLegacy = Color(0xFF55685B);
  
  // Legacy text colors
  static const Color textPrimaryLegacy = Color(0xFF2C3531);
  static const Color textSecondaryLegacy = Color(0xFF6B7B73);
  static const Color textMutedLegacy = Color(0xFF9DAAA2);
  
  // Legacy border
  static const Color borderLegacy = Color(0xFFDDE3DF);
  static const Color inputFillLegacy = Color(0xFFF6F8F6);
}
