import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'dart:math' as math;

class CarbonFootprintResultPage extends StatefulWidget {
  final double carbonFootprint;

  const CarbonFootprintResultPage({
    super.key,
    required this.carbonFootprint,
  });

  @override
  State<CarbonFootprintResultPage> createState() =>
      _CarbonFootprintResultPageState();
}

class _CarbonFootprintResultPageState extends State<CarbonFootprintResultPage>
    with TickerProviderStateMixin {
  late AnimationController _countController;
  late AnimationController _pulseController;
  late AnimationController _bgController;
  late Animation<double> _countAnimation;

  @override
  void initState() {
    super.initState();

    // Background animation
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    // Pulse animation for the value
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    // Count-up animation
    _countController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );

    // Use default value of 30 if carbonFootprint is invalid
    final footprintValue = widget.carbonFootprint.isNaN ||
            widget.carbonFootprint <= 0 ||
            widget.carbonFootprint.isInfinite
        ? 30.0
        : widget.carbonFootprint;

    _countAnimation = Tween<double>(
      begin: 0.0,
      end: footprintValue,
    ).animate(CurvedAnimation(
      parent: _countController,
      curve: Curves.easeOutCubic,
    ));

    // Start animation after a short delay
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        _countController.forward();
      }
    });
  }

  @override
  void dispose() {
    _countController.dispose();
    _pulseController.dispose();
    _bgController.dispose();
    super.dispose();
  }

  String _getFootprintLevel() {
    final value = widget.carbonFootprint.isNaN ||
            widget.carbonFootprint <= 0 ||
            widget.carbonFootprint.isInfinite
        ? 30.0
        : widget.carbonFootprint;

    if (value < 20) return 'Excellent';
    if (value < 35) return 'Good';
    if (value < 50) return 'Average';
    if (value < 70) return 'High';
    return 'Very High';
  }

  Color _getFootprintColor(bool isDark) {
    final value = widget.carbonFootprint.isNaN ||
            widget.carbonFootprint <= 0 ||
            widget.carbonFootprint.isInfinite
        ? 30.0
        : widget.carbonFootprint;

    if (value < 20) return const Color(0xFF4CAF50);
    if (value < 35) return const Color(0xFF8BC34A);
    if (value < 50) return const Color(0xFFFFC107);
    if (value < 70) return const Color(0xFFFF9800);
    return const Color(0xFFF44336);
  }

  IconData _getFootprintIcon() {
    final value = widget.carbonFootprint.isNaN ||
            widget.carbonFootprint <= 0 ||
            widget.carbonFootprint.isInfinite
        ? 30.0
        : widget.carbonFootprint;

    if (value < 20) return Icons.eco;
    if (value < 35) return Icons.nature;
    if (value < 50) return Icons.wb_sunny;
    if (value < 70) return Icons.cloud;
    return Icons.warning_amber;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
    final footprintColor = _getFootprintColor(isDark);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);

    return Scaffold(
      backgroundColor: isDark ? Colors.black : const Color(0xFFF5F5F5),
      body: Stack(
        children: [
          // Animated background
          AnimatedBuilder(
            animation: _bgController,
            builder: (context, child) {
              return CustomPaint(
                painter: _ResultBackgroundPainter(
                  animationValue: _bgController.value,
                  isDark: isDark,
                  accentColor: accentColor,
                ),
                size: Size.infinite,
              );
            },
          ),

          // Overlay
          Container(
            color: (isDark ? Colors.black : Colors.white).withOpacity(0.7),
          ),

          // Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  const Spacer(flex: 1),

                  // Result card
                  Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withOpacity(0.05)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withOpacity(0.1)
                            : Colors.grey.withOpacity(0.2),
                      ),
                      boxShadow: isDark
                          ? null
                          : [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 40,
                                offset: const Offset(0, 16),
                              ),
                            ],
                    ),
                    child: Column(
                      children: [
                        // Title
                        Column(
                          children: [
                            Text(
                              'YOUR CARBON',
                              style: TextStyle(
                                color: textColor.withAlpha(128),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 3,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'FOOTPRINT',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2,
                              ),
                            ),
                          ],
                        )
                            .animate()
                            .fadeIn(duration: 500.ms)
                            .slideY(begin: -0.3, duration: 500.ms),

                        const SizedBox(height: 32),

                        // Icon with pulse animation
                        AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            final scale = 1.0 + (_pulseController.value * 0.08);
                            return Transform.scale(
                              scale: scale,
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: footprintColor.withOpacity(0.15),
                                  boxShadow: [
                                    BoxShadow(
                                      color: footprintColor.withOpacity(0.3),
                                      blurRadius: 20 + (_pulseController.value * 10),
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  _getFootprintIcon(),
                                  size: 40,
                                  color: footprintColor,
                                ),
                              ),
                            );
                          },
                        )
                            .animate()
                            .fadeIn(delay: 300.ms, duration: 500.ms)
                            .scale(
                              begin: const Offset(0.5, 0.5),
                              delay: 300.ms,
                              duration: 600.ms,
                              curve: Curves.elasticOut,
                            ),

                        const SizedBox(height: 32),

                        // Animated value
                        AnimatedBuilder(
                          animation: _countAnimation,
                          builder: (context, child) {
                            return Column(
                              children: [
                                Text(
                                  _countAnimation.value.toStringAsFixed(1),
                                  style: TextStyle(
                                    color: footprintColor,
                                    fontSize: 72,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -2,
                                    height: 1,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'kg CO₂e / day',
                                  style: TextStyle(
                                    color: textColor.withOpacity(0.5),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            );
                          },
                        )
                            .animate()
                            .fadeIn(delay: 500.ms, duration: 600.ms)
                            .scale(
                              begin: const Offset(0.8, 0.8),
                              delay: 500.ms,
                              duration: 700.ms,
                              curve: Curves.elasticOut,
                            ),

                        const SizedBox(height: 28),

                        // Status badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: footprintColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: footprintColor.withOpacity(0.3),
                            ),
                          ),
                          child: Text(
                            _getFootprintLevel(),
                            style: TextStyle(
                              color: footprintColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                            .animate()
                            .fadeIn(delay: 1000.ms, duration: 400.ms)
                            .slideY(begin: 0.3, delay: 1000.ms, duration: 400.ms),

                        const SizedBox(height: 24),

                        // Comparison info
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withOpacity(0.03)
                                : Colors.grey.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 20,
                                color: textColor.withOpacity(0.5),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Global average: ~33 kg CO₂e/day',
                                  style: TextStyle(
                                    color: textColor.withOpacity(0.6),
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                            .animate()
                            .fadeIn(delay: 1200.ms, duration: 400.ms),
                      ],
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 600.ms)
                      .scale(
                        begin: const Offset(0.95, 0.95),
                        duration: 600.ms,
                        curve: Curves.easeOut,
                      ),

                  const Spacer(flex: 1),

                  // Tips teaser
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: accentColor.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: accentColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.lightbulb_outline,
                            color: accentColor,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'Explore tips and challenges to reduce your footprint!',
                            style: TextStyle(
                              color: textColor.withOpacity(0.8),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 1500.ms, duration: 400.ms)
                      .slideY(begin: 0.3, delay: 1500.ms, duration: 400.ms),

                  const SizedBox(height: 24),

                  // Continue button
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        context.go('/dashboard');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(29),
                        ),
                        elevation: 0,
                        shadowColor: accentColor.withOpacity(0.4),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Continue to Dashboard',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.black : Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Icon(
                            Icons.arrow_forward,
                            size: 20,
                            color: isDark ? Colors.black : Colors.white,
                          ),
                        ],
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 1800.ms, duration: 400.ms)
                      .slideY(begin: 0.5, delay: 1800.ms, duration: 400.ms),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Background painter with floating particles
class _ResultBackgroundPainter extends CustomPainter {
  final double animationValue;
  final bool isDark;
  final Color accentColor;

  _ResultBackgroundPainter({
    required this.animationValue,
    required this.isDark,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Animated gradient
    final gradientCenter = Offset(
      size.width / 2 + math.cos(animationValue * 2 * math.pi) * size.width * 0.3,
      size.height / 2 + math.sin(animationValue * 2 * math.pi) * size.height * 0.2,
    );

    final gradient = RadialGradient(
      center: Alignment(
        (gradientCenter.dx / size.width) * 2 - 1,
        (gradientCenter.dy / size.height) * 2 - 1,
      ),
      radius: 1.5,
      colors: isDark
          ? [
              accentColor.withOpacity(0.15),
              accentColor.withOpacity(0.05),
              Colors.black,
            ]
          : [
              accentColor.withOpacity(0.2),
              accentColor.withOpacity(0.08),
              const Color(0xFFF5F5F5),
            ],
    );

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()..shader = gradient.createShader(rect);
    canvas.drawRect(rect, paint);

    // Floating particles
    final random = math.Random(42);
    for (int i = 0; i < 12; i++) {
      final baseX = random.nextDouble() * size.width;
      final baseY = random.nextDouble() * size.height;
      final particleSize = 3 + random.nextDouble() * 5;
      final speed = 0.5 + random.nextDouble();
      final offset = math.sin((animationValue + i * 0.1) * 2 * math.pi) * 20;

      final x = baseX + offset;
      final y = (baseY + animationValue * size.height * speed * 0.3) % size.height;

      final particlePaint = Paint()
        ..color = accentColor.withOpacity(0.2 + random.nextDouble() * 0.2);

      canvas.drawCircle(Offset(x, y), particleSize, particlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ResultBackgroundPainter oldDelegate) =>
      animationValue != oldDelegate.animationValue;
}
