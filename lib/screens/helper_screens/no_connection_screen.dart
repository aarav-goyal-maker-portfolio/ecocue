import 'dart:math' as math;
import 'package:flutter/material.dart';

class NoConnectionScreen extends StatefulWidget {
  final VoidCallback? onReconnect;

  const NoConnectionScreen({Key? key, this.onReconnect}) : super(key: key);

  @override
  State<NoConnectionScreen> createState() => _NoConnectionScreenState();
}

class _NoConnectionScreenState extends State<NoConnectionScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _waveController;
  late final AnimationController _particleController;
  late final List<_FloatingParticle> _particles;
  bool _isRetrying = false;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat();

    final random = math.Random(42);
    _particles = List.generate(15, (_) => _FloatingParticle.random(random));
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  Future<void> _handleRetry() async {
    if (_isRetrying) return;

    setState(() {
      _isRetrying = true;
    });

    if (widget.onReconnect != null) {
      widget.onReconnect!();
    }

    // Wait a moment then reset the retry state
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() {
        _isRetrying = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Colors matching main app theme
    final bgColor = isDark ? const Color(0xFF000000) : const Color(0xFFF5F5F5);
    final accentColor = isDark ? const Color(0xFF5C6BC0) : const Color(0xFF3F51B5);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final subtleColor = isDark ? const Color(0xFF1A1A2E) : const Color(0xFFE8EAF6);
    final errorColor = isDark ? const Color(0xFFEF5350) : const Color(0xFFE53935);

    return Scaffold(
      backgroundColor: bgColor,
      body: AnimatedBuilder(
        animation: Listenable.merge([_pulseController, _waveController, _particleController]),
        builder: (context, _) {
          final pulseT = _pulseController.value;
          final waveT = _waveController.value;
          final glowIntensity = 0.2 + 0.15 * math.sin(pulseT * math.pi);

          return Stack(
            children: [
              // Animated gradient background
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.2),
                      radius: 1.5,
                      colors: [
                        Color.lerp(bgColor, subtleColor, 0.3)!,
                        bgColor,
                      ],
                    ),
                  ),
                ),
              ),

              // Floating particles
              ...List.generate(_particles.length, (i) {
                final particle = _particles[i];
                final particleT = (_particleController.value + particle.offset) % 1.0;
                final y = size.height * (1.2 - particleT * 1.4);
                final x = size.width * particle.x +
                    math.sin(particleT * math.pi * 2 + particle.offset * 10) * 20;
                final opacity = math.sin(particleT * math.pi) * particle.opacity * 0.5;

                return Positioned(
                  left: x,
                  top: y,
                  child: Container(
                    width: particle.size,
                    height: particle.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accentColor.withOpacity(opacity.clamp(0.0, 1.0)),
                    ),
                  ),
                );
              }),

              // Main content
              SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Animated icon with rings
                        SizedBox(
                          width: 180,
                          height: 180,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Outer pulse ring
                              Transform.scale(
                                scale: 1.0 + pulseT * 0.15,
                                child: Container(
                                  width: 160,
                                  height: 160,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: accentColor.withOpacity(0.1 * (1 - pulseT)),
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                              // Middle ring
                              Transform.scale(
                                scale: 1.0 + pulseT * 0.08,
                                child: Container(
                                  width: 130,
                                  height: 130,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: accentColor.withOpacity(0.15 * (1 - pulseT * 0.5)),
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                              // Glow effect
                              Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: accentColor.withOpacity(glowIntensity),
                                      blurRadius: 30,
                                      spreadRadius: 5,
                                    ),
                                  ],
                                ),
                              ),
                              // Main circle with icon
                              Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDark
                                      ? Colors.white.withOpacity(0.05)
                                      : Colors.white.withOpacity(0.9),
                                  border: Border.all(
                                    color: accentColor.withOpacity(0.3),
                                    width: 2,
                                  ),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Wifi icon with slash
                                    Icon(
                                      Icons.wifi_off_rounded,
                                      size: 42,
                                      color: errorColor.withOpacity(0.9),
                                    ),
                                  ],
                                ),
                              ),
                              // Animated wave arcs
                              ...List.generate(3, (i) {
                                final delay = i * 0.33;
                                final arcT = (waveT + delay) % 1.0;
                                final arcOpacity = (1 - arcT) * 0.4;
                                return CustomPaint(
                                  size: const Size(160, 160),
                                  painter: _WaveArcPainter(
                                    progress: arcT,
                                    color: accentColor.withOpacity(arcOpacity.clamp(0.0, 1.0)),
                                    strokeWidth: 2,
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),

                        const SizedBox(height: 48),

                        // Title
                        Text(
                          'No Connection',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                            letterSpacing: -0.5,
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Subtitle
                        Text(
                          'Check your internet connection\nand try again',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                            color: textColor.withOpacity(0.6),
                            height: 1.5,
                          ),
                        ),

                        const SizedBox(height: 48),

                        // Retry button
                        _RetryButton(
                          onPressed: _handleRetry,
                          isLoading: _isRetrying,
                          accentColor: accentColor,
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RetryButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isLoading;
  final Color accentColor;
  final bool isDark;

  const _RetryButton({
    required this.onPressed,
    required this.isLoading,
    required this.accentColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  accentColor,
                  accentColor.withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLoading)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                else
                  const Icon(
                    Icons.refresh_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                const SizedBox(width: 12),
                Text(
                  isLoading ? 'Connecting...' : 'Try Again',
                  style: const TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingParticle {
  final double x;
  final double offset;
  final double size;
  final double opacity;

  const _FloatingParticle({
    required this.x,
    required this.offset,
    required this.size,
    required this.opacity,
  });

  factory _FloatingParticle.random(math.Random random) {
    return _FloatingParticle(
      x: random.nextDouble(),
      offset: random.nextDouble(),
      size: 2 + random.nextDouble() * 4,
      opacity: 0.3 + random.nextDouble() * 0.5,
    );
  }
}

class _WaveArcPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _WaveArcPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) * (0.6 + progress * 0.4);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * (1 - progress * 0.5)
      ..strokeCap = StrokeCap.round
      ..color = color;

    // Draw arc at top
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi * 0.75,
      math.pi * 0.5,
      false,
      paint,
    );

    // Draw arc at bottom
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi * 0.25,
      math.pi * 0.5,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _WaveArcPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
