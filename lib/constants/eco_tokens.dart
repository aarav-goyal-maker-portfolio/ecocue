import 'package:flutter/material.dart';

import 'package:ecohealth/core/theme/app_theme.dart';

/// Spacing, radius, and motion tokens codified from the de-facto scale the
/// screens already use (page padding 20, radii 12–28, 300ms transitions).
/// Values are the existing ones — adopting a token changes zero pixels.
class EcoTokens {
  EcoTokens._();

  // Spacing
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;

  /// Outer padding every top-level screen uses.
  static const double page = 20;

  /// Bottom navigation bar height (excluding the safe-area inset).
  static const double navBarHeight = 80;

  // Corner radii
  static const double rChip = 12;
  static const double rCard = 16;
  static const double rCardLarge = 20;
  static const double rHero = 24;
  static const double rShowcase = 28;

  // Motion
  static const Duration pressIn = Duration(milliseconds: 120);
  static const Duration pressOut = Duration(milliseconds: 220);
  static const Duration base = Duration(milliseconds: 300);
  static const Duration entrance = Duration(milliseconds: 400);
  static const Duration countUp = Duration(milliseconds: 900);
  static const Curve enter = Curves.easeOutCubic;
}

/// The two shadow recipes proven on the result hero card. On the pure-black
/// dark background a black drop shadow is invisible, so dark-mode depth
/// comes from a tinted glow (plus the hairline light border EcoCard adds).
class EcoShadows {
  EcoShadows._();

  /// Standard surface cards.
  static List<BoxShadow> card(BuildContext context, {Color? tint}) {
    if (context.isDarkMode) {
      return [
        BoxShadow(
          color: (tint ?? context.eco.glow).withValues(alpha: 0.10),
          blurRadius: 24,
          spreadRadius: -8,
        ),
      ];
    }
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.05),
        blurRadius: 20,
        offset: const Offset(0, 6),
      ),
    ];
  }

  /// Hero/gradient cards: stronger tinted layer + soft ambient (light) or a
  /// wide glow (dark).
  static List<BoxShadow> hero(BuildContext context, {Color? tint}) {
    final Color t = tint ?? context.eco.glow;
    if (context.isDarkMode) {
      return [
        BoxShadow(
          color: t.withValues(alpha: 0.18),
          blurRadius: 40,
          spreadRadius: -10,
        ),
      ];
    }
    return [
      BoxShadow(
        color: t.withValues(alpha: 0.30),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.06),
        blurRadius: 32,
        offset: const Offset(0, 12),
      ),
    ];
  }
}
