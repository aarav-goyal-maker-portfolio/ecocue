import 'package:flutter/material.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/utils/motion.dart';

/// Press micro-interaction: the child tilts toward the touch point with a
/// slight scale-down, springing back on release. Uses a [Listener] so it
/// never competes with the child's own tap handlers in the gesture arena.
/// Under reduced motion it degrades to a subtle opacity press state.
class PressableTilt extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const PressableTilt({super.key, required this.child, this.enabled = true});

  @override
  State<PressableTilt> createState() => _PressableTiltState();
}

class _PressableTiltState extends State<PressableTilt>
    with SingleTickerProviderStateMixin {
  static const double _maxTiltRadians = 0.02;
  static const double _pressScale = 0.015;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: EcoTokens.pressIn,
    reverseDuration: EcoTokens.pressOut,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
    // Slight overshoot on release for the springy feel.
    reverseCurve: Curves.easeOutBack,
  );

  Offset _tilt = Offset.zero;
  bool _pressed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDown(PointerDownEvent event) {
    if (!widget.enabled) return;
    setState(() => _pressed = true);
    if (reducedMotion(context)) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final center = box.size.center(Offset.zero);
    final local = box.globalToLocal(event.position);
    _tilt = Offset(
      ((local.dy - center.dy) / center.dy).clamp(-1.0, 1.0) * -_maxTiltRadians,
      ((local.dx - center.dx) / center.dx).clamp(-1.0, 1.0) * _maxTiltRadians,
    );
    _controller.forward();
  }

  void _onRelease() {
    if (!mounted) return;
    setState(() => _pressed = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    final Widget body = reducedMotion(context)
        ? Opacity(opacity: _pressed ? 0.92 : 1.0, child: widget.child)
        : AnimatedBuilder(
            animation: _t,
            builder: (context, child) {
              final v = _t.value;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0015)
                  ..rotateX(_tilt.dx * v)
                  ..rotateY(_tilt.dy * v)
                  ..scaleByDouble(1.0 - _pressScale * v,
                      1.0 - _pressScale * v, 1.0, 1.0),
                child: child,
              );
            },
            child: widget.child,
          );

    return Listener(
      onPointerDown: _onDown,
      onPointerUp: (_) => _onRelease(),
      onPointerCancel: (_) => _onRelease(),
      child: body,
    );
  }
}
