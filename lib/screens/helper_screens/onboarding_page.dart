import 'dart:math' as math;

import 'package:ecohealth/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  late final List<AnimationController> _pageAnimations;
  late final AnimationController _bgController;

  @override
  void initState() {
    super.initState();

    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _pageAnimations = List.generate(
      3,
      (i) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1200),
      ),
    );

    // Start first page animation
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _pageAnimations[0].forward();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _bgController.dispose();
    for (final controller in _pageAnimations) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    HapticFeedback.lightImpact();

    // Reset and play animation for new page
    _pageAnimations[page].reset();
    _pageAnimations[page].forward();
  }

  Future<void> _nextPage() async {
    HapticFeedback.mediumImpact();
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    } else {
      await _finishOnboarding();
    }
  }

  Future<void> _finishOnboarding() async {
    final granted = await NotificationService.isPermissionGranted();
    if (!mounted) return;

    if (granted) {
      context.go('/signup');
      return;
    }

    context.push('/notification-permission');
  }

  Future<void> _skip() async {
    HapticFeedback.lightImpact();
    await _finishOnboarding();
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

          // Page content
          SafeArea(
            child: Column(
              children: [
                // Top bar with skip
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Page indicator dots
                      Row(
                        children: List.generate(3, (i) {
                          final isActive = i == _currentPage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.only(right: 8),
                            width: isActive ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color:
                                  isActive
                                      ? accentGreen
                                      : textColor.withAlpha(40),
                            ),
                          );
                        }),
                      ),
                      // Skip button
                      TextButton(
                        onPressed: _skip,
                        child: Text(
                          'Skip',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: textColor.withAlpha(150),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Pages
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    children: [
                      _Page1(
                        animation: _pageAnimations[0],
                        accentGreen: accentGreen,
                        textColor: textColor,
                        isDark: isDark,
                      ),
                      _Page2(
                        animation: _pageAnimations[1],
                        accentGreen: accentGreen,
                        textColor: textColor,
                        isDark: isDark,
                      ),
                      _Page3(
                        animation: _pageAnimations[2],
                        accentGreen: accentGreen,
                        textColor: textColor,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),

                // Bottom button
                Padding(
                  padding: EdgeInsets.fromLTRB(24, 16, 24, size.height * 0.05),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: _nextPage,
                      style: FilledButton.styleFrom(
                        backgroundColor: accentGreen,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _currentPage == 2 ? 'Get Started' : 'Continue',
                            style: const TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            _currentPage == 2
                                ? Icons.arrow_forward_rounded
                                : Icons.arrow_forward_rounded,
                            size: 20,
                          ),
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
}

// Page 1: The Problem - Global CO2 emissions
class _Page1 extends StatelessWidget {
  final AnimationController animation;
  final Color accentGreen;
  final Color textColor;
  final bool isDark;

  const _Page1({
    required this.animation,
    required this.accentGreen,
    required this.textColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;

        // Staggered animations
        final numberT = Curves.easeOutCubic.transform(
          (t / 0.6).clamp(0.0, 1.0),
        );
        final textT = Curves.easeOut.transform(
          ((t - 0.3) / 0.4).clamp(0.0, 1.0),
        );
        final subtitleT = Curves.easeOut.transform(
          ((t - 0.5) / 0.4).clamp(0.0, 1.0),
        );

        // Counting animation for the big number
        final countValue = (36 * numberT).round();

        return LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Small label
                      Transform.translate(
                        offset: Offset(0, 20 * (1 - textT)),
                        child: Opacity(
                          opacity: textT,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: accentGreen.withAlpha(30),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'THE CRISIS',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: accentGreen,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Big number
                      Transform.scale(
                        scale: 0.8 + 0.2 * numberT,
                        alignment: Alignment.centerLeft,
                        child: Opacity(
                          opacity: numberT,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '$countValue',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 120,
                                  fontWeight: FontWeight.w800,
                                  color: textColor,
                                  height: 0.9,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 16,
                                  left: 4,
                                ),
                                child: Text(
                                  'B',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 48,
                                    fontWeight: FontWeight.w700,
                                    color: accentGreen,
                                    height: 1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Unit label
                      Transform.translate(
                        offset: Offset(0, 20 * (1 - textT)),
                        child: Opacity(
                          opacity: textT,
                          child: Text(
                            'tonnes of CO\u2082',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 24,
                              fontWeight: FontWeight.w500,
                              color: textColor.withAlpha(180),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      Transform.translate(
                        offset: Offset(0, 20 * (1 - textT)),
                        child: Opacity(
                          opacity: textT,
                          child: Text(
                            'released every year',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 18,
                              fontWeight: FontWeight.w400,
                              color: textColor.withAlpha(120),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 40),

                      // Subtitle
                      Transform.translate(
                        offset: Offset(0, 20 * (1 - subtitleT)),
                        child: Opacity(
                          opacity: subtitleT,
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color:
                                  isDark
                                      ? Colors.white.withAlpha(10)
                                      : Colors.black.withAlpha(8),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color:
                                    isDark
                                        ? Colors.white.withAlpha(15)
                                        : Colors.black.withAlpha(8),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: accentGreen.withAlpha(30),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.trending_up_rounded,
                                    color: accentGreen,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    'That\'s equivalent to 4 million flights around the Earth. Every. Single. Day.',
                                    style: TextStyle(
                                      fontFamily: 'Lexend',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: textColor.withAlpha(200),
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// Page 2: Your Impact - Personal footprint
class _Page2 extends StatelessWidget {
  final AnimationController animation;
  final Color accentGreen;
  final Color textColor;
  final bool isDark;

  const _Page2({
    required this.animation,
    required this.accentGreen,
    required this.textColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;

        final numberT = Curves.easeOutCubic.transform(
          (t / 0.6).clamp(0.0, 1.0),
        );
        final textT = Curves.easeOut.transform(
          ((t - 0.3) / 0.4).clamp(0.0, 1.0),
        );
        final barsT = Curves.easeOut.transform(
          ((t - 0.4) / 0.5).clamp(0.0, 1.0),
        );

        final countValue = (4 * numberT);

        return LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Small label
                      Transform.translate(
                        offset: Offset(0, 20 * (1 - textT)),
                        child: Opacity(
                          opacity: textT,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: accentGreen.withAlpha(30),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'YOUR IMPACT',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: accentGreen,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Big number
                      Transform.scale(
                        scale: 0.8 + 0.2 * numberT,
                        alignment: Alignment.centerLeft,
                        child: Opacity(
                          opacity: numberT,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                countValue.toStringAsFixed(1),
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 120,
                                  fontWeight: FontWeight.w800,
                                  color: textColor,
                                  height: 0.9,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Unit label
                      Transform.translate(
                        offset: Offset(0, 20 * (1 - textT)),
                        child: Opacity(
                          opacity: textT,
                          child: Text(
                            'tonnes of CO\u2082 equivalent',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 24,
                              fontWeight: FontWeight.w500,
                              color: textColor.withAlpha(180),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      Transform.translate(
                        offset: Offset(0, 20 * (1 - textT)),
                        child: Opacity(
                          opacity: textT,
                          child: Text(
                            'per person, per year',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 18,
                              fontWeight: FontWeight.w400,
                              color: textColor.withAlpha(120),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 40),

                      // Breakdown bars
                      Transform.translate(
                        offset: Offset(0, 30 * (1 - barsT)),
                        child: Opacity(
                          opacity: barsT,
                          child: Column(
                            children: [
                              _BreakdownBar(
                                label: 'Transport',
                                value: 0.27,
                                progress: barsT,
                                icon: Icons.directions_car_rounded,
                                accentGreen: accentGreen,
                                textColor: textColor,
                                isDark: isDark,
                              ),
                              const SizedBox(height: 12),
                              _BreakdownBar(
                                label: 'Home Energy',
                                value: 0.23,
                                progress: barsT,
                                icon: Icons.bolt_rounded,
                                accentGreen: accentGreen,
                                textColor: textColor,
                                isDark: isDark,
                                delay: 0.1,
                              ),
                              const SizedBox(height: 12),
                              _BreakdownBar(
                                label: 'Food & Diet',
                                value: 0.20,
                                progress: barsT,
                                icon: Icons.restaurant_rounded,
                                accentGreen: accentGreen,
                                textColor: textColor,
                                isDark: isDark,
                                delay: 0.2,
                              ),
                              const SizedBox(height: 12),
                              _BreakdownBar(
                                label: 'Shopping',
                                value: 0.18,
                                progress: barsT,
                                icon: Icons.shopping_bag_rounded,
                                accentGreen: accentGreen,
                                textColor: textColor,
                                isDark: isDark,
                                delay: 0.3,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _BreakdownBar extends StatelessWidget {
  final String label;
  final double value;
  final double progress;
  final IconData icon;
  final Color accentGreen;
  final Color textColor;
  final bool isDark;
  final double delay;

  const _BreakdownBar({
    required this.label,
    required this.value,
    required this.progress,
    required this.icon,
    required this.accentGreen,
    required this.textColor,
    required this.isDark,
    this.delay = 0,
  });

  @override
  Widget build(BuildContext context) {
    final delayedProgress = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
    final barProgress = Curves.easeOut.transform(delayedProgress);

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: accentGreen.withAlpha(20),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: accentGreen, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: textColor.withAlpha(200),
                    ),
                  ),
                  Text(
                    '${(value * 100 * barProgress).round()}%',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: accentGreen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: value * barProgress,
                  backgroundColor:
                      isDark
                          ? Colors.white.withAlpha(15)
                          : Colors.black.withAlpha(15),
                  valueColor: AlwaysStoppedAnimation(accentGreen),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Page 3: The Solution - EcoCue features
class _Page3 extends StatelessWidget {
  final AnimationController animation;
  final Color accentGreen;
  final Color textColor;
  final bool isDark;

  const _Page3({
    required this.animation,
    required this.accentGreen,
    required this.textColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;

        final titleT = Curves.easeOut.transform((t / 0.4).clamp(0.0, 1.0));
        final featuresT = Curves.easeOut.transform(
          ((t - 0.2) / 0.6).clamp(0.0, 1.0),
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Small label
                      Transform.translate(
                        offset: Offset(0, 20 * (1 - titleT)),
                        child: Opacity(
                          opacity: titleT,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: accentGreen.withAlpha(30),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'THE SOLUTION',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: accentGreen,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Title
                      Transform.translate(
                        offset: Offset(0, 30 * (1 - titleT)),
                        child: Opacity(
                          opacity: titleT,
                          child: RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 36,
                                fontWeight: FontWeight.w700,
                                color: textColor,
                                height: 1.2,
                              ),
                              children: [
                                const TextSpan(text: 'Small steps.\n'),
                                TextSpan(
                                  text: 'Big impact.',
                                  style: TextStyle(color: accentGreen),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Transform.translate(
                        offset: Offset(0, 20 * (1 - titleT)),
                        child: Opacity(
                          opacity: titleT,
                          child: Text(
                            'EcoCue helps you track, understand, and reduce your carbon footprint with AI-powered insights.',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              color: textColor.withAlpha(150),
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 36),

                      // Features grid
                      Transform.translate(
                        offset: Offset(0, 40 * (1 - featuresT)),
                        child: Opacity(
                          opacity: featuresT,
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _FeatureCard(
                                      icon: Icons.track_changes_rounded,
                                      title: 'Track',
                                      subtitle: 'Daily emissions',
                                      accentGreen: accentGreen,
                                      textColor: textColor,
                                      isDark: isDark,
                                      progress: featuresT,
                                      delay: 0,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _FeatureCard(
                                      icon: Icons.auto_awesome_rounded,
                                      title: 'AI Tips',
                                      subtitle: 'Smart suggestions',
                                      accentGreen: accentGreen,
                                      textColor: textColor,
                                      isDark: isDark,
                                      progress: featuresT,
                                      delay: 0.1,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _FeatureCard(
                                      icon: Icons.emoji_events_rounded,
                                      title: 'Challenges',
                                      subtitle: 'Daily eco goals',
                                      accentGreen: accentGreen,
                                      textColor: textColor,
                                      isDark: isDark,
                                      progress: featuresT,
                                      delay: 0.2,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _FeatureCard(
                                      icon: Icons.insights_rounded,
                                      title: 'Insights',
                                      subtitle: 'Visual progress',
                                      accentGreen: accentGreen,
                                      textColor: textColor,
                                      isDark: isDark,
                                      progress: featuresT,
                                      delay: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentGreen;
  final Color textColor;
  final bool isDark;
  final double progress;
  final double delay;

  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentGreen,
    required this.textColor,
    required this.isDark,
    required this.progress,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    final delayedProgress = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
    final cardProgress = Curves.easeOut.transform(delayedProgress);

    return Transform.scale(
      scale: 0.9 + 0.1 * cardProgress,
      child: Opacity(
        opacity: cardProgress,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withAlpha(10) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color:
                  isDark
                      ? Colors.white.withAlpha(15)
                      : Colors.black.withAlpha(8),
            ),
            boxShadow:
                isDark
                    ? null
                    : [
                      BoxShadow(
                        color: Colors.black.withAlpha(10),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentGreen.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentGreen, size: 22),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: textColor.withAlpha(120),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
