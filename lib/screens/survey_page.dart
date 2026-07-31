import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/onboarding_service.dart';
import 'package:ecohealth/services/guest_session_service.dart';
import 'package:ecohealth/widgets/bill_upload_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:math' as math;

// ============================================================================
// FLOATING LEAF PARTICLE
// ============================================================================
class _LeafParticle {
  double x;
  double y;
  double size;
  double speed;
  double wobbleOffset;
  double wobbleSpeed;
  double rotation;
  double rotationSpeed;
  double opacity;

  _LeafParticle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.wobbleOffset,
    required this.wobbleSpeed,
    required this.rotation,
    required this.rotationSpeed,
    required this.opacity,
  });

  factory _LeafParticle.random(
    math.Random random,
    double maxWidth,
    double maxHeight,
  ) {
    return _LeafParticle(
      x: random.nextDouble() * maxWidth,
      y: random.nextDouble() * maxHeight,
      size: 12 + random.nextDouble() * 16,
      speed: 15 + random.nextDouble() * 25,
      wobbleOffset: random.nextDouble() * math.pi * 2,
      wobbleSpeed: 0.5 + random.nextDouble() * 1.5,
      rotation: random.nextDouble() * math.pi * 2,
      rotationSpeed: 0.3 + random.nextDouble() * 0.8,
      opacity: 0.3 + random.nextDouble() * 0.5,
    );
  }
}

// ============================================================================
// NATURE BACKGROUND WITH FLOATING LEAVES
// ============================================================================
class _NatureBackground extends StatefulWidget {
  final bool isDarkMode;

  const _NatureBackground({required this.isDarkMode});

  @override
  State<_NatureBackground> createState() => _NatureBackgroundState();
}

class _NatureBackgroundState extends State<_NatureBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<_LeafParticle> _leaves = [];
  final math.Random _random = math.Random();
  double _gradientAngle = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    // Initialize leaves after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeLeaves();
    });
  }

  void _initializeLeaves() {
    final size = MediaQuery.of(context).size;
    _leaves.clear();
    for (int i = 0; i < 18; i++) {
      _leaves.add(_LeafParticle.random(_random, size.width, size.height));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        _gradientAngle = _controller.value * 2 * math.pi;

        return CustomPaint(
          painter: _NatureBackgroundPainter(
            leaves: _leaves,
            animationValue: _controller.value,
            gradientAngle: _gradientAngle,
            isDarkMode: widget.isDarkMode,
            random: _random,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

class _NatureBackgroundPainter extends CustomPainter {
  final List<_LeafParticle> leaves;
  final double animationValue;
  final double gradientAngle;
  final bool isDarkMode;
  final math.Random random;

  _NatureBackgroundPainter({
    required this.leaves,
    required this.animationValue,
    required this.gradientAngle,
    required this.isDarkMode,
    required this.random,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw animated gradient background
    final gradientCenter = Offset(
      size.width / 2 + math.cos(gradientAngle) * size.width * 0.3,
      size.height / 2 + math.sin(gradientAngle) * size.height * 0.2,
    );

    final gradient = RadialGradient(
      center: Alignment(
        (gradientCenter.dx / size.width) * 2 - 1,
        (gradientCenter.dy / size.height) * 2 - 1,
      ),
      radius: 1.5,
      colors:
          isDarkMode
              ? [
                const Color(0xFF0D2818),
                const Color(0xFF071510),
                const Color(0xFF000000),
              ]
              : [
                const Color(0xFF2E7D32).withOpacity(0.3),
                const Color(0xFF1B5E20).withOpacity(0.2),
                const Color(0xFF0D3D12).withOpacity(0.4),
              ],
    );

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()..shader = gradient.createShader(rect);
    canvas.drawRect(rect, paint);

    // Draw subtle tree silhouettes at bottom
    _drawTreeSilhouettes(canvas, size);

    // Draw floating leaves
    for (final leaf in leaves) {
      _drawLeaf(canvas, size, leaf);
    }
  }

  void _drawTreeSilhouettes(Canvas canvas, Size size) {
    final treePaint =
        Paint()
          ..color = (isDarkMode ? Colors.black : const Color(0xFF0D3D12))
              .withOpacity(0.3);

    // Draw several tree silhouettes at the bottom
    final treePositions = [0.1, 0.25, 0.45, 0.7, 0.85];
    final treeSizes = [0.15, 0.2, 0.25, 0.18, 0.22];

    for (int i = 0; i < treePositions.length; i++) {
      final x = size.width * treePositions[i];
      final treeHeight = size.height * treeSizes[i];
      final treeWidth = treeHeight * 0.6;

      // Simple triangle tree
      final path =
          Path()
            ..moveTo(x, size.height - treeHeight)
            ..lineTo(x - treeWidth / 2, size.height)
            ..lineTo(x + treeWidth / 2, size.height)
            ..close();

      canvas.drawPath(path, treePaint);
    }
  }

  void _drawLeaf(Canvas canvas, Size size, _LeafParticle leaf) {
    // Calculate current position with animation
    final time = animationValue * 10;
    final wobble = math.sin(time * leaf.wobbleSpeed + leaf.wobbleOffset) * 30;

    // Update Y position (falling)
    double currentY = (leaf.y + time * leaf.speed) % (size.height + 50);
    double currentX = leaf.x + wobble;

    // Wrap X position
    if (currentX < -20) currentX += size.width + 40;
    if (currentX > size.width + 20) currentX -= size.width + 40;

    final rotation = leaf.rotation + time * leaf.rotationSpeed;

    canvas.save();
    canvas.translate(currentX, currentY);
    canvas.rotate(rotation);

    // Draw leaf shape
    final leafPaint =
        Paint()
          ..color = Color(0xFF4CAF50).withOpacity(leaf.opacity * 0.7)
          ..style = PaintingStyle.fill;

    final leafPath =
        Path()
          ..moveTo(0, -leaf.size / 2)
          ..quadraticBezierTo(leaf.size / 3, -leaf.size / 4, leaf.size / 4, 0)
          ..quadraticBezierTo(leaf.size / 3, leaf.size / 4, 0, leaf.size / 2)
          ..quadraticBezierTo(-leaf.size / 3, leaf.size / 4, -leaf.size / 4, 0)
          ..quadraticBezierTo(
            -leaf.size / 3,
            -leaf.size / 4,
            0,
            -leaf.size / 2,
          );

    canvas.drawPath(leafPath, leafPaint);

    // Draw leaf vein
    final veinPaint =
        Paint()
          ..color = Color(0xFF2E7D32).withOpacity(leaf.opacity * 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1;

    canvas.drawLine(
      Offset(0, -leaf.size / 2),
      Offset(0, leaf.size / 2),
      veinPaint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NatureBackgroundPainter oldDelegate) => true;
}

// ============================================================================
// MODERN STEPPER WIDGET
// ============================================================================
class _ModernStepper extends StatefulWidget {
  final int value;
  final int min;
  final int max;
  final Function(int) onChanged;
  final String? label;
  final IconData? icon;
  final Color accentColor;

  const _ModernStepper({
    required this.value,
    this.min = 0,
    this.max = 99,
    required this.onChanged,
    this.label,
    this.icon,
    required this.accentColor,
  });

  @override
  State<_ModernStepper> createState() => _ModernStepperState();
}

class _ModernStepperState extends State<_ModernStepper>
    with SingleTickerProviderStateMixin {
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;
  bool _isIncrementing = false;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _bounceAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  void _increment() {
    if (widget.value < widget.max) {
      HapticFeedback.lightImpact();
      _isIncrementing = true;
      _bounceController.forward().then((_) => _bounceController.reverse());
      widget.onChanged(widget.value + 1);
    }
  }

  void _decrement() {
    if (widget.value > widget.min) {
      HapticFeedback.lightImpact();
      _isIncrementing = false;
      _bounceController.forward().then((_) => _bounceController.reverse());
      widget.onChanged(widget.value - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool hasValue = widget.value > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color:
            isDark
                ? Colors.white.withOpacity(0.05)
                : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              hasValue
                  ? widget.accentColor.withOpacity(0.6)
                  : (isDark
                      ? Colors.white.withOpacity(0.1)
                      : Colors.grey.withOpacity(0.3)),
          width: hasValue ? 2 : 1,
        ),
        boxShadow:
            hasValue
                ? [
                  BoxShadow(
                    color: widget.accentColor.withOpacity(0.2),
                    blurRadius: 8,
                    spreadRadius: 0,
                  ),
                ]
                : null,
      ),
      child: Row(
        children: [
          // Label
          if (widget.icon != null) ...[
            Icon(
              widget.icon,
              color:
                  hasValue
                      ? widget.accentColor
                      : (isDark ? Colors.white70 : Colors.grey[600]),
              size: 20,
            ),
            const SizedBox(width: 8),
          ],
          if (widget.label != null)
            Expanded(
              child: Text(
                widget.label!,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

          // Stepper controls
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Decrement button
              GestureDetector(
                onTap: _decrement,
                onLongPressStart: (_) {
                  _startContinuousDecrement();
                },
                onLongPressEnd: (_) {
                  _stopContinuousChange();
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color:
                        widget.value > widget.min
                            ? widget.accentColor.withOpacity(0.15)
                            : (isDark
                                ? Colors.white.withOpacity(0.05)
                                : Colors.grey.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.remove,
                    color:
                        widget.value > widget.min
                            ? widget.accentColor
                            : (isDark ? Colors.white38 : Colors.grey),
                    size: 20,
                  ),
                ),
              ),

              // Value display
              const SizedBox(width: 12),
              AnimatedBuilder(
                animation: _bounceAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _bounceAnimation.value,
                    child: Container(
                      width: 44,
                      alignment: Alignment.center,
                      child: Text(
                        '${widget.value}',
                        style: TextStyle(
                          color:
                              hasValue
                                  ? widget.accentColor
                                  : (isDark ? Colors.white : Colors.black87),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),

              // Increment button
              GestureDetector(
                onTap: _increment,
                onLongPressStart: (_) {
                  _startContinuousIncrement();
                },
                onLongPressEnd: (_) {
                  _stopContinuousChange();
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color:
                        widget.value < widget.max
                            ? widget.accentColor.withOpacity(0.15)
                            : (isDark
                                ? Colors.white.withOpacity(0.05)
                                : Colors.grey.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.add,
                    color:
                        widget.value < widget.max
                            ? widget.accentColor
                            : (isDark ? Colors.white38 : Colors.grey),
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool _isContinuouslyChanging = false;

  void _startContinuousIncrement() async {
    _isContinuouslyChanging = true;
    while (_isContinuouslyChanging && widget.value < widget.max) {
      await Future.delayed(const Duration(milliseconds: 100));
      if (_isContinuouslyChanging && mounted) {
        _increment();
      }
    }
  }

  void _startContinuousDecrement() async {
    _isContinuouslyChanging = true;
    while (_isContinuouslyChanging && widget.value > widget.min) {
      await Future.delayed(const Duration(milliseconds: 100));
      if (_isContinuouslyChanging && mounted) {
        _decrement();
      }
    }
  }

  void _stopContinuousChange() {
    _isContinuouslyChanging = false;
  }
}

// ============================================================================
// CIRCULAR GAUGE FOR SLIDERS
// ============================================================================
class _CircularGauge extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final String unit;
  final Color accentColor;
  final Function(double) onChanged;

  const _CircularGauge({
    required this.value,
    required this.min,
    required this.max,
    required this.unit,
    required this.accentColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final percentage = (value - min) / (max - min);

    return Column(
      children: [
        // Arc gauge display
        SizedBox(
          height: 180,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Background arc
              CustomPaint(
                size: const Size(200, 120),
                painter: _ArcGaugePainter(
                  percentage: percentage,
                  accentColor: accentColor,
                  isDark: isDark,
                ),
              ),
              // Value display
              Positioned(
                top: 50,
                child: Column(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: value, end: value),
                      duration: const Duration(milliseconds: 200),
                      builder: (context, animatedValue, child) {
                        return Text(
                          '${animatedValue.toInt()}',
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                    Text(
                      unit,
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Slider control
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              SliderTheme(
                data: SliderThemeData(
                  activeTrackColor: accentColor,
                  inactiveTrackColor:
                      isDark
                          ? Colors.white.withOpacity(0.1)
                          : Colors.grey.withOpacity(0.3),
                  thumbColor: accentColor,
                  overlayColor: accentColor.withOpacity(0.2),
                  trackHeight: 8,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 14,
                    elevation: 4,
                  ),
                ),
                child: Slider(
                  value: value,
                  min: min,
                  max: max,
                  onChanged: (newValue) {
                    HapticFeedback.selectionClick();
                    onChanged(newValue);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${min.toInt()}$unit',
                      style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.grey[600],
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${max.toInt()}$unit',
                      style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.grey[600],
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ArcGaugePainter extends CustomPainter {
  final double percentage;
  final Color accentColor;
  final bool isDark;

  _ArcGaugePainter({
    required this.percentage,
    required this.accentColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = size.width / 2 - 20;

    // Background arc
    final bgPaint =
        Paint()
          ..color =
              isDark
                  ? Colors.white.withOpacity(0.1)
                  : Colors.grey.withOpacity(0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi,
      false,
      bgPaint,
    );

    // Active arc with gradient
    final gradientPaint =
        Paint()
          ..shader = SweepGradient(
            center: Alignment.center,
            startAngle: math.pi,
            endAngle: math.pi * 2,
            colors: [accentColor.withOpacity(0.5), accentColor],
          ).createShader(Rect.fromCircle(center: center, radius: radius))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi * percentage,
      false,
      gradientPaint,
    );

    // Glow effect
    final glowPaint =
        Paint()
          ..color = accentColor.withOpacity(0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 24
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi * percentage,
      false,
      glowPaint,
    );

    // Draw tick marks
    final tickPaint =
        Paint()
          ..color = isDark ? Colors.white38 : Colors.grey
          ..strokeWidth = 2;

    for (int i = 0; i <= 10; i++) {
      final angle = math.pi + (math.pi * i / 10);
      final innerRadius = radius - 24;
      final outerRadius = radius + 24;

      final start = Offset(
        center.dx + innerRadius * math.cos(angle),
        center.dy + innerRadius * math.sin(angle),
      );
      final end = Offset(
        center.dx + outerRadius * math.cos(angle),
        center.dy + outerRadius * math.sin(angle),
      );

      canvas.drawLine(start, end, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ArcGaugePainter oldDelegate) =>
      percentage != oldDelegate.percentage;
}

// ============================================================================
// MODERN SELECTION CARD
// ============================================================================
class _SelectionCard extends StatefulWidget {
  final bool isSelected;
  final String label;
  final VoidCallback onTap;
  final Color accentColor;

  const _SelectionCard({
    required this.isSelected,
    required this.label,
    required this.onTap,
    required this.accentColor,
  });

  @override
  State<_SelectionCard> createState() => _SelectionCardState();
}

class _SelectionCardState extends State<_SelectionCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color:
                    widget.isSelected
                        ? widget.accentColor.withOpacity(0.1)
                        : (isDark
                            ? Colors.white.withOpacity(0.05)
                            : Colors.white.withOpacity(0.9)),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color:
                      widget.isSelected
                          ? widget.accentColor
                          : (isDark
                              ? Colors.white.withOpacity(0.15)
                              : Colors.grey.withOpacity(0.3)),
                  width: widget.isSelected ? 2 : 1,
                ),
                boxShadow:
                    widget.isSelected
                        ? [
                          BoxShadow(
                            color: widget.accentColor.withOpacity(0.25),
                            blurRadius: 12,
                            spreadRadius: 0,
                          ),
                        ]
                        : null,
              ),
              child: Row(
                children: [
                  // Radio indicator
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            widget.isSelected
                                ? widget.accentColor
                                : (isDark ? Colors.white38 : Colors.grey),
                        width: 2,
                      ),
                    ),
                    child:
                        widget.isSelected
                            ? Center(
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: widget.accentColor,
                                ),
                              ),
                            )
                            : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      widget.label,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                        fontSize: 16,
                        fontWeight:
                            widget.isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================================
// OTHER OPTION CARD WITH INPUT
// ============================================================================
class _OtherOptionCard extends StatefulWidget {
  final bool isSelected;
  final String label;
  final String placeholder;
  final int? value;
  final VoidCallback onTap;
  final Function(int) onValueChanged;
  final Color accentColor;
  final int min;
  final int max;

  const _OtherOptionCard({
    required this.isSelected,
    required this.label,
    required this.placeholder,
    this.value,
    required this.onTap,
    required this.onValueChanged,
    required this.accentColor,
    this.min = 1,
    this.max = 1000,
  });

  @override
  State<_OtherOptionCard> createState() => _OtherOptionCardState();
}

class _OtherOptionCardState extends State<_OtherOptionCard> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value?.toString() ?? '');
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(_OtherOptionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && !_focusNode.hasFocus) {
      _controller.text = widget.value?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    final parsed = int.tryParse(_controller.text);
    if (parsed != null && parsed > 0) {
      final clamped = parsed.clamp(widget.min, widget.max);
      if (clamped != parsed) {
        _controller.text = clamped.toString();
      }
      widget.onValueChanged(clamped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap();
        // Focus the input when tapping the card
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _focusNode.requestFocus();
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color:
              widget.isSelected
                  ? widget.accentColor.withOpacity(0.1)
                  : (isDark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.white.withOpacity(0.9)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color:
                widget.isSelected
                    ? widget.accentColor
                    : (isDark
                        ? Colors.white.withOpacity(0.15)
                        : Colors.grey.withOpacity(0.3)),
            width: widget.isSelected ? 2 : 1,
          ),
          boxShadow:
              widget.isSelected
                  ? [
                    BoxShadow(
                      color: widget.accentColor.withOpacity(0.25),
                      blurRadius: 12,
                      spreadRadius: 0,
                    ),
                  ]
                  : null,
        ),
        child: Row(
          children: [
            // Radio indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                      widget.isSelected
                          ? widget.accentColor
                          : (isDark ? Colors.white38 : Colors.grey),
                  width: 2,
                ),
              ),
              child:
                  widget.isSelected
                      ? Center(
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.accentColor,
                          ),
                        ),
                      )
                      : null,
            ),
            const SizedBox(width: 16),
            // Inline input - just the number and km, no box
            Expanded(
              child: Row(
                children: [
                  // Number input with underline only - no background
                  Container(
                    width: 80,
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      border: Border(
                        bottom: BorderSide(
                          color:
                              widget.isSelected
                                  ? widget.accentColor
                                  : (isDark
                                      ? Colors.white30
                                      : Colors.grey.shade400),
                          width: widget.isSelected ? 2 : 1,
                        ),
                      ),
                    ),
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color:
                            widget.isSelected
                                ? widget.accentColor
                                : (isDark ? Colors.white : Colors.black87),
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: const InputDecoration(
                        hintText: '51',
                        hintStyle: TextStyle(
                          color: Colors.grey,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                        // Override all theme borders to have NO visible box
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                        isDense: true,
                      ),
                      onChanged: (value) {
                        final parsed = int.tryParse(value);
                        if (parsed != null && parsed > 0) {
                          final clamped = parsed.clamp(widget.min, widget.max);
                          widget.onValueChanged(clamped);
                        }
                      },
                      onSubmitted: (_) => _handleSubmit(),
                      onTapOutside: (_) {
                        _handleSubmit();
                        _focusNode.unfocus();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'km',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.black54,
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// MODERN CHIP SELECTION
// ============================================================================
class _SelectionChip extends StatelessWidget {
  final bool isSelected;
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final Color accentColor;

  const _SelectionChip({
    required this.isSelected,
    required this.label,
    this.icon,
    required this.onTap,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? accentColor.withOpacity(0.15)
                  : (isDark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.white.withOpacity(0.9)),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color:
                isSelected
                    ? accentColor
                    : (isDark
                        ? Colors.white.withOpacity(0.15)
                        : Colors.grey.withOpacity(0.3)),
            width: isSelected ? 2 : 1,
          ),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: accentColor.withOpacity(0.2),
                      blurRadius: 8,
                      spreadRadius: 0,
                    ),
                  ]
                  : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 18,
                color:
                    isSelected
                        ? accentColor
                        : (isDark ? Colors.white70 : Colors.grey[700]),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(
                color:
                    isSelected
                        ? accentColor
                        : (isDark ? Colors.white : Colors.black87),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// kWh COUNTER - Clean tap-to-edit with quick select buttons
// ============================================================================
class _KwhCounter extends StatefulWidget {
  final int value;
  final int min;
  final int max;
  final Function(int) onChanged;
  final Color accentColor;

  const _KwhCounter({
    required this.value,
    this.min = 0,
    this.max = 9999,
    required this.onChanged,
    required this.accentColor,
  });

  @override
  State<_KwhCounter> createState() => _KwhCounterState();
}

class _KwhCounterState extends State<_KwhCounter> {
  late TextEditingController _textController;
  late FocusNode _focusNode;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.value.toString());
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(_KwhCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditing) {
      _textController.text = widget.value.toString();
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color:
            isDark
                ? Colors.white.withOpacity(0.05)
                : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color:
              widget.value > 0
                  ? widget.accentColor.withOpacity(0.5)
                  : (isDark
                      ? Colors.white.withOpacity(0.1)
                      : Colors.grey.withOpacity(0.3)),
          width: widget.value > 0 ? 2 : 1,
        ),
        boxShadow:
            widget.value > 0
                ? [
                  BoxShadow(
                    color: widget.accentColor.withOpacity(0.15),
                    blurRadius: 16,
                    spreadRadius: 0,
                  ),
                ]
                : null,
      ),
      child: Column(
        children: [
          // Icon
          Icon(Icons.bolt, size: 40, color: widget.accentColor),
          const SizedBox(height: 16),

          // Value display with inline editing
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (_isEditing) {
                    // Tap again to finish editing
                    final parsed =
                        int.tryParse(_textController.text) ?? widget.value;
                    final clamped = parsed.clamp(widget.min, widget.max);
                    widget.onChanged(clamped);
                    _focusNode.unfocus();
                    setState(() => _isEditing = false);
                  } else {
                    setState(() => _isEditing = true);
                    _textController.selection = TextSelection(
                      baseOffset: 0,
                      extentOffset: _textController.text.length,
                    );
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _focusNode.requestFocus();
                    });
                  }
                },
                child: IntrinsicWidth(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color:
                              _isEditing
                                  ? widget.accentColor
                                  : (isDark
                                      ? Colors.white30
                                      : Colors.grey.shade400),
                          width: _isEditing ? 2 : 1,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.only(bottom: 4),
                    child:
                        _isEditing
                            ? EditableText(
                              controller: _textController,
                              focusNode: _focusNode,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontSize: 52,
                                fontWeight: FontWeight.bold,
                              ),
                              cursorColor: widget.accentColor,
                              backgroundCursorColor: Colors.transparent,
                              onSubmitted: (value) {
                                final parsed =
                                    int.tryParse(value) ?? widget.value;
                                final clamped = parsed.clamp(
                                  widget.min,
                                  widget.max,
                                );
                                widget.onChanged(clamped);
                                setState(() => _isEditing = false);
                              },
                              onTapOutside: (_) {
                                final parsed =
                                    int.tryParse(_textController.text) ??
                                    widget.value;
                                final clamped = parsed.clamp(
                                  widget.min,
                                  widget.max,
                                );
                                widget.onChanged(clamped);
                                setState(() => _isEditing = false);
                              },
                            )
                            : Text(
                              '${widget.value}',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontSize: 52,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'kWh',
                style: TextStyle(
                  color: widget.accentColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Tap to edit hint
          Text(
            _isEditing
                ? 'Tap number again when finished'
                : 'Tap number to edit',
            style: TextStyle(
              color: isDark ? Colors.white38 : Colors.grey,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 24),

          // Quick select buttons
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children:
                [50, 100, 200, 500].map((value) {
                  final isSelected = widget.value == value;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      widget.onChanged(value);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? widget.accentColor.withOpacity(0.2)
                                : (isDark
                                    ? Colors.white.withOpacity(0.05)
                                    : Colors.grey.withOpacity(0.1)),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color:
                              isSelected
                                  ? widget.accentColor
                                  : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        '$value',
                        style: TextStyle(
                          color:
                              isSelected
                                  ? widget.accentColor
                                  : (isDark
                                      ? Colors.white70
                                      : Colors.grey[700]),
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// FUEL KWH COUNTER - Like kWh counter but with configurable icon (for coal, district heating)
// ============================================================================
class _FuelKwhCounter extends StatefulWidget {
  final int value;
  final int min;
  final int max;
  final Function(int) onChanged;
  final Color accentColor;
  final IconData icon;

  const _FuelKwhCounter({
    required this.value,
    this.min = 0,
    this.max = 9999,
    required this.onChanged,
    required this.accentColor,
    required this.icon,
  });

  @override
  State<_FuelKwhCounter> createState() => _FuelKwhCounterState();
}

class _FuelKwhCounterState extends State<_FuelKwhCounter> {
  late TextEditingController _textController;
  late FocusNode _focusNode;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.value.toString());
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(_FuelKwhCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditing) {
      _textController.text = widget.value.toString();
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color:
            isDark
                ? Colors.white.withOpacity(0.05)
                : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color:
              widget.value > 0
                  ? widget.accentColor.withOpacity(0.5)
                  : (isDark
                      ? Colors.white.withOpacity(0.1)
                      : Colors.grey.withOpacity(0.3)),
          width: widget.value > 0 ? 2 : 1,
        ),
        boxShadow:
            widget.value > 0
                ? [
                  BoxShadow(
                    color: widget.accentColor.withOpacity(0.15),
                    blurRadius: 16,
                    spreadRadius: 0,
                  ),
                ]
                : null,
      ),
      child: Column(
        children: [
          // Icon
          Icon(widget.icon, size: 40, color: widget.accentColor),
          const SizedBox(height: 16),

          // Value display with inline editing
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              if (_isEditing) {
                final parsed =
                    int.tryParse(_textController.text) ?? widget.value;
                final clamped = parsed.clamp(widget.min, widget.max);
                widget.onChanged(clamped);
                _focusNode.unfocus();
                setState(() => _isEditing = false);
              } else {
                setState(() => _isEditing = true);
                _textController.selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: _textController.text.length,
                );
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _focusNode.requestFocus();
                });
              }
            },
            child: IntrinsicWidth(
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color:
                          _isEditing
                              ? widget.accentColor
                              : (isDark
                                  ? Colors.white30
                                  : Colors.grey.shade400),
                      width: _isEditing ? 2 : 1,
                    ),
                  ),
                ),
                padding: const EdgeInsets.only(bottom: 4),
                child:
                    _isEditing
                        ? EditableText(
                          controller: _textController,
                          focusNode: _focusNode,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 52,
                            fontWeight: FontWeight.bold,
                          ),
                          cursorColor: widget.accentColor,
                          backgroundCursorColor: Colors.transparent,
                          onSubmitted: (value) {
                            final parsed = int.tryParse(value) ?? widget.value;
                            final clamped = parsed.clamp(
                              widget.min,
                              widget.max,
                            );
                            widget.onChanged(clamped);
                            setState(() => _isEditing = false);
                          },
                          onTapOutside: (_) {
                            final parsed =
                                int.tryParse(_textController.text) ??
                                widget.value;
                            final clamped = parsed.clamp(
                              widget.min,
                              widget.max,
                            );
                            widget.onChanged(clamped);
                            setState(() => _isEditing = false);
                          },
                        )
                        : Text(
                          widget.value.toString(),
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 52,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Tap to edit hint
          Text(
            _isEditing
                ? 'Tap number again when finished'
                : 'Tap number to edit',
            style: TextStyle(
              color: isDark ? Colors.white38 : Colors.grey,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 8),

          // kWh unit label
          Text(
            'kWh per month',
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.grey[600],
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 24),

          // Quick select buttons
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children:
                [50, 100, 200, 500].map((value) {
                  final isSelected = widget.value == value;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      widget.onChanged(value);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? widget.accentColor.withOpacity(0.2)
                                : (isDark
                                    ? Colors.white.withOpacity(0.05)
                                    : Colors.grey.withOpacity(0.1)),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color:
                              isSelected
                                  ? widget.accentColor
                                  : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        '$value',
                        style: TextStyle(
                          color:
                              isSelected
                                  ? widget.accentColor
                                  : (isDark
                                      ? Colors.white70
                                      : Colors.grey[700]),
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// UNIT INPUT COUNTER - Generic input with unit selection (water, gas, etc.)
// ============================================================================
class _UnitInputCounter extends StatefulWidget {
  final num value;
  final String unit;
  final List<dynamic> units;
  final int min;
  final int max;
  final Function(num value, String unit) onChanged;
  final Color accentColor;
  final IconData icon;

  const _UnitInputCounter({
    required this.value,
    required this.unit,
    required this.units,
    this.min = 0,
    this.max = 99999,
    required this.onChanged,
    required this.accentColor,
    this.icon = Icons.water_drop,
  });

  @override
  State<_UnitInputCounter> createState() => _UnitInputCounterState();
}

class _UnitInputCounterState extends State<_UnitInputCounter> {
  late TextEditingController _textController;
  late FocusNode _focusNode;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: _formatValue(widget.value));
    _focusNode = FocusNode();
  }

  String _formatValue(num value) {
    if (value == value.toInt()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }

  @override
  void didUpdateWidget(_UnitInputCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditing) {
      _textController.text = _formatValue(widget.value);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color:
            isDark
                ? Colors.white.withOpacity(0.05)
                : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color:
              widget.value > 0
                  ? widget.accentColor.withOpacity(0.5)
                  : (isDark
                      ? Colors.white.withOpacity(0.1)
                      : Colors.grey.withOpacity(0.3)),
          width: widget.value > 0 ? 2 : 1,
        ),
        boxShadow:
            widget.value > 0
                ? [
                  BoxShadow(
                    color: widget.accentColor.withOpacity(0.15),
                    blurRadius: 16,
                    spreadRadius: 0,
                  ),
                ]
                : null,
      ),
      child: Column(
        children: [
          // Icon
          Icon(widget.icon, size: 40, color: widget.accentColor),
          const SizedBox(height: 16),

          // Value display with inline editing
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              if (_isEditing) {
                // Tap again to finish editing
                final parsed =
                    double.tryParse(_textController.text) ??
                    widget.value.toDouble();
                final clamped = parsed.clamp(
                  widget.min.toDouble(),
                  widget.max.toDouble(),
                );
                widget.onChanged(clamped, widget.unit);
                _focusNode.unfocus();
                setState(() => _isEditing = false);
              } else {
                setState(() => _isEditing = true);
                _textController.selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: _textController.text.length,
                );
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _focusNode.requestFocus();
                });
              }
            },
            child: IntrinsicWidth(
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color:
                          _isEditing
                              ? widget.accentColor
                              : (isDark
                                  ? Colors.white30
                                  : Colors.grey.shade400),
                      width: _isEditing ? 2 : 1,
                    ),
                  ),
                ),
                padding: const EdgeInsets.only(bottom: 4),
                child:
                    _isEditing
                        ? EditableText(
                          controller: _textController,
                          focusNode: _focusNode,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 52,
                            fontWeight: FontWeight.bold,
                          ),
                          cursorColor: widget.accentColor,
                          backgroundCursorColor: Colors.transparent,
                          onSubmitted: (value) {
                            final parsed =
                                double.tryParse(value) ??
                                widget.value.toDouble();
                            final clamped = parsed.clamp(
                              widget.min.toDouble(),
                              widget.max.toDouble(),
                            );
                            widget.onChanged(clamped, widget.unit);
                            setState(() => _isEditing = false);
                          },
                          onTapOutside: (_) {
                            final parsed =
                                double.tryParse(_textController.text) ??
                                widget.value.toDouble();
                            final clamped = parsed.clamp(
                              widget.min.toDouble(),
                              widget.max.toDouble(),
                            );
                            widget.onChanged(clamped, widget.unit);
                            setState(() => _isEditing = false);
                          },
                        )
                        : Text(
                          _formatValue(widget.value),
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 52,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Tap to edit hint
          Text(
            _isEditing
                ? 'Tap number again when finished'
                : 'Tap number to edit',
            style: TextStyle(
              color: isDark ? Colors.white38 : Colors.grey,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 24),

          // Unit selector
          Text(
            'Select unit',
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.grey[600],
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children:
                widget.units.map((unit) {
                  final isSelected = widget.unit == unit['value'];
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      widget.onChanged(widget.value, unit['value']);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? widget.accentColor
                                : (isDark
                                    ? Colors.white.withOpacity(0.1)
                                    : Colors.grey.withOpacity(0.1)),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color:
                              isSelected
                                  ? widget.accentColor
                                  : (isDark
                                      ? Colors.white.withOpacity(0.2)
                                      : Colors.grey.withOpacity(0.3)),
                        ),
                      ),
                      child: Text(
                        unit['label'] ?? unit['value'],
                        style: TextStyle(
                          color:
                              isSelected
                                  ? Colors.white
                                  : (isDark ? Colors.white : Colors.black87),
                          fontSize: 14,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// SIMPLE NUMBER STEPPER - For household members, etc.
// ============================================================================
class _SimpleNumberStepper extends StatefulWidget {
  final int value;
  final int min;
  final int max;
  final String? label;
  final Function(int) onChanged;
  final Color accentColor;

  const _SimpleNumberStepper({
    required this.value,
    this.min = 0,
    this.max = 99,
    this.label,
    required this.onChanged,
    required this.accentColor,
  });

  @override
  State<_SimpleNumberStepper> createState() => _SimpleNumberStepperState();
}

class _SimpleNumberStepperState extends State<_SimpleNumberStepper> {
  late TextEditingController _textController;
  late FocusNode _focusNode;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.value.toString());
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(_SimpleNumberStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditing) {
      _textController.text = widget.value.toString();
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _increment() {
    if (widget.value < widget.max) {
      HapticFeedback.lightImpact();
      widget.onChanged(widget.value + 1);
    }
  }

  void _decrement() {
    if (widget.value > widget.min) {
      HapticFeedback.lightImpact();
      widget.onChanged(widget.value - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color:
            isDark
                ? Colors.white.withOpacity(0.05)
                : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color:
              widget.value > 0
                  ? widget.accentColor.withOpacity(0.5)
                  : (isDark
                      ? Colors.white.withOpacity(0.1)
                      : Colors.grey.withOpacity(0.3)),
          width: widget.value > 0 ? 2 : 1,
        ),
        boxShadow:
            widget.value > 0
                ? [
                  BoxShadow(
                    color: widget.accentColor.withOpacity(0.15),
                    blurRadius: 12,
                    spreadRadius: 0,
                  ),
                ]
                : null,
      ),
      child: Column(
        children: [
          if (widget.label != null) ...[
            Text(
              widget.label!,
              style: TextStyle(
                color: isDark ? Colors.white70 : Colors.grey[600],
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Stepper row with up/down arrows on sides
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Decrement button
              GestureDetector(
                onTap: _decrement,
                onLongPressStart: (_) => _startContinuousDecrement(),
                onLongPressEnd: (_) => _stopContinuous(),
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color:
                        widget.value > widget.min
                            ? widget.accentColor.withOpacity(0.15)
                            : (isDark
                                ? Colors.white.withOpacity(0.05)
                                : Colors.grey.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.remove_rounded,
                    color:
                        widget.value > widget.min
                            ? widget.accentColor
                            : (isDark ? Colors.white24 : Colors.grey),
                    size: 32,
                  ),
                ),
              ),

              // Value display (tap to edit)
              const SizedBox(width: 32),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (_isEditing) {
                    // Tap again to finish editing
                    final parsed =
                        int.tryParse(_textController.text) ?? widget.value;
                    final clamped = parsed.clamp(widget.min, widget.max);
                    widget.onChanged(clamped);
                    _focusNode.unfocus();
                    setState(() => _isEditing = false);
                  } else {
                    setState(() => _isEditing = true);
                    _textController.selection = TextSelection(
                      baseOffset: 0,
                      extentOffset: _textController.text.length,
                    );
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _focusNode.requestFocus();
                    });
                  }
                },
                child: Container(
                  constraints: const BoxConstraints(minWidth: 60),
                  alignment: Alignment.center,
                  child: IntrinsicWidth(
                    child:
                        _isEditing
                            ? EditableText(
                              controller: _textController,
                              focusNode: _focusNode,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color:
                                    widget.value > 0
                                        ? widget.accentColor
                                        : (isDark
                                            ? Colors.white
                                            : Colors.black87),
                                fontSize: 56,
                                fontWeight: FontWeight.bold,
                              ),
                              cursorColor: widget.accentColor,
                              backgroundCursorColor: Colors.transparent,
                              onSubmitted: (value) {
                                final parsed =
                                    int.tryParse(value) ?? widget.value;
                                final clamped = parsed.clamp(
                                  widget.min,
                                  widget.max,
                                );
                                widget.onChanged(clamped);
                                setState(() => _isEditing = false);
                              },
                              onTapOutside: (_) {
                                final parsed =
                                    int.tryParse(_textController.text) ??
                                    widget.value;
                                final clamped = parsed.clamp(
                                  widget.min,
                                  widget.max,
                                );
                                widget.onChanged(clamped);
                                setState(() => _isEditing = false);
                              },
                            )
                            : Text(
                              '${widget.value}',
                              style: TextStyle(
                                color:
                                    widget.value > 0
                                        ? widget.accentColor
                                        : (isDark
                                            ? Colors.white
                                            : Colors.black87),
                                fontSize: 56,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                  ),
                ),
              ),
              const SizedBox(width: 32),

              // Increment button
              GestureDetector(
                onTap: _increment,
                onLongPressStart: (_) => _startContinuousIncrement(),
                onLongPressEnd: (_) => _stopContinuous(),
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color:
                        widget.value < widget.max
                            ? widget.accentColor.withOpacity(0.15)
                            : (isDark
                                ? Colors.white.withOpacity(0.05)
                                : Colors.grey.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    color:
                        widget.value < widget.max
                            ? widget.accentColor
                            : (isDark ? Colors.white24 : Colors.grey),
                    size: 32,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Tap to edit hint
          Text(
            _isEditing
                ? 'Tap number again when finished'
                : 'Tap number to edit',
            style: TextStyle(
              color: isDark ? Colors.white38 : Colors.grey,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  bool _isContinuous = false;

  void _startContinuousIncrement() async {
    _isContinuous = true;
    while (_isContinuous && widget.value < widget.max && mounted) {
      await Future.delayed(const Duration(milliseconds: 100));
      if (_isContinuous && mounted) _increment();
    }
  }

  void _startContinuousDecrement() async {
    _isContinuous = true;
    while (_isContinuous && widget.value > widget.min && mounted) {
      await Future.delayed(const Duration(milliseconds: 100));
      if (_isContinuous && mounted) _decrement();
    }
  }

  void _stopContinuous() {
    _isContinuous = false;
  }
}

// ============================================================================
// SURVEY PAGE
// ============================================================================
class SurveyPage extends StatefulWidget {
  final bool forceReset;
  final bool isGuestMode;

  /// Phase 5 "refine later": reopen a completed quick survey, prefill the
  /// core answers from the stored profile, and jump to the detail questions.
  final bool refine;

  const SurveyPage(
      {super.key,
      this.forceReset = false,
      this.isGuestMode = false,
      this.refine = false});

  @override
  State<SurveyPage> createState() => _SurveyPageState();
}

class _SurveyPageState extends State<SurveyPage> with TickerProviderStateMixin {
  PageController _pageController = PageController();

  // Survey shortening (Phase 5): the required core. Everything else is
  // optional detail that smart defaults cover until the user refines it.
  static const Set<String> _coreQuestionIds = {
    'profile_1', // household size
    'electricity_1', // monthly kWh
    'transport_1', // primary mode
    'transport_2', // car fuel (conditional)
    'transport_3', // daily distance
    'transport_5', // occupancy (conditional)
    'transport_6', // mileage bracket (conditional)
    'diet_1', // diet
    'diet_2', // meals/day
  };

  bool _isCore(int index) =>
      _coreQuestionIds.contains(questions[index]['id']);

  /// True when [index] is the last visible core question (the next visible
  /// one is optional detail) — where the quick-finish offer appears.
  bool _isEndOfCore(int index) {
    if (questions.isEmpty || !_isCore(index)) return false;
    for (int i = index + 1; i < questions.length; i++) {
      if (!_shouldShowQuestion(i)) continue;
      return !_isCore(i);
    }
    return false;
  }
  int currentQuestionIndex = 0;
  List<dynamic> selectedAnswers = [];
  List<Map<String, dynamic>> questions = [];
  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;

  late AnimationController _animationController;

  // Progress tracking
  Map<String, dynamic>? progressData;
  bool hasExistingProgress = false;
  bool _surveyCompleted = false;

  // Intro screen state
  bool _showIntro = true;

  // Theme colors
  Color get accentColor {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
  }

  @override
  void initState() {
    super.initState();
    _initializeSurvey();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _animationController.forward();
      }
    });
  }

  Future<void> _initializeSurvey() async {
    await _checkProgress();
    await _fetchQuestions();
    await _restoreDraft();
  }

  // ---- Local draft persistence (U4) ----
  // The backend has no mid-survey state (answers only leave the device on the
  // final submit), so resume is client-side: answers + position are saved to
  // SharedPreferences per user and restored on entry.

  Future<String> _draftKey() async {
    if (widget.isGuestMode) return 'survey_draft_v2_guest';
    try {
      final token = await _getAccessToken();
      if (token != null) {
        final parts = token.split('.');
        if (parts.length == 3) {
          final payload = json.decode(
            utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
          ) as Map<String, dynamic>;
          final uid = payload['user_id'] ?? payload['sub'];
          if (uid is String && uid.isNotEmpty) return 'survey_draft_v2_$uid';
        }
      }
    } catch (_) {
      // Fall through to the shared key if the token can't be decoded.
    }
    return 'survey_draft_v2_unknown';
  }

  Future<void> _saveDraft() async {
    if (_surveyCompleted || questions.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        await _draftKey(),
        json.encode({
          'index': currentQuestionIndex,
          'answers': selectedAnswers,
          'savedAt': DateTime.now().toIso8601String(),
        }),
      );
    } catch (_) {
      // Draft saving must never interfere with taking the survey.
    }
  }

  Future<void> _clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(await _draftKey());
    } catch (_) {}
  }

  Future<void> _restoreDraft() async {
    if (widget.forceReset) {
      await _clearDraft();
      return;
    }
    if (questions.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(await _draftKey());
      if (raw == null) return;
      final draft = json.decode(raw) as Map<String, dynamic>;
      final answers = draft['answers'] as List<dynamic>?;
      // A draft from a different survey shape can't be trusted — discard it.
      if (answers == null || answers.length != questions.length) {
        await _clearDraft();
        return;
      }
      if (!mounted) return;
      setState(() {
        selectedAnswers = List<dynamic>.from(answers);
        currentQuestionIndex = ((draft['index'] as num?)?.toInt() ?? 0)
            .clamp(0, questions.length - 1);
        hasExistingProgress = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(currentQuestionIndex);
        }
      });
    } catch (_) {
      // A corrupt draft must never block the survey — start fresh.
      await _clearDraft();
    }
  }

  /// Refine mode (Phase 5): prefill the core answers from the stored
  /// profile and land on the first unanswered detail question, so
  /// "Complete your profile" never re-asks what the user already answered.
  Future<void> _prefillForRefine() async {
    try {
      final token = await _getAccessToken();
      if (token == null) return;
      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/api/onboarding/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      if (response.statusCode != 200 || !mounted) return;
      final profile = json.decode(response.body) as Map<String, dynamic>;

      int? optionIndexOf(Map<String, dynamic> question, dynamic value) {
        final options = question['options'] as List?;
        if (options == null || value == null) return null;
        for (int i = 0; i < options.length; i++) {
          if (options[i]['value'] == value) return i;
        }
        return null;
      }

      setState(() {
        for (int i = 0; i < questions.length; i++) {
          final q = questions[i];
          switch (q['id']) {
            case 'profile_1':
              final size = profile['profile']?['householdSize'];
              if (size is num) selectedAnswers[i] = size.toInt();
              break;
            case 'electricity_1':
              final kwh = profile['electricity']?['kwhMonth'];
              if (kwh is num && kwh > 0) selectedAnswers[i] = kwh.toInt();
              break;
            case 'transport_1':
              selectedAnswers[i] =
                  optionIndexOf(q, profile['transport']?['primaryMode']) ??
                      selectedAnswers[i];
              break;
            case 'transport_2':
              selectedAnswers[i] =
                  optionIndexOf(q, profile['transport']?['carFuelType']) ??
                      selectedAnswers[i];
              break;
            case 'transport_3':
              final range = profile['transport']?['distanceRange'];
              final rangeIndex = optionIndexOf(q, range);
              if (rangeIndex != null) {
                final kmPerDay =
                    (profile['transport']?['kmPerDay'] as num?)?.toInt();
                selectedAnswers[i] = {
                  'index': rangeIndex,
                  if (range == '51_plus' && kmPerDay != null)
                    'exactValue': kmPerDay,
                };
              }
              break;
            case 'transport_5':
              final occ = profile['transport']?['occupancy'];
              if (occ is num) selectedAnswers[i] = occ.toInt();
              break;
            case 'transport_6':
              selectedAnswers[i] =
                  optionIndexOf(q, profile['transport']?['mileageBracket']) ??
                      selectedAnswers[i];
              break;
            case 'diet_1':
              selectedAnswers[i] =
                  optionIndexOf(q, profile['diet']?['category']) ??
                      selectedAnswers[i];
              break;
            case 'diet_2':
              selectedAnswers[i] =
                  optionIndexOf(q, profile['diet']?['mealsPerDay']) ??
                      selectedAnswers[i];
              break;
          }
        }

        // Land on the first unanswered detail question.
        for (int i = 0; i < questions.length; i++) {
          if (!_coreQuestionIds.contains(questions[i]['id']) &&
              _shouldShowQuestion(i) &&
              selectedAnswers[i] == null) {
            currentQuestionIndex = i;
            break;
          }
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(currentQuestionIndex);
        }
      });
    } catch (_) {
      // Prefill is best-effort; the survey still works from scratch.
    }
  }

  Future<void> _checkProgress() async {
    try {
      String? accessToken = await _getAccessToken();
      if (accessToken == null) return;

      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/api/onboarding/progress'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          progressData = data;
          hasExistingProgress = data['completedQuestions'] > 0;

          if (data['isCompleted'] == true &&
              !widget.forceReset &&
              !widget.refine) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              context.go('/dashboard');
            });
            return;
          }

          // The server only knows completed-or-not (mid-survey answers never
          // leave the device) — real resume happens in _restoreDraft() from
          // the local draft. This block just applies the server's hint.
          if (data['nextQuestion'] != null) {
            currentQuestionIndex =
                ((data['nextQuestion'] as num).toInt() - 1).clamp(0, 9999);
          } else {
            currentQuestionIndex = 0;
          }
        });
      }
    } catch (e) {
      print('Error checking progress: $e');
    }
  }

  Future<void> _fetchQuestions() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      // In guest mode, we don't need auth token - questions endpoint is public
      Map<String, String> headers = {'Content-Type': 'application/json'};

      if (!widget.isGuestMode) {
        String? accessToken = await _getAccessToken();

        if (accessToken == null) {
          setState(() {
            errorMessage = 'Authentication required. Please log in again.';
            isLoading = false;
          });
          return;
        }
        headers['Authorization'] = 'Bearer $accessToken';
      }

      final response = await http.get(
        Uri.parse(
          '${ApiService.baseUrl}/api/onboarding/questions',
        ),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final questionsData = Map<String, dynamic>.from(data['questions'] as Map);

        List<Map<String, dynamic>> allQuestions = [];

        questionsData.forEach((category, categoryQuestions) {
          if (categoryQuestions is List) {
            for (var question in categoryQuestions) {
              Map<String, dynamic> processedQuestion = {
                'id': question['id'],
                'question': question['question'],
                'field': question['field'],
                'type': question['type'],
                'category': category,
              };

              if (question['options'] != null) {
                processedQuestion['options'] =
                    (question['options'] as List)
                        .map(
                          (option) => {
                            'value': option['value'],
                            'label': option['label'],
                            'icon': option['icon'],
                            if (option['hasInput'] != null)
                              'hasInput': option['hasInput'],
                            if (option['inputPlaceholder'] != null)
                              'inputPlaceholder': option['inputPlaceholder'],
                            if (option['minKm'] != null)
                              'minKm': option['minKm'],
                            if (option['maxKm'] != null)
                              'maxKm': option['maxKm'],
                            if (option['avgKm'] != null)
                              'avgKm': option['avgKm'],
                          },
                        )
                        .toList();
              }

              if (question['condition'] != null) {
                processedQuestion['condition'] = question['condition'];
              }

              if (question['defaultValue'] != null) {
                processedQuestion['defaultValue'] = question['defaultValue'];
              }

              if (question['type'] == 'slider') {
                processedQuestion['min'] = question['min'];
                processedQuestion['max'] = question['max'];
                processedQuestion['step'] = question['step'];
                processedQuestion['unit'] = question['unit'];
                if (question['description'] != null) {
                  processedQuestion['description'] = question['description'];
                }
              }

              if (question['type'] == 'number_input') {
                if (question['placeholder'] != null) {
                  processedQuestion['placeholder'] = question['placeholder'];
                }
                if (question['min'] != null) {
                  processedQuestion['min'] = question['min'];
                }
                if (question['max'] != null) {
                  processedQuestion['max'] = question['max'];
                }
              }

              if (question['type'] == 'multi_input') {
                if (question['categories'] != null) {
                  processedQuestion['categories'] = question['categories'];
                }
                if (question['classes'] != null) {
                  processedQuestion['classes'] = question['classes'];
                }
                if (question['description'] != null) {
                  processedQuestion['description'] = question['description'];
                }
              }

              // Handle device_matrix type (for lifestyle devices)
              if (question['type'] == 'device_matrix') {
                if (question['devices'] != null) {
                  processedQuestion['devices'] = question['devices'];
                }
                if (question['description'] != null) {
                  processedQuestion['description'] = question['description'];
                }
              }

              // Handle number_input_with_unit type (for water, gas, oil, etc.)
              if (question['type'] == 'number_input_with_unit') {
                if (question['units'] != null) {
                  processedQuestion['units'] = question['units'];
                }
                if (question['defaultUnit'] != null) {
                  processedQuestion['defaultUnit'] = question['defaultUnit'];
                }
                if (question['placeholder'] != null) {
                  processedQuestion['placeholder'] = question['placeholder'];
                }
                if (question['min'] != null) {
                  processedQuestion['min'] = question['min'];
                }
                if (question['max'] != null) {
                  processedQuestion['max'] = question['max'];
                }
                if (question['icon'] != null) {
                  processedQuestion['icon'] = question['icon'];
                }
              }

              // Handle kwh_input type (for coal, district heating)
              if (question['type'] == 'kwh_input') {
                if (question['placeholder'] != null) {
                  processedQuestion['placeholder'] = question['placeholder'];
                }
                if (question['min'] != null) {
                  processedQuestion['min'] = question['min'];
                }
                if (question['max'] != null) {
                  processedQuestion['max'] = question['max'];
                }
                if (question['icon'] != null) {
                  processedQuestion['icon'] = question['icon'];
                }
              }

              // Handle clothing_matrix type (for clothing items)
              if (question['type'] == 'clothing_matrix') {
                if (question['items'] != null) {
                  processedQuestion['items'] = question['items'];
                }
                if (question['description'] != null) {
                  processedQuestion['description'] = question['description'];
                }
              }

              allQuestions.add(processedQuestion);
            }
          }
        });

        // Core questions first (Phase 5): a quick setup answers ~8
        // questions; the rest is optional detail behind "refine later".
        // Stable partition, so conditional questions keep their dependency
        // order within each group.
        final orderedQuestions = [
          ...allQuestions.where((q) => _coreQuestionIds.contains(q['id'])),
          ...allQuestions.where((q) => !_coreQuestionIds.contains(q['id'])),
        ];

        setState(() {
          questions = orderedQuestions;
          // Initialize selectedAnswers with default values where specified
          selectedAnswers = List.generate(questions.length, (index) {
            final question = questions[index];
            if (question['defaultValue'] != null) {
              if (question['type'] == 'single_choice') {
                // For single_choice, find the index of the option with matching value
                final options = question['options'] as List?;
                if (options != null) {
                  for (int i = 0; i < options.length; i++) {
                    if (options[i]['value'] == question['defaultValue']) {
                      return i; // Return the option index
                    }
                  }
                }
              } else if (question['type'] == 'number_input') {
                // For number_input, use the default value directly
                return question['defaultValue'];
              }
            }
            return null;
          });
          // Restored progress may point past the end if the survey shrank
          // since the user's last visit — start over in that case.
          if (currentQuestionIndex >= questions.length) {
            currentQuestionIndex = 0;
          }
          isLoading = false;
        });

        if (hasExistingProgress && currentQuestionIndex > 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _pageController.animateToPage(
              currentQuestionIndex,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          });
        }

        if (widget.refine) {
          await _prefillForRefine();
        }
      } else if (response.statusCode == 401) {
        setState(() {
          errorMessage = 'Session expired. Please log in again.';
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage = 'Failed to load questions. Please try again.';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _submitSurvey({bool quick = false}) async {
    if (isSubmitting) return;

    setState(() {
      isSubmitting = true;
    });

    try {
      String? accessToken;
      if (!widget.isGuestMode) {
        accessToken = await _getAccessToken();
        if (accessToken == null) {
          _showError('Authentication required. Please log in again.');
          return;
        }
      }

      Map<String, dynamic> submissionData = {};

      for (int i = 0; i < questions.length; i++) {
        if (selectedAnswers[i] != null) {
          final question = questions[i];
          final field = question['field'];

          if (question['type'] == 'single_choice') {
            final selectedOption = question['options'][selectedAnswers[i]!];
            submissionData[field] = selectedOption['value'];
          } else if (question['type'] == 'single_choice_with_other') {
            // Handle single choice with "other" input option
            // Answer format: {'index': int, 'exactValue': int?}
            final answer = selectedAnswers[i] as Map;
            final index = answer['index'] as int;
            final exactValue = answer['exactValue'] as int?;
            final options = question['options'] as List;
            final selectedOption = options[index];

            // Store the selected option value (e.g., "0_5", "6_15", "51_plus")
            submissionData[field] = selectedOption['value'];

            // Calculate kmPerDay based on selection
            if (exactValue != null && exactValue > 0) {
              // User entered exact value
              submissionData['kmPerDay'] = exactValue;
            } else if (selectedOption['avgKm'] != null) {
              // Use average km from the selected range
              submissionData['kmPerDay'] = selectedOption['avgKm'];
            }
          } else if (question['type'] == 'slider') {
            submissionData[field] = selectedAnswers[i];
          } else if (question['type'] == 'number_input') {
            submissionData[field] = selectedAnswers[i];
          } else if (question['type'] == 'multi_select') {
            submissionData[field] = selectedAnswers[i];
          } else if (question['type'] == 'multi_input') {
            // Answer maps may be Map<dynamic, dynamic> (untyped literals or a
            // restored draft) — convert instead of casting.
            final rawMulti = selectedAnswers[i];
            final multiInputData =
                rawMulti is Map ? Map<String, dynamic>.from(rawMulti) : null;
            if (multiInputData != null) {
              // For flights, store as nested object instead of flattening
              if (field == 'flightsPerYear') {
                submissionData[field] = multiInputData;
              } else {
                multiInputData.forEach((key, value) {
                  if (value != null && value > 0) {
                    submissionData[key] = value;
                  }
                });
              }
            }
          } else if (question['type'] == 'device_matrix') {
            // Device matrix: {smartphone: {count: 1, replaceYears: 3}, laptop: {...}, tv: {...}}
            final rawDevice = selectedAnswers[i];
            final deviceData =
                rawDevice is Map ? Map<String, dynamic>.from(rawDevice) : null;
            if (deviceData != null) {
              submissionData[field] = deviceData;
            }
          } else if (question['type'] == 'number_input_with_unit') {
            // Number input with unit: {value: 10, unit: 'm3'}
            final rawUnit = selectedAnswers[i];
            final unitData =
                rawUnit is Map ? Map<String, dynamic>.from(rawUnit) : null;
            if (unitData != null) {
              submissionData[field] = unitData;
            }
          } else if (question['type'] == 'clothing_matrix') {
            // Clothing matrix: {tshirts: 2, jeans: 1, shoes: 0}
            final rawClothing = selectedAnswers[i];
            final clothingData =
                rawClothing is Map ? Map<String, dynamic>.from(rawClothing) : null;
            if (clothingData != null) {
              submissionData[field] = clothingData;
            }
          }
        }
      }

      // Survey shortening (Phase 5): quick completions are flagged so the
      // dashboard can offer "Complete your profile" until refined.
      submissionData['quickComplete'] = quick;

      // Different endpoints and headers for guest vs authenticated mode
      final String endpoint = widget.isGuestMode
          ? '${ApiService.baseUrl}/api/onboarding/calculate'
          : '${ApiService.baseUrl}/api/onboarding/submit';

      final Map<String, String> headers = {'Content-Type': 'application/json'};
      if (!widget.isGuestMode && accessToken != null) {
        headers['Authorization'] = 'Bearer $accessToken';
      }

      final response = await http.post(
        Uri.parse(endpoint),
        headers: headers,
        body: json.encode(submissionData),
      );

      if (response.statusCode == 200) {
        _surveyCompleted = true;
        await _clearDraft();
        final responseData = json.decode(response.body);
        final carbonData = responseData['carbonData'];
        final totalFootprint = carbonData['totalCarbonFootprint'];
        final breakdown = carbonData['breakdown'] ?? carbonData;

        if (widget.isGuestMode) {
          // Guest mode: save the FULL carbonData (incl. methodology-v2
          // verdict / countryComparison / annualEstimate — previously
          // discarded here before the results page ever saw them).
          await GuestSessionService.saveSurveyData(submissionData);
          await GuestSessionService.saveResults({
            if (carbonData is Map)
              ...Map<String, dynamic>.from(carbonData),
            'totalCarbonFootprint': totalFootprint,
            'breakdown': breakdown,
            'calculatedAt': DateTime.now().toIso8601String(),
          });

          if (mounted) {
            context.go('/guest-results');
          }
        } else {
          // Authenticated mode: Mark completed and navigate to results
          await OnboardingService.markCompleted();

          // Fetch user profile to get country
          String userCountry = 'India'; // Default
          try {
            final userProfile = await ApiService.getUserProfile();
            if (userProfile != null && userProfile['country'] != null) {
              userCountry = userProfile['country'];
            }
          } catch (e) {
            // Use default country if fetch fails
          }

          if (mounted) {
            context.go(
              '/carbon-footprint-result/${totalFootprint.toDouble()}',
              extra: {
                'electricity': breakdown['electricity'],
                'homeFuels': breakdown['homeFuels'],
                'transport': breakdown['transport'],
                'flights': breakdown['flights'],
                'food': breakdown['food'],
                'lifestyle': breakdown['lifestyle'],
                'country': userCountry,
                // Full server response: verdict, countryComparison,
                // annualEstimate, comparableDaily (methodology v2)
                'carbonData': carbonData,
              },
            );
          }
        }
      } else {
        final errorData = json.decode(response.body);
        _showError(errorData ?? 'Failed to submit survey');
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      setState(() {
        isSubmitting = false;
      });
    }
  }

  void _selectAnswer(dynamic value) {
    setState(() {
      selectedAnswers[currentQuestionIndex] = value;

      String changedField = questions[currentQuestionIndex]['field'];
      for (int i = currentQuestionIndex + 1; i < questions.length; i++) {
        final question = questions[i];
        if (question['condition'] != null &&
            question['condition']['field'] == changedField &&
            !_shouldShowQuestion(i)) {
          selectedAnswers[i] = null;
        }
      }
    });
    _saveDraft();
  }

  void _selectMultiAnswer(String value) {
    setState(() {
      List<String> currentSelection = List<String>.from(
        selectedAnswers[currentQuestionIndex] ?? [],
      );

      if (currentSelection.contains(value)) {
        currentSelection.remove(value);
      } else {
        currentSelection.add(value);
      }

      selectedAnswers[currentQuestionIndex] = currentSelection;
    });
    _saveDraft();
  }

  void _nextQuestion() {
    if (currentQuestionIndex < questions.length - 1) {
      setState(() {
        currentQuestionIndex++;

        while (currentQuestionIndex < questions.length - 1 &&
            !_shouldShowQuestion(currentQuestionIndex)) {
          selectedAnswers[currentQuestionIndex] = null;
          currentQuestionIndex++;
        }
      });

      _pageController.animateToPage(
        currentQuestionIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      _saveDraft();
    }
  }

  void _previousQuestion() {
    if (currentQuestionIndex > 0) {
      setState(() {
        currentQuestionIndex--;
        // Skip back over hidden questions
        while (currentQuestionIndex > 0 &&
            !_shouldShowQuestion(currentQuestionIndex)) {
          currentQuestionIndex--;
        }
      });
      _pageController.animateToPage(
        currentQuestionIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      _saveDraft();
    }
  }

  Future<String?> _getAccessToken() async {
    return await TokenManager.getValidAccessToken();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Calculate visible question position and total for progress display
  /// Returns (currentPosition, totalVisible) - 1-indexed for display
  (int, int) _getVisibleQuestionsProgress() {
    int visibleBefore = 0; // visible questions before current
    int totalVisible = 0; // total visible questions

    for (int i = 0; i < questions.length; i++) {
      if (_shouldShowQuestion(i)) {
        totalVisible++;
        if (i < currentQuestionIndex) {
          visibleBefore++;
        }
      }
    }

    // Current position is visible questions before + 1 (for current question)
    final currentPosition = visibleBefore + 1;
    return (currentPosition, totalVisible);
  }

  /// Check if current question is the last visible question
  bool _isLastVisibleQuestion() {
    // Check if there are any visible questions after the current one
    for (int i = currentQuestionIndex + 1; i < questions.length; i++) {
      if (_shouldShowQuestion(i)) {
        return false;
      }
    }
    return true;
  }

  bool _shouldShowQuestion(int questionIndex) {
    final question = questions[questionIndex];

    if (question['condition'] == null) return true;

    final condition = question['condition'];
    final conditionField = condition['field'];

    // Support for "contains" condition (for multi-select fields)
    if (condition['contains'] != null) {
      final targetValue = condition['contains'].toString();
      for (int i = 0; i < questions.length; i++) {
        if (questions[i]['field'] == conditionField) {
          final answer = selectedAnswers[i];
          if (answer is List) {
            return answer.contains(targetValue);
          }
          break;
        }
      }
      return false;
    }

    // Support for "values" condition (for single-choice fields)
    if (condition['values'] != null) {
      final conditionValues = List<String>.from(condition['values']);

      for (int i = 0; i < questions.length; i++) {
        if (questions[i]['field'] == conditionField) {
          final answer = selectedAnswers[i];
          if (answer != null) {
            String answerValue;
            if (questions[i]['type'] == 'single_choice') {
              answerValue = questions[i]['options'][answer]['value'].toString();
            } else {
              answerValue = answer.toString();
            }
            return conditionValues.contains(answerValue);
          }
          break;
        }
      }
    }

    // Support for "greaterThan" condition (for number_input fields)
    if (condition['greaterThan'] != null) {
      final threshold = (condition['greaterThan'] as num).toDouble();
      for (int i = 0; i < questions.length; i++) {
        if (questions[i]['field'] == conditionField) {
          final answer = selectedAnswers[i];
          if (answer != null && answer is num) {
            return answer > threshold;
          }
          break;
        }
      }
      return false;
    }

    return false;
  }

  bool _isCurrentQuestionAnswered() {
    if (questions.isEmpty ||
        currentQuestionIndex >= questions.length ||
        currentQuestionIndex < 0) {
      return false;
    }

    final answer = selectedAnswers[currentQuestionIndex];
    final question = questions[currentQuestionIndex];

    if (question['type'] == 'multi_input') {
      // Allow 0 flights - user can proceed without selecting any flights
      // The default of 0 for all flight types is a valid answer
      return true;
    }

    if (answer == null) return false;

    if (question['type'] == 'multi_select') {
      return (answer as List).isNotEmpty;
    }

    if (question['type'] == 'single_choice_with_other') {
      // Answer format: {'index': int, 'exactValue': int?}
      if (answer is Map) {
        final index = answer['index'];
        if (index == null) return false;

        // If this option has hasInput=true and user selected it, require exactValue
        final options = question['options'] as List;
        if (index >= 0 && index < options.length) {
          final selectedOption = options[index];
          if (selectedOption['hasInput'] == true) {
            final exactValue = answer['exactValue'];
            return exactValue != null && exactValue > 0;
          }
        }
        return true;
      }
      return false;
    }

    if (question['type'] == 'device_matrix') {
      // Answer format: {smartphone: {count: 1, replaceYears: 3}, ...}
      // Device matrix is always considered answered since defaults are set
      return true;
    }

    if (question['type'] == 'number_input_with_unit') {
      // Answer format: {value: 10, unit: 'm3'}
      // Consider answered if value is set (even 0 is valid for water)
      if (answer is Map) {
        return answer['value'] != null;
      }
      return false;
    }

    return true;
  }

  // ============================================================================
  // QUESTION WIDGETS
  // ============================================================================

  Widget _buildQuestionWidget(int questionIndex) {
    if (questions.isEmpty ||
        questionIndex >= questions.length ||
        questionIndex < 0) {
      return const Center(
        child: Text(
          'Question not available',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
      );
    }

    final question = questions[questionIndex];
    final questionType = question['type'];

    switch (questionType) {
      case 'single_choice':
        return _buildModernSingleChoice(question, questionIndex);
      case 'single_choice_with_other':
        return _buildSingleChoiceWithOther(question, questionIndex);
      case 'slider':
        return _buildModernSlider(question, questionIndex);
      case 'number_input':
        return _buildModernNumberInput(question, questionIndex);
      case 'multi_select':
        return _buildModernMultiSelect(question, questionIndex);
      case 'multi_input':
        return _buildModernMultiInput(question, questionIndex);
      case 'device_matrix':
        return _buildDeviceMatrix(question, questionIndex);
      case 'number_input_with_unit':
        return _buildNumberInputWithUnit(question, questionIndex);
      case 'kwh_input':
        return _buildKwhInput(question, questionIndex);
      case 'clothing_matrix':
        return _buildClothingMatrix(question, questionIndex);
      default:
        return _buildModernSingleChoice(question, questionIndex);
    }
  }

  Widget _buildModernSingleChoice(
    Map<String, dynamic> question,
    int questionIndex,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        // Question text
        Text(
              question['question'],
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 26,
                fontWeight: FontWeight.bold,
                height: 1.3,
              ),
            )
            .animate()
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.3, end: 0, duration: 300.ms),
        const SizedBox(height: 32),
        // Options
        Expanded(
          child: ListView.builder(
            itemCount: question['options'].length,
            itemBuilder: (context, optionIndex) {
              bool isSelected = selectedAnswers[questionIndex] == optionIndex;
              final option = question['options'][optionIndex];

              return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: _SelectionCard(
                      isSelected: isSelected,
                      label: option['label'],
                      onTap: () => _selectAnswer(optionIndex),
                      accentColor: accentColor,
                    ),
                  )
                  .animate()
                  .fadeIn(
                    duration: 250.ms,
                    delay: Duration(milliseconds: 100 + optionIndex * 50),
                  )
                  .slideX(
                    begin: 0.2,
                    end: 0,
                    duration: 250.ms,
                    delay: Duration(milliseconds: 100 + optionIndex * 50),
                  );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSingleChoiceWithOther(
    Map<String, dynamic> question,
    int questionIndex,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final options = question['options'] as List;

    // Get current answer - can be either an index or a Map with {index, exactValue}
    final currentAnswer = selectedAnswers[questionIndex];
    int? selectedIndex;
    int? exactValue;

    if (currentAnswer is int) {
      selectedIndex = currentAnswer;
    } else if (currentAnswer is Map) {
      selectedIndex = currentAnswer['index'] as int?;
      exactValue = currentAnswer['exactValue'] as int?;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
              question['question'],
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 26,
                fontWeight: FontWeight.bold,
                height: 1.3,
              ),
            )
            .animate()
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.3, end: 0, duration: 300.ms),
        const SizedBox(height: 32),
        Expanded(
          child: ListView.builder(
            itemCount: options.length,
            itemBuilder: (context, optionIndex) {
              final option = options[optionIndex];
              final bool isSelected = selectedIndex == optionIndex;
              final bool hasInput = option['hasInput'] == true;

              if (hasInput) {
                // This is the "other" option with input
                final minKm = (option['minKm'] as num?)?.toInt() ?? 1;
                final maxKm = (option['maxKm'] as num?)?.toInt() ?? 1000;
                return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: _OtherOptionCard(
                        isSelected: isSelected,
                        label: option['label'] ?? '51+ km',
                        placeholder: option['inputPlaceholder'] ?? 'Enter km',
                        value: exactValue,
                        accentColor: accentColor,
                        min: minKm,
                        max: maxKm,
                        onTap: () {
                          setState(() {
                            selectedAnswers[questionIndex] = {
                              'index': optionIndex,
                              'exactValue': exactValue ?? 51,
                            };
                          });
                        },
                        onValueChanged: (value) {
                          // Check if value fits in another range
                          int? matchingIndex;
                          for (int i = 0; i < options.length; i++) {
                            final opt = options[i];
                            final minKm = opt['minKm'] as num?;
                            final maxKm = opt['maxKm'] as num?;
                            if (minKm != null && maxKm != null) {
                              if (value >= minKm && value <= maxKm) {
                                matchingIndex = i;
                                break;
                              }
                            } else if (minKm != null) {
                              // This handles options with only minKm (like 51+)
                              // or options where maxKm might be very high
                              if (value >= minKm &&
                                  (maxKm == null || value <= maxKm)) {
                                matchingIndex = i;
                              }
                            }
                          }

                          setState(() {
                            if (matchingIndex != null &&
                                matchingIndex != optionIndex) {
                              // Value fits in a predefined range, select that option
                              selectedAnswers[questionIndex] = {
                                'index': matchingIndex,
                                'exactValue': value,
                              };
                            } else {
                              // Keep current selection with exact value
                              selectedAnswers[questionIndex] = {
                                'index': optionIndex,
                                'exactValue': value,
                              };
                            }
                          });
                        },
                      ),
                    )
                    .animate()
                    .fadeIn(
                      duration: 250.ms,
                      delay: Duration(milliseconds: 100 + optionIndex * 50),
                    )
                    .slideX(
                      begin: 0.2,
                      end: 0,
                      duration: 250.ms,
                      delay: Duration(milliseconds: 100 + optionIndex * 50),
                    );
              }

              // Regular option
              return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: _SelectionCard(
                      isSelected: isSelected,
                      label: option['label'],
                      onTap: () {
                        setState(() {
                          selectedAnswers[questionIndex] = {
                            'index': optionIndex,
                            'exactValue': null,
                          };
                        });
                      },
                      accentColor: accentColor,
                    ),
                  )
                  .animate()
                  .fadeIn(
                    duration: 250.ms,
                    delay: Duration(milliseconds: 100 + optionIndex * 50),
                  )
                  .slideX(
                    begin: 0.2,
                    end: 0,
                    duration: 250.ms,
                    delay: Duration(milliseconds: 100 + optionIndex * 50),
                  );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildModernSlider(Map<String, dynamic> question, int questionIndex) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double currentValue =
        (selectedAnswers[questionIndex] ?? question['min']).toDouble();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          // Question text
          Text(
                question['question'],
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              )
              .animate()
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.3, end: 0, duration: 300.ms),
          if (question['description'] != null) ...[
            const SizedBox(height: 12),
            Text(
              question['description'],
              style: TextStyle(
                color: isDark ? Colors.white60 : Colors.grey[600],
                fontSize: 15,
              ),
            ),
          ],
          const SizedBox(height: 40),
          // Circular gauge
          _CircularGauge(
                value: currentValue,
                min: question['min'].toDouble(),
                max: question['max'].toDouble(),
                unit: question['unit'] ?? '',
                accentColor: accentColor,
                onChanged: (value) {
                  setState(() {
                    selectedAnswers[questionIndex] = value.round();
                  });
                },
              )
              .animate()
              .fadeIn(duration: 400.ms, delay: 150.ms)
              .scale(
                begin: const Offset(0.9, 0.9),
                duration: 400.ms,
                delay: 150.ms,
              ),
        ],
      ),
    );
  }

  Widget _buildModernNumberInput(
    Map<String, dynamic> question,
    int questionIndex,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Determine if this is an electricity/kWh question or a simple number question
    final field = (question['field'] ?? '').toString().toLowerCase();
    final questionText = (question['question'] ?? '').toString().toLowerCase();
    final isElectricityQuestion =
        field.contains('electricity') ||
        field.contains('kwh') ||
        questionText.contains('electricity') ||
        questionText.contains('kwh');

    // Determine if this is a people count question (household size or car occupancy)
    // Note: Check for specific patterns to avoid false positives with "household electricity"
    final isPeopleCountQuestion =
        !isElectricityQuestion &&
        (field.contains('householdsize') ||
            field.contains('household_size') ||
            field.contains('occupancy') ||
            questionText.contains('how many people') ||
            questionText.contains('household members') ||
            questionText.contains('people in your household'));

    // Default to 1 for people count questions, 0 for others
    int currentValue =
        selectedAnswers[questionIndex] ?? (isPeopleCountQuestion ? 1 : 0);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          // Question text
          Text(
                question['question'],
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              )
              .animate()
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.3, end: 0, duration: 300.ms),
          const SizedBox(height: 40),
          // Use kWh counter for electricity, simple stepper for others (e.g. household)
          if (isElectricityQuestion) ...[
            _KwhCounter(
                  value: currentValue,
                  min: question['min'] ?? 0,
                  max: question['max'] ?? 9999,
                  accentColor: accentColor,
                  onChanged: (value) {
                    setState(() {
                      selectedAnswers[questionIndex] = value;
                    });
                  },
                )
                .animate()
                .fadeIn(duration: 400.ms, delay: 150.ms)
                .slideY(begin: 0.2, end: 0, duration: 400.ms, delay: 150.ms),
            const SizedBox(height: 24),
            // Upload bill button for electricity
            _buildUploadBillButton(
              context: context,
              isDark: isDark,
              billType: BillType.electricity,
              accentColor: accentColor,
              onValueExtracted: (value, _) {
                setState(() {
                  selectedAnswers[questionIndex] = value.toInt();
                });
              },
            ),
          ] else
            _SimpleNumberStepper(
                  value: currentValue,
                  min: isPeopleCountQuestion ? 1 : (question['min'] ?? 0),
                  max: question['max'] ?? 99,
                  accentColor: accentColor,
                  onChanged: (value) {
                    setState(() {
                      selectedAnswers[questionIndex] = value;
                    });
                  },
                )
                .animate()
                .fadeIn(duration: 400.ms, delay: 150.ms)
                .slideY(begin: 0.2, end: 0, duration: 400.ms, delay: 150.ms),
        ],
      ),
    );
  }

  Widget _buildModernMultiSelect(
    Map<String, dynamic> question,
    int questionIndex,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    List<String> currentSelection = List<String>.from(
      selectedAnswers[questionIndex] ?? [],
    );

    // Icon mapping for common transport options
    IconData _getIconForOption(String value) {
      final lowerValue = value.toLowerCase();
      if (lowerValue.contains('car')) return Icons.directions_car;
      if (lowerValue.contains('bus')) return Icons.directions_bus;
      if (lowerValue.contains('train') || lowerValue.contains('metro'))
        return Icons.train;
      if (lowerValue.contains('bike') || lowerValue.contains('cycle'))
        return Icons.pedal_bike;
      if (lowerValue.contains('walk')) return Icons.directions_walk;
      if (lowerValue.contains('scooter')) return Icons.electric_scooter;
      if (lowerValue.contains('plane') || lowerValue.contains('flight'))
        return Icons.flight;
      return Icons.check_circle_outline;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        // Question text
        Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question['question'],
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Select all that apply',
                  style: TextStyle(
                    color: isDark ? Colors.white60 : Colors.grey[600],
                    fontSize: 15,
                  ),
                ),
              ],
            )
            .animate()
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.3, end: 0, duration: 300.ms),
        const SizedBox(height: 32),
        // Chip options
        Expanded(
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: List.generate(question['options'].length, (
                optionIndex,
              ) {
                final option = question['options'][optionIndex];
                bool isSelected = currentSelection.contains(option['value']);

                return _SelectionChip(
                      isSelected: isSelected,
                      label: option['label'],
                      icon: _getIconForOption(option['value']),
                      onTap: () => _selectMultiAnswer(option['value']),
                      accentColor: accentColor,
                    )
                    .animate()
                    .fadeIn(
                      duration: 250.ms,
                      delay: Duration(milliseconds: 80 + optionIndex * 40),
                    )
                    .scale(
                      begin: const Offset(0.8, 0.8),
                      duration: 250.ms,
                      delay: Duration(milliseconds: 80 + optionIndex * 40),
                    );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModernMultiInput(
    Map<String, dynamic> question,
    int questionIndex,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (selectedAnswers[questionIndex] == null) {
      selectedAnswers[questionIndex] = <String, dynamic>{};
    }
    Map<String, dynamic> answerMap = Map<String, dynamic>.from(
      selectedAnswers[questionIndex] ?? {},
    );

    final categories = question['categories'] as List<dynamic>? ?? [];
    final classes = question['classes'] as List<dynamic>? ?? [];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          // Question text
          Text(
                question['question'],
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              )
              .animate()
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.3, end: 0, duration: 300.ms),
          if (question['description'] != null) ...[
            const SizedBox(height: 12),
            Text(
              question['description'],
              style: TextStyle(
                color: isDark ? Colors.white60 : Colors.grey[600],
                fontSize: 15,
              ),
            ),
          ],
          const SizedBox(height: 24),
          // Categories with steppers
          ...List.generate(categories.length, (catIdx) {
            final category = categories[catIdx];
            return Container(
              margin: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category header
                  Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.flight, color: accentColor, size: 22),
                            const SizedBox(width: 10),
                            Text(
                              category['name'] ?? 'Category ${catIdx + 1}',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                      .animate()
                      .fadeIn(
                        duration: 250.ms,
                        delay: Duration(milliseconds: 100 + catIdx * 100),
                      )
                      .slideX(
                        begin: 0.2,
                        end: 0,
                        duration: 250.ms,
                        delay: Duration(milliseconds: 100 + catIdx * 100),
                      ),
                  const SizedBox(height: 12),
                  // Class steppers
                  ...List.generate(classes.length, (classIdx) {
                    final flightClass = classes[classIdx];
                    final fieldKey =
                        '${category['field']}_${flightClass.toString().replaceAll(' ', '_')}';
                    final currentValue = answerMap[fieldKey] ?? 0;

                    return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: _ModernStepper(
                            value: currentValue,
                            min: 0,
                            max: 99,
                            label: flightClass.toString(),
                            accentColor: accentColor,
                            onChanged: (value) {
                              setState(() {
                                answerMap[fieldKey] = value;
                                selectedAnswers[questionIndex] =
                                    Map<String, dynamic>.from(answerMap);
                              });
                            },
                          ),
                        )
                        .animate()
                        .fadeIn(
                          duration: 200.ms,
                          delay: Duration(
                            milliseconds: 150 + catIdx * 100 + classIdx * 50,
                          ),
                        )
                        .slideX(
                          begin: 0.15,
                          end: 0,
                          duration: 200.ms,
                          delay: Duration(
                            milliseconds: 150 + catIdx * 100 + classIdx * 50,
                          ),
                        );
                  }),
                ],
              ),
            );
          }),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ============================================================================
  // DEVICE MATRIX WIDGET (for lifestyle devices)
  // ============================================================================

  Widget _buildDeviceMatrix(Map<String, dynamic> question, int questionIndex) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Initialize answer if null
    if (selectedAnswers[questionIndex] == null) {
      final devices = question['devices'] as List<dynamic>? ?? [];
      Map<String, dynamic> initialData = {};
      for (var device in devices) {
        final field = device['field'] as String;
        initialData[field] = {
          'count': device['defaultCount'] ?? 0,
          'replaceYears': device['defaultYears'] ?? 3,
        };
      }
      selectedAnswers[questionIndex] = initialData;
    }

    Map<String, dynamic> answerMap = Map<String, dynamic>.from(
      selectedAnswers[questionIndex] ?? {},
    );

    final devices = question['devices'] as List<dynamic>? ?? [];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          // Question text
          Text(
                question['question'],
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              )
              .animate()
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.3, end: 0, duration: 300.ms),
          if (question['description'] != null) ...[
            const SizedBox(height: 12),
            Text(
              question['description'],
              style: TextStyle(
                color: isDark ? Colors.white60 : Colors.grey[600],
                fontSize: 15,
              ),
            ),
          ],
          const SizedBox(height: 24),
          // Device rows
          ...List.generate(devices.length, (deviceIdx) {
            final device = devices[deviceIdx];
            final field = device['field'] as String;
            final deviceData =
                answerMap[field] ??
                {
                  'count': device['defaultCount'] ?? 0,
                  'replaceYears': device['defaultYears'] ?? 3,
                };
            final count = deviceData['count'] ?? 0;
            final replaceYears = deviceData['replaceYears'] ?? 3;

            return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color:
                        isDark
                            ? Colors.white.withOpacity(0.05)
                            : Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color:
                          isDark
                              ? Colors.white.withOpacity(0.1)
                              : Colors.grey.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Device header
                      Row(
                        children: [
                          Text(
                            device['icon'] ?? '📱',
                            style: const TextStyle(fontSize: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              device['name'] ?? 'Device',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Count stepper
                      _ModernStepper(
                        value: count,
                        min: 0,
                        max: 10,
                        label: 'How many?',
                        icon: Icons.numbers,
                        accentColor: accentColor,
                        onChanged: (value) {
                          setState(() {
                            answerMap[field] = {
                              'count': value,
                              'replaceYears': replaceYears,
                            };
                            selectedAnswers[questionIndex] =
                                Map<String, dynamic>.from(answerMap);
                          });
                        },
                      ),
                      if (count > 0) ...[
                        const SizedBox(height: 12),
                        // Replacement years stepper
                        _ModernStepper(
                          value: replaceYears,
                          min: 1,
                          max: 15,
                          label: 'Replace every (years)',
                          icon: Icons.update,
                          accentColor: accentColor,
                          onChanged: (value) {
                            setState(() {
                              answerMap[field] = {
                                'count': count,
                                'replaceYears': value,
                              };
                              selectedAnswers[questionIndex] =
                                  Map<String, dynamic>.from(answerMap);
                            });
                          },
                        ),
                      ],
                    ],
                  ),
                )
                .animate()
                .fadeIn(
                  duration: 250.ms,
                  delay: Duration(milliseconds: 100 + deviceIdx * 100),
                )
                .slideX(
                  begin: 0.2,
                  end: 0,
                  duration: 250.ms,
                  delay: Duration(milliseconds: 100 + deviceIdx * 100),
                );
          }),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ============================================================================
  // CLOTHING MATRIX WIDGET (for clothing items per month)
  // ============================================================================

  Widget _buildClothingMatrix(
    Map<String, dynamic> question,
    int questionIndex,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Initialize answer if null - new format with count and period
    if (selectedAnswers[questionIndex] == null) {
      final items = question['items'] as List<dynamic>? ?? [];
      Map<String, dynamic> initialData = {};
      for (var item in items) {
        final field = item['field'] as String;
        initialData[field] = {
          'count': item['defaultCount'] ?? 0,
          'period': 'yearly', // Default to yearly
        };
      }
      selectedAnswers[questionIndex] = initialData;
    }

    Map<String, dynamic> answerMap = Map<String, dynamic>.from(
      selectedAnswers[questionIndex] ?? {},
    );

    final items = question['items'] as List<dynamic>? ?? [];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          // Question text
          Text(
                question['question'],
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              )
              .animate()
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.3, end: 0, duration: 300.ms),
          if (question['description'] != null) ...[
            const SizedBox(height: 12),
            Text(
              question['description'],
              style: TextStyle(
                color: isDark ? Colors.white60 : Colors.grey[600],
                fontSize: 15,
              ),
            ),
          ],
          const SizedBox(height: 24),
          // Clothing item rows
          ...List.generate(items.length, (itemIdx) {
            final item = items[itemIdx];
            final field = item['field'] as String;

            // Get count and period from answer map
            final itemData = answerMap[field];
            final count = (itemData is Map ? itemData['count'] : itemData) ?? 0;
            final period =
                (itemData is Map ? itemData['period'] : 'yearly') ?? 'yearly';
            final isMonthly = period == 'monthly';

            return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color:
                        isDark
                            ? Colors.white.withOpacity(0.05)
                            : Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color:
                          isDark
                              ? Colors.white.withOpacity(0.1)
                              : Colors.grey.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Item header
                      Row(
                        children: [
                          Text(
                            item['icon'] ?? '👕',
                            style: const TextStyle(fontSize: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item['name'] ?? 'Item',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Period toggle (Monthly / Yearly)
                      Row(
                        children: [
                          Text(
                            'I buy this:',
                            style: TextStyle(
                              color: isDark ? Colors.white60 : Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Monthly button
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              setState(() {
                                answerMap[field] = {
                                  'count': count,
                                  'period': 'monthly',
                                };
                                selectedAnswers[questionIndex] =
                                    Map<String, dynamic>.from(answerMap);
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    isMonthly
                                        ? accentColor.withOpacity(0.2)
                                        : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color:
                                      isMonthly
                                          ? accentColor
                                          : (isDark
                                              ? Colors.white30
                                              : Colors.grey.shade400),
                                  width: isMonthly ? 1.5 : 1,
                                ),
                              ),
                              child: Text(
                                'Monthly',
                                style: TextStyle(
                                  color:
                                      isMonthly
                                          ? accentColor
                                          : (isDark
                                              ? Colors.white70
                                              : Colors.grey[700]),
                                  fontSize: 13,
                                  fontWeight:
                                      isMonthly
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Yearly button
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              setState(() {
                                answerMap[field] = {
                                  'count': count,
                                  'period': 'yearly',
                                };
                                selectedAnswers[questionIndex] =
                                    Map<String, dynamic>.from(answerMap);
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    !isMonthly
                                        ? accentColor.withOpacity(0.2)
                                        : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color:
                                      !isMonthly
                                          ? accentColor
                                          : (isDark
                                              ? Colors.white30
                                              : Colors.grey.shade400),
                                  width: !isMonthly ? 1.5 : 1,
                                ),
                              ),
                              child: Text(
                                'Yearly',
                                style: TextStyle(
                                  color:
                                      !isMonthly
                                          ? accentColor
                                          : (isDark
                                              ? Colors.white70
                                              : Colors.grey[700]),
                                  fontSize: 13,
                                  fontWeight:
                                      !isMonthly
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Count stepper
                      _ModernStepper(
                        value: (count as num).toInt(),
                        min: 0,
                        max: 100,
                        label: isMonthly ? 'Items per month' : 'Items per year',
                        icon: Icons.shopping_bag_outlined,
                        accentColor: accentColor,
                        onChanged: (value) {
                          setState(() {
                            answerMap[field] = {
                              'count': value,
                              'period': period,
                            };
                            selectedAnswers[questionIndex] =
                                Map<String, dynamic>.from(answerMap);
                          });
                        },
                      ),
                    ],
                  ),
                )
                .animate()
                .fadeIn(
                  duration: 250.ms,
                  delay: Duration(milliseconds: 100 + itemIdx * 100),
                )
                .slideX(
                  begin: 0.2,
                  end: 0,
                  duration: 250.ms,
                  delay: Duration(milliseconds: 100 + itemIdx * 100),
                );
          }),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ============================================================================
  // NUMBER INPUT WITH UNIT WIDGET (for water usage)
  // ============================================================================

  // Helper method to get icon for question type
  IconData _getIconForQuestion(String? iconName) {
    switch (iconName) {
      case 'flame':
        return Icons.whatshot; // Natural gas - flame icon
      case 'propane_tank':
        return Icons.local_gas_station; // LPG - gas station icon
      case 'oil_barrel':
        return Icons.opacity; // Heating oil - oil drop icon
      case 'coal':
        return Icons.circle; // Coal - filled circle
      case 'forest':
        return Icons.park; // Wood/biomass - tree icon
      case 'heat':
        return Icons.thermostat; // District heating - thermostat icon
      case 'water_drop':
        return Icons.water_drop;
      default:
        return Icons.water_drop; // Default for water
    }
  }

  Widget _buildNumberInputWithUnit(
    Map<String, dynamic> question,
    int questionIndex,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Initialize answer if null
    if (selectedAnswers[questionIndex] == null) {
      selectedAnswers[questionIndex] = {
        'value': question['defaultValue'] ?? 0,
        'unit': question['defaultUnit'] ?? 'm3',
      };
    }

    Map<String, dynamic> answerMap = Map<String, dynamic>.from(
      selectedAnswers[questionIndex] ?? {},
    );

    final currentValue = (answerMap['value'] ?? 0) as num;
    final currentUnit = answerMap['unit'] ?? 'm3';
    final units = question['units'] as List<dynamic>? ?? [];

    // Check if this is a water-related question
    final field = (question['field'] ?? '').toString().toLowerCase();
    final questionText = (question['question'] ?? '').toString().toLowerCase();
    final isWaterQuestion = field.contains('water') ||
        questionText.contains('water');

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          // Question text
          Text(
                question['question'],
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              )
              .animate()
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.3, end: 0, duration: 300.ms),
          const SizedBox(height: 40),
          // Unit input counter (water, gas, oil, etc.)
          _UnitInputCounter(
                value: currentValue,
                unit: currentUnit,
                units: units,
                min: question['min'] ?? 0,
                max: question['max'] ?? 99999,
                accentColor: accentColor,
                icon: _getIconForQuestion(question['icon']),
                onChanged: (value, unit) {
                  setState(() {
                    selectedAnswers[questionIndex] = {
                      'value': value,
                      'unit': unit,
                    };
                  });
                },
              )
              .animate()
              .fadeIn(duration: 400.ms, delay: 150.ms)
              .slideY(begin: 0.2, end: 0, duration: 400.ms, delay: 150.ms),
          // Upload bill button for water questions
          if (isWaterQuestion) ...[
            const SizedBox(height: 24),
            _buildUploadBillButton(
              context: context,
              isDark: isDark,
              billType: BillType.water,
              accentColor: accentColor,
              onValueExtracted: (value, unit) {
                setState(() {
                  selectedAnswers[questionIndex] = {
                    'value': value,
                    'unit': unit ?? 'm3',
                  };
                });
              },
            ),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ============================================================================
  // KWH INPUT WIDGET (for coal, district heating - kWh only, no unit selection)
  // ============================================================================

  Widget _buildKwhInput(Map<String, dynamic> question, int questionIndex) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Initialize answer if null
    if (selectedAnswers[questionIndex] == null) {
      selectedAnswers[questionIndex] = question['defaultValue'] ?? 0;
    }

    final currentValue = (selectedAnswers[questionIndex] as num?)?.toInt() ?? 0;
    final icon = _getIconForQuestion(question['icon']);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          // Question text
          Text(
                question['question'],
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              )
              .animate()
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.3, end: 0, duration: 300.ms),
          const SizedBox(height: 40),
          // kWh input with custom icon
          _FuelKwhCounter(
                value: currentValue,
                icon: icon,
                accentColor: accentColor,
                min: question['min'] ?? 0,
                max: question['max'] ?? 9999,
                onChanged: (value) {
                  setState(() {
                    selectedAnswers[questionIndex] = value;
                  });
                },
              )
              .animate()
              .fadeIn(duration: 400.ms, delay: 150.ms)
              .slideY(begin: 0.2, end: 0, duration: 400.ms, delay: 150.ms),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ============================================================================
  // BILL UPLOAD BUTTON
  // ============================================================================

  Widget _buildUploadBillButton({
    required BuildContext context,
    required bool isDark,
    required BillType billType,
    required Color accentColor,
    required Function(num value, String? unit) onValueExtracted,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => BillUploadWidget(
            billType: billType,
            accentColor: accentColor,
            onValueConfirmed: (value, unit) {
              onValueExtracted(value, unit);
            },
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withOpacity(0.05)
              : Colors.black.withOpacity(0.03),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accentColor.withOpacity(0.3),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.upload_file_rounded,
              size: 22,
              color: accentColor,
            ),
            const SizedBox(width: 12),
            Text(
              billType == BillType.electricity
                  ? 'Upload electricity bill instead'
                  : 'Upload water bill instead',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: accentColor,
              ),
            ),
          ],
        ),
      ),
    )
    .animate()
    .fadeIn(duration: 400.ms, delay: 300.ms)
    .slideY(begin: 0.2, end: 0, duration: 400.ms, delay: 300.ms);
  }

  // ============================================================================
  // LOADING & ERROR STATES
  // ============================================================================

  Widget _buildLoadingState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : const Color(0xFFF5F5F5),
      body: Stack(
        children: [
          _NatureBackground(isDarkMode: isDark),
          Container(
            color: (isDark ? Colors.black : Colors.white).withOpacity(0.7),
          ),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: accentColor, strokeWidth: 3),
                  const SizedBox(height: 20),
                  Text(
                    hasExistingProgress
                        ? 'Resuming your survey...'
                        : 'Loading questions...',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (progressData != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Progress: ${progressData!['completedQuestions']}/${progressData!['totalQuestions']} questions',
                      style: TextStyle(
                        color: isDark ? Colors.white60 : Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : const Color(0xFFF5F5F5),
      body: Stack(
        children: [
          _NatureBackground(isDarkMode: isDark),
          Container(
            color: (isDark ? Colors.black : Colors.white).withOpacity(0.7),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: Colors.red[400]),
                    const SizedBox(height: 20),
                    Text(
                      errorMessage ?? 'Something went wrong',
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),
                    ElevatedButton(
                      onPressed: () => _initializeSurvey(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: const Text(
                        'Retry',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    // Show sign in option for session expiration errors
                    if (errorMessage?.toLowerCase().contains('session') == true ||
                        errorMessage?.toLowerCase().contains('log in') == true) ...[
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () async {
                          await TokenManager.clearTokens();
                          if (mounted) {
                            context.go('/onboarding');
                          }
                        },
                        child: Text(
                          'Sign in with a different account',
                          style: TextStyle(
                            color: isDark ? Colors.white70 : Colors.black54,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // METHODOLOGY INTRO SCREEN
  // ============================================================================

  Widget _buildIntroScreen() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : const Color(0xFFF5F5F5),
      body: Stack(
        children: [
          // Animated nature background
          _NatureBackground(isDarkMode: isDark),

          // Overlay for readability
          Container(
            color: (isDark ? Colors.black : Colors.white).withAlpha(153),
          ),

          // Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            const Spacer(flex: 1),

                            // Icon with glow effect
                            Container(
                                  width: 100,
                                  height: 100,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        accentColor.withAlpha(51),
                                        accentColor.withAlpha(0),
                                      ],
                                    ),
                                  ),
                                  child: Center(
                                    child: Container(
                                      width: 70,
                                      height: 70,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: accentColor.withAlpha(31),
                                        border: Border.all(
                                          color: accentColor.withAlpha(77),
                                          width: 2,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.eco_rounded,
                                        size: 36,
                                        color: accentColor,
                                      ),
                                    ),
                                  ),
                                )
                                .animate()
                                .fadeIn(duration: 600.ms)
                                .scale(
                                  begin: const Offset(0.8, 0.8),
                                  duration: 600.ms,
                                ),

                            const SizedBox(height: 32),

                            // Title
                            Text(
                                  'UNDERSTANDING YOUR',
                                  style: TextStyle(
                                    color: textColor.withAlpha(128),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 3,
                                  ),
                                )
                                .animate()
                                .fadeIn(duration: 500.ms, delay: 200.ms)
                                .slideY(
                                  begin: 0.3,
                                  duration: 500.ms,
                                  delay: 200.ms,
                                ),

                            const SizedBox(height: 8),

                            Text(
                                  'Carbon Footprint',
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                  ),
                                )
                                .animate()
                                .fadeIn(duration: 500.ms, delay: 300.ms)
                                .slideY(
                                  begin: 0.3,
                                  duration: 500.ms,
                                  delay: 300.ms,
                                ),

                            const SizedBox(height: 40),

                            // Info cards
                            _buildInfoCard(
                              icon: Icons.analytics_outlined,
                              title: 'Baseline Measurement',
                              description:
                                  'These questions help calculate your daily carbon emissions based on your lifestyle, travel habits, and energy consumption.',
                              delay: 400,
                            ),

                            const SizedBox(height: 16),

                            _buildInfoCard(
                              icon: Icons.trending_up_rounded,
                              title: 'Track Your Progress',
                              description:
                                  'Once established, your baseline allows you to see how your carbon footprint changes over time as you make eco-friendly choices.',
                              delay: 500,
                            ),

                            const SizedBox(height: 16),

                            _buildInfoCard(
                              icon: Icons.tips_and_updates_outlined,
                              title: 'Accuracy Matters',
                              description:
                                  'Answer honestly and to the best of your ability. More accurate responses lead to better insights and personalized recommendations.',
                              delay: 600,
                            ),

                            const Spacer(flex: 2),

                            // Estimated time
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 18,
                                  color: textColor.withAlpha(128),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'About 2 minutes for the essentials',
                                  style: TextStyle(
                                    color: textColor.withAlpha(128),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ).animate().fadeIn(duration: 400.ms, delay: 700.ms),

                            const SizedBox(height: 20),

                            // Start button
                            SizedBox(
                                  width: double.infinity,
                                  height: 56,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      HapticFeedback.mediumImpact();
                                      setState(() => _showIntro = false);
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: accentColor,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(28),
                                      ),
                                      elevation: 4,
                                      shadowColor: accentColor.withAlpha(102),
                                    ),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Begin Assessment',
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Icon(Icons.arrow_forward, size: 20),
                                      ],
                                    ),
                                  ),
                                )
                                .animate()
                                .fadeIn(duration: 500.ms, delay: 800.ms)
                                .slideY(
                                  begin: 0.3,
                                  duration: 500.ms,
                                  delay: 800.ms,
                                ),

                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String description,
    required int delay,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color:
                isDark
                    ? Colors.white.withAlpha(13)
                    : Colors.white.withAlpha(230),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color:
                  isDark
                      ? Colors.white.withAlpha(26)
                      : Colors.grey.withAlpha(51),
              width: 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accentColor.withAlpha(26),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        color: textColor.withAlpha(179),
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms, delay: Duration(milliseconds: delay))
        .slideX(
          begin: 0.1,
          duration: 400.ms,
          delay: Duration(milliseconds: delay),
        );
  }

  // ============================================================================
  // MAIN BUILD
  // ============================================================================

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildLoadingState();
    }

    if (errorMessage != null) {
      return _buildErrorState();
    }

    if (questions.isEmpty) {
      return _buildErrorState();
    }

    // Show intro screen first (for new users or when resetting progress)
    if (_showIntro && (!hasExistingProgress || widget.forceReset)) {
      return _buildIntroScreen();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Calculate visible questions for accurate progress
    final (currentPosition, totalVisible) = _getVisibleQuestionsProgress();
    final progress = currentPosition / totalVisible;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : const Color(0xFFF5F5F5),
      body: Stack(
        children: [
          // Animated nature background
          _NatureBackground(isDarkMode: isDark),

          // Overlay for readability
          Container(
            color: (isDark ? Colors.black : Colors.white).withOpacity(0.6),
          ),

          // Content
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 16.0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Back button
                      currentQuestionIndex > 0
                          ? GestureDetector(
                            onTap: _previousQuestion,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    isDark
                                        ? Colors.white.withOpacity(0.1)
                                        : Colors.black.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.arrow_back_ios,
                                    color:
                                        isDark
                                            ? Colors.white70
                                            : Colors.black54,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Back',
                                    style: TextStyle(
                                      color:
                                          isDark
                                              ? Colors.white70
                                              : Colors.black54,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          : const SizedBox(width: 80),

                      // Question counter (shows visible questions only)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '$currentPosition/$totalVisible',
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      const SizedBox(width: 80),
                    ],
                  ),
                ),

                // Progress bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color:
                          isDark
                              ? Colors.white.withOpacity(0.1)
                              : Colors.black.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 300),
                        widthFactor: progress,
                        alignment: Alignment.centerLeft,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                accentColor.withOpacity(0.7),
                                accentColor,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(3),
                            boxShadow: [
                              BoxShadow(
                                color: accentColor.withOpacity(0.4),
                                blurRadius: 6,
                                spreadRadius: 0,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Question content
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: questions.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0),
                        child: _buildQuestionWidget(index),
                      );
                    },
                  ),
                ),

                // Quick-finish offer at the end of the core (Phase 5)
                if (_isEndOfCore(currentQuestionIndex) &&
                    _isCurrentQuestionAnswered() &&
                    !isSubmitting &&
                    !widget.refine)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: accentColor.withOpacity(0.35)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "That's the essentials! The rest fine-tunes your accuracy.",
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: OutlinedButton(
                              onPressed: () {
                                HapticFeedback.mediumImpact();
                                _submitSurvey(quick: true);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: accentColor,
                                side: BorderSide(color: accentColor),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(22),
                                ),
                              ),
                              child: const Text(
                                'Finish now, refine later',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Next/Finish button
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed:
                          _isCurrentQuestionAnswered() && !isSubmitting
                              ? () {
                                HapticFeedback.mediumImpact();
                                if (_isLastVisibleQuestion()) {
                                  _submitSurvey();
                                } else {
                                  _nextQuestion();
                                }
                              }
                              : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        disabledBackgroundColor:
                            isDark
                                ? Colors.white.withOpacity(0.1)
                                : Colors.grey.withOpacity(0.3),
                        foregroundColor: Colors.white,
                        disabledForegroundColor:
                            isDark ? Colors.white38 : Colors.grey,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                        elevation: _isCurrentQuestionAnswered() ? 4 : 0,
                        shadowColor: accentColor.withOpacity(0.4),
                      ),
                      child:
                          isSubmitting
                              ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                              : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _isLastVisibleQuestion()
                                        ? 'Finish'
                                        : 'Next',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (_isCurrentQuestionAnswered()) ...[
                                    const SizedBox(width: 8),
                                    const Icon(Icons.arrow_forward, size: 20),
                                  ],
                                ],
                              ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _saveDraft();
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }
}
