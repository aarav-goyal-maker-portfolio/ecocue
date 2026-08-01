import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/widgets/common/pressable_tilt.dart';

/// The one card primitive. Replaces the hand-rolled
/// `Container(color: surface, border: outline, radius: 16)` pattern repeated
/// across the dashboard, plus the gradient hero variant.
///
/// Flat cards: `surface` fill + `outline` hairline + soft card shadow.
/// Hero cards ([EcoCard.hero]): gradient fill, hero shadow recipe, and in
/// dark mode a light hairline for edge definition (black shadows are
/// invisible on the pure-black background).
class EcoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Gradient? gradient;

  /// Tint for the shadow recipe; defaults to `eco.glow`. Pass the gradient's
  /// deep stop for hero cards so the shadow reads as the card's own color.
  final Color? shadowTint;
  final bool _hero;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// Clips the child to the rounded rect — required when the child paints
  /// edge-to-edge layers (textures, sheens, images).
  final bool clip;

  const EcoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(EcoTokens.s16),
    this.radius = EcoTokens.rCard,
    this.color,
    this.gradient,
    this.shadowTint,
    this.onTap,
    this.semanticLabel,
    this.clip = false,
  }) : _hero = false;

  const EcoCard.hero({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(EcoTokens.s20),
    this.radius = EcoTokens.rHero,
    this.color,
    this.gradient,
    this.shadowTint,
    this.onTap,
    this.semanticLabel,
    this.clip = true,
  }) : _hero = true;

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDarkMode;
    final bool tinted = gradient != null;

    // Flat cards keep the outline hairline in both themes; gradient cards
    // only need edge definition in dark mode.
    final Border? border = tinted
        ? (isDark
            ? Border.all(color: Colors.white.withValues(alpha: 0.08))
            : null)
        : Border.all(color: context.eco.outline);

    Widget card = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tinted ? null : (color ?? context.eco.surface),
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: border,
        boxShadow: _hero
            ? EcoShadows.hero(context, tint: shadowTint)
            : EcoShadows.card(context, tint: shadowTint),
      ),
      child: clip
          ? ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Padding(padding: padding, child: child),
            )
          : Padding(padding: padding, child: child),
    );

    if (onTap != null) {
      card = PressableTilt(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.lightImpact();
            onTap!();
          },
          child: card,
        ),
      );
    }

    if (semanticLabel != null) {
      card = Semantics(
        button: onTap != null,
        label: semanticLabel,
        child: card,
      );
    }

    return card;
  }
}
