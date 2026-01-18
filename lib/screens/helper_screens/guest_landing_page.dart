import 'dart:math' as math;

import 'package:ecohealth/services/guest_session_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class GuestLandingPage extends StatefulWidget {
  const GuestLandingPage({super.key});

  @override
  State<GuestLandingPage> createState() => _GuestLandingPageState();
}

class _GuestLandingPageState extends State<GuestLandingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bgController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  Future<void> _startGuestSurvey() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    HapticFeedback.mediumImpact();

    try {
      // Start a new guest session
      await GuestSessionService.startGuestSession();

      if (!mounted) return;
      context.go('/guest-survey');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Something went wrong. Please try again.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _goToSignIn() {
    HapticFeedback.lightImpact();
    context.go('/sign-in-page');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);

    final bgColor = isDark ? const Color(0xFF000000) : const Color(0xFFF8F8F8);
    final accentGreen =
        isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Animated background gradient
          AnimatedBuilder(
            animation: _bgController,
            builder: (context, _) {
              final t = _bgController.value;
              return Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(
                      math.sin(t * math.pi * 2) * 0.5,
                      math.cos(t * math.pi * 2) * 0.3 - 0.3,
                    ),
                    radius: 1.8,
                    colors: [
                      accentGreen.withAlpha(
                        (25 + 15 * math.sin(t * math.pi * 4)).round(),
                      ),
                      bgColor,
                    ],
                  ),
                ),
              );
            },
          ),

          // Main content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const Spacer(flex: 2),

                  // Logo / Icon
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: accentGreen.withAlpha(25),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Icon(
                      Icons.eco_rounded,
                      size: 56,
                      color: accentGreen,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Main headline
                  Text(
                    'Calculate Your',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    'Carbon Footprint',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: accentGreen,
                      height: 1.2,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Subtitle
                  Text(
                    'Discover your environmental impact\nin just 5 minutes',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: textColor.withAlpha(150),
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 48),

                  // Feature highlights
                  _FeatureRow(
                    icon: Icons.timer_outlined,
                    text: 'Quick 5-minute survey',
                    accentGreen: accentGreen,
                    textColor: textColor,
                  ),
                  const SizedBox(height: 12),
                  _FeatureRow(
                    icon: Icons.lock_open_outlined,
                    text: 'No account required',
                    accentGreen: accentGreen,
                    textColor: textColor,
                  ),
                  const SizedBox(height: 12),
                  _FeatureRow(
                    icon: Icons.insights_outlined,
                    text: 'Get personalized insights',
                    accentGreen: accentGreen,
                    textColor: textColor,
                  ),

                  const Spacer(flex: 3),

                  // Primary CTA button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: _isLoading ? null : _startGuestSurvey,
                      style: FilledButton.styleFrom(
                        backgroundColor: accentGreen,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: _isLoading
                          ? SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: isDark ? Colors.black : Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Get Started',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(Icons.arrow_forward_rounded, size: 20),
                              ],
                            ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Secondary sign-in link
                  TextButton(
                    onPressed: _goToSignIn,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    child: Text(
                      'Already have an account? Sign In',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: textColor.withAlpha(150),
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
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color accentGreen;
  final Color textColor;

  const _FeatureRow({
    required this.icon,
    required this.text,
    required this.accentGreen,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: accentGreen.withAlpha(20),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: accentGreen, size: 18),
        ),
        const SizedBox(width: 12),
        Text(
          text,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: textColor.withAlpha(180),
          ),
        ),
      ],
    );
  }
}
