import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The one back button (D6): 44pt target, consistent glyph, screen-reader
/// label. Pops by default; if the stack can't pop (deep link), goes to
/// [fallbackRoute] when provided.
class AppBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String? fallbackRoute;

  /// Set when the button sits on imagery/gradients where theme colors would
  /// vanish (e.g. the welcome hero).
  final Color? color;

  const AppBackButton({
    super.key,
    this.onPressed,
    this.fallbackRoute,
    this.color,
  });

  void _defaultBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else if (fallbackRoute != null) {
      context.go(fallbackRoute!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    final iconColor = color ?? eco.textPrimary;

    return Semantics(
      button: true,
      label: 'Back',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed ?? () => _defaultBack(context),
          child: Ink(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: eco.outline),
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }
}
