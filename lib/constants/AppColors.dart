import 'package:flutter/material.dart';

/// Theme-invariant decor constants only. Every role-based color (text,
/// surfaces, accents, feedback states) lives in semantic_colors.dart and is
/// reached via `context.eco.<role>` — do not add theme-varying colors here.
class AppColors {
  AppColors._();

  /// Points/streak gold, identical in both themes.
  static const Color ecoPointsGold = Color(0xFFFFD700);

  /// The "liked"/destructive-adjacent red used on post hearts.
  static const Color postLikedColor = Color(0xFFFA4A38);
}
