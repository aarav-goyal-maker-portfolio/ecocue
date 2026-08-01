import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'package:ecohealth/utils/motion.dart';

/// A slow diagonal light band swept across the parent — the hero card's
/// "3D sheen". Sits in a `Positioned.fill` inside a clipped card. The band
/// crosses during the first ~35% of each cycle, then dwells. Renders
/// nothing (and stops its ticker) under reduced motion; the ticker also
/// pauses automatically when the route is hidden (TickerMode).
class SheenOverlay extends StatefulWidget {
  final Duration period;
  final double opacity;

  const SheenOverlay({
    super.key,
    this.period = const Duration(seconds: 7),
    this.opacity = 0.10,
  });

  @override
  State<SheenOverlay> createState() => _SheenOverlayState();
}

class _SheenOverlayState extends State<SheenOverlay>
    with SingleTickerProviderStateMixin {
  static const double _sweepFraction = 0.35;

  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.period);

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
    if (reducedMotion(context)) return const SizedBox.shrink();

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              if (_controller.value > _sweepFraction) {
                return const SizedBox.shrink();
              }
              final t = Curves.easeInOut
                  .transform((_controller.value / _sweepFraction).clamp(0.0, 1.0));
              return Transform.translate(
                offset: Offset(lerpDouble(-w, w, t)!, 0),
                child: Transform.rotate(
                  angle: -0.35,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: w * 0.45,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: widget.opacity),
                            Colors.white.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
