import 'package:flutter/material.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/utils/motion.dart';

/// Hand-rolled skeleton/shimmer system (no package): a few fixed shapes in
/// theme tokens with a slow highlight sweep. Under reduced motion the
/// shapes render as a static tint.
///
/// Usage: compose [SkeletonBox]/[SkeletonLine]/[SkeletonCard] shapes and
/// wrap the group in one [EcoSkeleton] to animate them together.
class EcoSkeleton extends StatefulWidget {
  final Widget child;

  const EcoSkeleton({super.key, required this.child});

  @override
  State<EcoSkeleton> createState() => _EcoSkeletonState();
}

class _EcoSkeletonState extends State<EcoSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reducedMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reducedMotion(context)) return widget.child;

    final highlight = Colors.white.withValues(
      alpha: context.isDarkMode ? 0.06 : 0.45,
    );

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Band sweeps left→right across the group's bounds each cycle.
        final t = _controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Colors.transparent, highlight, Colors.transparent],
            stops: [
              (t * 1.6 - 0.6).clamp(0.0, 1.0),
              (t * 1.6 - 0.3).clamp(0.0, 1.0),
              (t * 1.6).clamp(0.0, 1.0),
            ],
          ).createShader(bounds),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// A skeleton rectangle in the theme's outline tone (reads correctly on
/// both light and dark surfaces).
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = EcoTokens.rChip,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.eco.outline,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A text-line-shaped skeleton.
class SkeletonLine extends StatelessWidget {
  final double? width;

  const SkeletonLine({super.key, this.width});

  @override
  Widget build(BuildContext context) {
    return SkeletonBox(width: width, height: 12, radius: 6);
  }
}

/// A card-shaped placeholder: surface + outline like a real card, with a
/// title line and a content block inside.
class SkeletonCard extends StatelessWidget {
  final double height;
  final double radius;

  const SkeletonCard({
    super.key,
    required this.height,
    this.radius = EcoTokens.rCard,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      padding: const EdgeInsets.all(EcoTokens.s16),
      decoration: BoxDecoration(
        color: context.eco.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: context.eco.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonLine(width: 120),
          const SizedBox(height: EcoTokens.s12),
          Expanded(
            child: SkeletonBox(
              width: double.infinity,
              height: double.infinity,
              radius: EcoTokens.rChip,
            ),
          ),
        ],
      ),
    );
  }
}
