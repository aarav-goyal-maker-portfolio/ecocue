import 'package:flutter/material.dart';

/// Role-based semantic colors (Design F), registered as a ThemeExtension on
/// both themes in app_theme.dart.
///
/// Initial values are mapped 1:1 FROM the de-facto tokens screens already
/// use (signUpTextHeader → textPrimary, dashboardEcoTipText → textSecondary,
/// startButtonChallengesPage → accent, …), so adopting a role token changes
/// zero pixels. New 3.7.0 surfaces use these roles directly; existing
/// screens migrate in the release that touches them.
@immutable
class EcoColors extends ThemeExtension<EcoColors> {
  /// Headings and prominent numbers (from signUpTextHeader).
  final Color textPrimary;

  /// Body copy (from communityPostContent).
  final Color textBody;

  /// Supporting/labels (from dashboardEcoTipText).
  final Color textSecondary;

  /// Page background (from dashboardBackground).
  final Color background;

  /// Card background (from trackCardBackground).
  final Color surface;

  /// Subtle chip/inset background (from dashboardProgressBarBg).
  final Color surfaceAlt;

  /// Card borders and dividers (from trackCardBorder).
  final Color outline;

  /// Primary action color (from startButtonChallengesPage).
  final Color accent;

  /// Text/icons placed on [accent].
  final Color onAccent;

  /// Positive states (from successGreen).
  final Color success;

  /// Caution states.
  final Color warning;

  /// Errors and destructive actions (from ecoPointsNegative).
  final Color error;

  /// Brand highlight/glow, points and streaks (from ecoPointsGlow).
  final Color glow;

  /// Text-field / input fill. Replaces the four divergent fills
  /// (profileTextFieldBackground, fieldFillColor, dailyLogTextField,
  /// textFieldDarkerBg) with one role.
  final Color field;

  const EcoColors({
    required this.textPrimary,
    required this.textBody,
    required this.textSecondary,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.outline,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.warning,
    required this.error,
    required this.glow,
    required this.field,
  });

  // Light values retuned in Phase 6 (D3/D4): textSecondary was 0xFF154008 —
  // darker than textPrimary, inverting the hierarchy; success was 0xFF4CAF50
  // and warning 0xFFFF9800 — both under 3:1 as text on white. All text roles
  // now clear WCAG AA (4.5:1) on background and surface; see REVIVAL_PLAN.md.
  static const light = EcoColors(
    textPrimary: Color(0xFF2B4724),
    textBody: Color(0xFF1A1A1A),
    textSecondary: Color(0xFF5A6B57),
    background: Color(0xFFF5F5F5),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFE8F5E8),
    outline: Color(0xFFE0E0E0),
    accent: Color(0xFF2E7D32),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF2E7D32),
    warning: Color(0xFFB45309),
    error: Color(0xFFD32F2F),
    glow: Color(0xFF4CAF50),
    field: Color(0xFFEAF1E7),
  );

  static const dark = EcoColors(
    textPrimary: Color(0xFFFFFFFF),
    textBody: Color(0xFFFFFFFF),
    textSecondary: Color(0xFF9EC794),
    background: Color(0xFF000000),
    surface: Color(0xFF1A1A1A),
    surfaceAlt: Color(0xFF406633),
    outline: Color(0xFF333333),
    accent: Color(0xFF3BB814),
    onAccent: Color(0xFF000000),
    success: Color(0xFF3BA130),
    warning: Color(0xFFFF9800),
    error: Color(0xFFEF5350),
    glow: Color(0xFF3BB814),
    field: Color(0xFF2B3630),
  );

  static EcoColors of(BuildContext context) =>
      Theme.of(context).extension<EcoColors>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  @override
  EcoColors copyWith({
    Color? textPrimary,
    Color? textBody,
    Color? textSecondary,
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? outline,
    Color? accent,
    Color? onAccent,
    Color? success,
    Color? warning,
    Color? error,
    Color? glow,
    Color? field,
  }) {
    return EcoColors(
      textPrimary: textPrimary ?? this.textPrimary,
      textBody: textBody ?? this.textBody,
      textSecondary: textSecondary ?? this.textSecondary,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      outline: outline ?? this.outline,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      glow: glow ?? this.glow,
      field: field ?? this.field,
    );
  }

  @override
  EcoColors lerp(ThemeExtension<EcoColors>? other, double t) {
    if (other is! EcoColors) return this;
    return EcoColors(
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textBody: Color.lerp(textBody, other.textBody, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      glow: Color.lerp(glow, other.glow, t)!,
      field: Color.lerp(field, other.field, t)!,
    );
  }
}

/// Convenience accessor: `context.eco.textPrimary`.
extension EcoColorsContext on BuildContext {
  EcoColors get eco => EcoColors.of(this);
}

/// THE carbon-category palette. Replaces the five divergent copies that
/// lived in dashboard_page, daily_log_page, both result pages, and the
/// daily-log detail/history pages. Values standardize on the set the result
/// and daily-log pages already shared.
class EcoCategoryColors {
  EcoCategoryColors._();

  static const electricity = Color(0xFFFFB300);
  static const homeFuels = Color(0xFFFF7043);
  static const transport = Color(0xFF2196F3);
  static const flights = Color(0xFF9C27B0);
  static const food = Color(0xFF4CAF50);
  static const lifestyle = Color(0xFF00BCD4);
  static const hotels = Color(0xFF00BCD4);
  static const water = Color(0xFF03A9F4);
  static const fallback = Color(0xFF26A69A);

  static const Map<String, Color> byKey = {
    'electricity': electricity,
    'energy': electricity,
    'homeFuels': homeFuels,
    'transport': transport,
    'transportation': transport,
    'flights': flights,
    'food': food,
    'diet': food,
    'lifestyle': lifestyle,
    'hotels': hotels,
    'water': water,
  };

  static Color forKey(String key) => byKey[key] ?? fallback;
}
