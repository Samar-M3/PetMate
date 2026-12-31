// PetMate Design System - Spacing Tokens
// Based on MASTER.md: 4/8dp spacing rhythm with clear hierarchy
// 
// Space Scale: xs=4, sm=8, md=16, lg=24, xl=32, 2xl=48, 3xl=64

import 'package:flutter/material.dart';

class AppSpacing {
  // Base unit: 4px
  static const double baseUnit = 4.0;

  // Spacing tokens
  static const double xs = baseUnit;        // 4px  - Tight gaps
  static const double sm = baseUnit * 2;    // 8px  - Icon gaps, inline spacing
  static const double md = baseUnit * 4;    // 16px - Standard padding
  static const double lg = baseUnit * 6;    // 24px - Section padding
  static const double xl = baseUnit * 8;    // 32px - Large gaps
  static const double xxl = baseUnit * 12;  // 48px - Section margins
  static const double xxxl = baseUnit * 16; // 64px - Hero padding

  // Convenience getters matching MASTER.md CSS variables
  static const double spaceXs = xs;
  static const double spaceSm = sm;
  static const double spaceMd = md;
  static const double spaceLg = lg;
  static const double spaceXl = xl;
  static const double space2xl = xxl;
  static const double space3xl = xxxl;

  // Border Radius Scale
  static const double radiusXs = 4;    // 4px  - Small elements
  static const double radiusSm = 8;    // 8px  - Buttons, inputs
  static const double radiusMd = 12;   // 12px - Cards
  static const double radiusLg = 16;   // 16px - Large cards, modals
  static const double radiusXl = 24;   // 24px - Hero, featured
  static const double radiusFull = 9999; // Fully rounded

  // Elevation / Shadow Depths (matching MASTER.md)
  // Note: BoxShadow can't be const, so these are static final
  static final List<BoxShadow> shadowSm = [
    BoxShadow(
      color: const Color(0x0D000000), // 0.05 opacity
      blurRadius: 2,
      offset: const Offset(0, 1),
    ),
  ];

  static final List<BoxShadow> shadowMd = [
    BoxShadow(
      color: const Color(0x1A000000), // 0.10 opacity
      blurRadius: 6,
      offset: const Offset(0, 4),
    ),
  ];

  static final List<BoxShadow> shadowLg = [
    BoxShadow(
      color: const Color(0x1A000000), // 0.10 opacity
      blurRadius: 15,
      offset: const Offset(0, 10),
    ),
  ];

  static final List<BoxShadow> shadowXl = [
    BoxShadow(
      color: const Color(0x26000000), // 0.15 opacity
      blurRadius: 25,
      offset: const Offset(0, 20),
    ),
  ];

  // Claymorphism Shadows (soft double shadows for tactile feel)
  static List<BoxShadow> clayShadow({double elevation = 1.0}) {
    final baseBlur = 8.0 * elevation;
    final baseOffset = 4.0 * elevation;
    return [
      // Outer shadow
      BoxShadow(
        color: const Color(0x1A000000), // 0.10
        blurRadius: baseBlur,
        offset: Offset(0, baseOffset),
        spreadRadius: -2 * elevation,
      ),
      // Inner highlight (subtle)
      BoxShadow(
        color: const Color(0x14FFFFFF), // 0.08
        blurRadius: baseBlur * 0.5,
        offset: Offset(0, -baseOffset * 0.3),
        spreadRadius: -4 * elevation,
      ),
    ];
  }

  static List<BoxShadow> clayShadowPressed({double elevation = 1.0}) {
    final baseBlur = 4.0 * elevation;
    final baseOffset = 2.0 * elevation;
    return [
      BoxShadow(
        color: const Color(0x1A000000),
        blurRadius: baseBlur,
        offset: Offset(0, baseOffset),
        spreadRadius: -1 * elevation,
      ),
      BoxShadow(
        color: const Color(0x14FFFFFF),
        blurRadius: baseBlur * 0.5,
        offset: Offset(0, -baseOffset * 0.2),
        spreadRadius: -2 * elevation,
      ),
    ];
  }

  // Layout constraints
  static const double maxContentWidth = 430; // Mobile-first max width
  static const double sidebarWidth = 280;
  static const double appBarHeight = 56;
  static const double bottomNavHeight = 80;
  static const double tabBarHeight = 48;

  // Animation durations (matching MASTER.md: 150-300ms transitions)
  static const Duration durationFast = Duration(milliseconds: 150);
  static const Duration durationNormal = Duration(milliseconds: 200);
  static const Duration durationSlow = Duration(milliseconds: 300);
  static const Duration durationPage = Duration(milliseconds: 400);

  // Standard curves
  static const Curve curveStandard = Curves.easeOutCubic;
  static const Curve curveSpring = Curves.elasticOut;
  static const Curve curveSharp = Curves.easeInOutCubic;
}