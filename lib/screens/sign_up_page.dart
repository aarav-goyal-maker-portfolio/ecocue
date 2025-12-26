import 'dart:math' as math;

import 'package:ecohealth/widgets/sign_up_page_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage>
    with TickerProviderStateMixin {
  late final AnimationController _bgController;
  late final AnimationController _entryController;
  late final List<_FloatingParticle> _particles;

  @override
  void initState() {
    super.initState();

    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();

    final random = math.Random(42);
    _particles = List.generate(15, (_) => _FloatingParticle.random(random));
  }

  @override
  void dispose() {
    _bgController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);

    final bgColor = isDark ? const Color(0xFF000000) : const Color(0xFFF8F8F8);
    final accentGreen = isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);

    return Scaffold(
      backgroundColor: bgColor,
      body: AnimatedBuilder(
        animation: Listenable.merge([_bgController, _entryController]),
        builder: (context, _) {
          final entryT = Curves.easeOut.transform(_entryController.value);
          final bgT = _bgController.value;

          return Stack(
            children: [
              // Animated background gradient
              Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(
                      math.sin(bgT * math.pi * 2) * 0.3,
                      -0.4 + math.cos(bgT * math.pi * 2) * 0.2,
                    ),
                    radius: 1.5,
                    colors: [
                      accentGreen.withAlpha(20),
                      bgColor,
                    ],
                  ),
                ),
              ),

              // Floating particles
              ...List.generate(_particles.length, (i) {
                final particle = _particles[i];
                final particleT = (_bgController.value + particle.offset) % 1.0;
                final y = size.height * (1.1 - particleT * 1.3);
                final x = size.width * particle.x +
                    math.sin(particleT * math.pi * 2 + particle.offset * 10) * 20;
                final opacity = math.sin(particleT * math.pi) * particle.opacity * entryT;

                return Positioned(
                  left: x,
                  top: y,
                  child: Container(
                    width: particle.size,
                    height: particle.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accentGreen.withAlpha((opacity * 255).round().clamp(0, 255)),
                    ),
                  ),
                );
              }),

              // Main content
              SafeArea(
                child: Column(
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      child: Row(
                        children: [
                          _BackButton(
                            textColor: textColor,
                            isDark: isDark,
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              context.pop();
                            },
                          ),
                          const Spacer(),
                          _Logo(textColor: textColor, accentGreen: accentGreen),
                          const Spacer(),
                          const SizedBox(width: 44),
                        ],
                      ),
                    ),

                    // Content
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            SizedBox(height: size.height * 0.04),

                            // Icon
                            Transform.scale(
                              scale: 0.8 + 0.2 * entryT,
                              child: Opacity(
                                opacity: entryT,
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: accentGreen.withAlpha(25),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: accentGreen.withAlpha(40),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.eco_rounded,
                                    size: 40,
                                    color: accentGreen,
                                  ),
                                ),
                              ),
                            ),

                            SizedBox(height: size.height * 0.03),

                            // Title
                            Transform.translate(
                              offset: Offset(0, 20 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: Text(
                                  'Join the Movement',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 32,
                                    fontWeight: FontWeight.w700,
                                    color: textColor,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Subtitle
                            Transform.translate(
                              offset: Offset(0, 20 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: Text(
                                  'Track your carbon footprint and build\nsustainable habits—one step at a time.',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w400,
                                    color: textColor.withAlpha(150),
                                    height: 1.5,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),

                            SizedBox(height: size.height * 0.05),

                            // Buttons card
                            Transform.translate(
                              offset: Offset(0, 30 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: Container(
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withAlpha(8)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: isDark
                                          ? Colors.white.withAlpha(15)
                                          : Colors.black.withAlpha(8),
                                    ),
                                    boxShadow: isDark
                                        ? null
                                        : [
                                            BoxShadow(
                                              color: Colors.black.withAlpha(10),
                                              blurRadius: 30,
                                              offset: const Offset(0, 10),
                                            ),
                                          ],
                                  ),
                                  child: Column(
                                    children: [
                                      // Apple button (iOS only)
                                      ModernAppleButton(
                                        accentGreen: accentGreen,
                                        isDark: isDark,
                                      ),

                                      const SizedBox(height: 12),

                                      // Google button
                                      ModernGoogleButton(
                                        accentGreen: accentGreen,
                                        isDark: isDark,
                                      ),

                                      const SizedBox(height: 16),

                                      // Divider
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Container(
                                              height: 1,
                                              color: textColor.withAlpha(20),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 16),
                                            child: Text(
                                              'or',
                                              style: TextStyle(
                                                fontFamily: 'Lexend',
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                                color: textColor.withAlpha(100),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Container(
                                              height: 1,
                                              color: textColor.withAlpha(20),
                                            ),
                                          ),
                                        ],
                                      ),

                                      const SizedBox(height: 16),

                                      // Email button
                                      ModernEmailButton(
                                        textColor: textColor,
                                        accentGreen: accentGreen,
                                        isDark: isDark,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            SizedBox(height: size.height * 0.03),

                            // Already have account
                            Transform.translate(
                              offset: Offset(0, 20 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Already have an account? ',
                                      style: TextStyle(
                                        fontFamily: 'Lexend',
                                        fontSize: 14,
                                        color: textColor.withAlpha(150),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () {
                                        HapticFeedback.lightImpact();
                                        context.push('/sign-in-page');
                                      },
                                      child: Text(
                                        'Sign in',
                                        style: TextStyle(
                                          fontFamily: 'Lexend',
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: accentGreen,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            SizedBox(height: size.height * 0.05),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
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
      size: 3 + random.nextDouble() * 4,
      opacity: 0.15 + random.nextDouble() * 0.25,
    );
  }
}

class _BackButton extends StatelessWidget {
  final Color textColor;
  final bool isDark;
  final VoidCallback onPressed;

  const _BackButton({
    required this.textColor,
    required this.isDark,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withAlpha(10) : Colors.black.withAlpha(5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(8),
          ),
        ),
        child: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 18,
          color: textColor,
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  final Color textColor;
  final Color accentGreen;

  const _Logo({required this.textColor, required this.accentGreen});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        children: [
          TextSpan(text: 'Eco', style: TextStyle(color: textColor)),
          TextSpan(text: 'Cue', style: TextStyle(color: accentGreen)),
        ],
      ),
    );
  }
}
