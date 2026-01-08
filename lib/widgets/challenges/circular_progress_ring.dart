import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Animated circular progress ring with gradient stroke and optional milestones
class CircularProgressRing extends StatefulWidget {
  /// Progress value from 0.0 to 1.0
  final double progress;

  /// Size of the ring (width and height)
  final double size;

  /// Primary color for the progress arc
  final Color color;

  /// Optional secondary color for gradient effect
  final Color? gradientEndColor;

  /// Background ring color
  final Color? backgroundColor;

  /// Stroke width of the ring
  final double strokeWidth;

  /// Widget to display in the center (e.g., percentage, icon)
  final Widget? center;

  /// Whether to animate progress changes
  final bool animate;

  /// Animation duration
  final Duration animationDuration;

  /// Optional milestone positions (0.0 to 1.0) to show dots on the ring
  final List<double>? milestones;

  /// Color for completed milestones
  final Color? milestoneColor;

  /// Whether to show glow effect
  final bool showGlow;

  const CircularProgressRing({
    super.key,
    required this.progress,
    this.size = 120,
    required this.color,
    this.gradientEndColor,
    this.backgroundColor,
    this.strokeWidth = 10,
    this.center,
    this.animate = true,
    this.animationDuration = const Duration(milliseconds: 800),
    this.milestones,
    this.milestoneColor,
    this.showGlow = true,
  });

  @override
  State<CircularProgressRing> createState() => _CircularProgressRingState();
}

class _CircularProgressRingState extends State<CircularProgressRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progressAnimation;
  double _previousProgress = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );

    _setupAnimation();

    if (widget.animate) {
      _controller.forward();
    }
  }

  void _setupAnimation() {
    _progressAnimation = Tween<double>(
      begin: _previousProgress,
      end: widget.progress,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));
  }

  @override
  void didUpdateWidget(CircularProgressRing oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.progress != widget.progress) {
      _previousProgress = oldWidget.progress;
      _setupAnimation();
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = widget.backgroundColor ??
        (isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.08));

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _progressAnimation,
        builder: (context, child) {
          final currentProgress = widget.animate
              ? _progressAnimation.value
              : widget.progress;

          return Stack(
            alignment: Alignment.center,
            children: [
              // Glow effect
              if (widget.showGlow && currentProgress > 0)
                CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _GlowPainter(
                    progress: currentProgress,
                    color: widget.color,
                    strokeWidth: widget.strokeWidth,
                  ),
                ),

              // Background ring
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _RingPainter(
                  progress: 1.0,
                  color: bgColor,
                  strokeWidth: widget.strokeWidth,
                  isBackground: true,
                ),
              ),

              // Progress ring
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _RingPainter(
                  progress: currentProgress,
                  color: widget.color,
                  gradientEndColor: widget.gradientEndColor,
                  strokeWidth: widget.strokeWidth,
                  isBackground: false,
                ),
              ),

              // Milestone dots
              if (widget.milestones != null)
                ...widget.milestones!.map((milestone) {
                  final isCompleted = currentProgress >= milestone;
                  return _MilestoneDot(
                    position: milestone,
                    size: widget.size,
                    strokeWidth: widget.strokeWidth,
                    isCompleted: isCompleted,
                    color: isCompleted
                        ? (widget.milestoneColor ?? widget.color)
                        : bgColor,
                  );
                }),

              // Center content
              if (widget.center != null) widget.center!,
            ],
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color? gradientEndColor;
  final double strokeWidth;
  final bool isBackground;

  _RingPainter({
    required this.progress,
    required this.color,
    this.gradientEndColor,
    required this.strokeWidth,
    required this.isBackground,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final startAngle = -math.pi / 2; // Start from top
    final sweepAngle = 2 * math.pi * progress;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = isBackground ? StrokeCap.butt : StrokeCap.round;

    if (isBackground) {
      paint.color = color;
    } else if (gradientEndColor != null) {
      // Create gradient
      paint.shader = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + sweepAngle,
        colors: [color, gradientEndColor!],
        transform: GradientRotation(startAngle),
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    } else {
      paint.color = color;
    }

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class _GlowPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _GlowPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 8
      ..strokeCap = StrokeCap.round
      ..color = color.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _MilestoneDot extends StatelessWidget {
  final double position;
  final double size;
  final double strokeWidth;
  final bool isCompleted;
  final Color color;

  const _MilestoneDot({
    required this.position,
    required this.size,
    required this.strokeWidth,
    required this.isCompleted,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final radius = (size - strokeWidth) / 2;
    final angle = -math.pi / 2 + (2 * math.pi * position);
    final x = size / 2 + radius * math.cos(angle);
    final y = size / 2 + radius * math.sin(angle);

    return Positioned(
      left: x - 6,
      top: y - 6,
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white,
            width: 2,
          ),
          boxShadow: isCompleted
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.4),
                    blurRadius: 6,
                  ),
                ]
              : null,
        ),
        child: isCompleted
            ? const Icon(
                Icons.check,
                size: 8,
                color: Colors.white,
              )
            : null,
      ),
    );
  }
}
