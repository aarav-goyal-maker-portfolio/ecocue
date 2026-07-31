import 'dart:math' as math;

import 'package:ecohealth/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class NotificationPermissionPage extends StatefulWidget {
  /// Where the page was pushed from (e.g. "daily-log", "settings").
  /// Null means the original onboarding flow, which continues to /signup.
  /// Non-null means the page was push()ed contextually and should pop back.
  final String? from;

  const NotificationPermissionPage({super.key, this.from});

  @override
  State<NotificationPermissionPage> createState() =>
      _NotificationPermissionPageState();
}

class _NotificationPermissionPageState extends State<NotificationPermissionPage>
    with TickerProviderStateMixin {
  late final AnimationController _bgController;
  late final AnimationController _contentController;
  late final AnimationController _bellController;
  bool _isRequesting = false;

  @override
  void initState() {
    super.initState();

    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _contentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _bellController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _redirectIfAlreadyGranted();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        _contentController.forward();
        _bellController.repeat(reverse: true);
      }
    });
  }

  Future<void> _redirectIfAlreadyGranted() async {
    final granted = await NotificationService.isPermissionGranted();
    if (!mounted || !granted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _leave();
    });
  }

  @override
  void dispose() {
    _bgController.dispose();
    _contentController.dispose();
    _bellController.dispose();
    super.dispose();
  }

  /// from=onboarding -> end of initial setup, continue to the dashboard.
  /// Pushed contextually (e.g. from=daily-log) -> pop back to where the user
  /// was. Otherwise this is the legacy pre-signup flow -> /signup.
  void _leave() {
    if (widget.from == 'onboarding') {
      context.go('/dashboard');
    } else if (widget.from != null && context.canPop()) {
      context.pop();
    } else {
      context.go('/signup');
    }
  }

  Future<void> _requestPermission() async {
    if (_isRequesting) return;

    setState(() => _isRequesting = true);
    HapticFeedback.mediumImpact();

    final granted = await NotificationService.requestPermission();

    // When arriving contextually the user is already authenticated, so the
    // fresh FCM token can be registered with the backend right away — the
    // whole point of asking at this moment. Bounded: a slow network or a
    // missing APNS token must never trap the user on this screen — the token
    // also self-registers via onTokenRefresh and on the next app start.
    if (granted && widget.from != null) {
      try {
        await NotificationService.registerTokenWithBackend()
            .timeout(const Duration(seconds: 15));
      } catch (_) {}
    }

    if (!mounted) return;
    _leave();
  }

  void _skip() {
    HapticFeedback.lightImpact();
    _leave();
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
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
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

                // Main content
                Expanded(
                  child: AnimatedBuilder(
                    animation: _contentController,
                    builder: (context, _) {
                      final t = _contentController.value;
                      final iconT = Curves.easeOutCubic.transform(
                        (t / 0.5).clamp(0.0, 1.0),
                      );
                      final titleT = Curves.easeOut.transform(
                        ((t - 0.2) / 0.4).clamp(0.0, 1.0),
                      );
                      final cardsT = Curves.easeOut.transform(
                        ((t - 0.4) / 0.5).clamp(0.0, 1.0),
                      );

                      return LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 32,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // Animated bell icon
                                    Transform.scale(
                                      scale: 0.8 + 0.2 * iconT,
                                      child: Opacity(
                                        opacity: iconT,
                                        child: AnimatedBuilder(
                                          animation: _bellController,
                                          builder: (context, _) {
                                            final wobble =
                                                math.sin(
                                                  _bellController.value *
                                                      math.pi *
                                                      2,
                                                ) *
                                                0.1;
                                            return Transform.rotate(
                                              angle: wobble,
                                              child: Container(
                                                width: 100,
                                                height: 100,
                                                decoration: BoxDecoration(
                                                  color:
                                                      accentGreen.withAlpha(25),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  Icons.notifications_rounded,
                                                  size: 48,
                                                  color: accentGreen,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 32),

                                    // Title
                                    Transform.translate(
                                      offset: Offset(0, 20 * (1 - titleT)),
                                      child: Opacity(
                                        opacity: titleT,
                                        child: Text(
                                          'Stay on Track',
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
                                      offset: Offset(0, 20 * (1 - titleT)),
                                      child: Opacity(
                                        opacity: titleT,
                                        child: Text(
                                          'Enable notifications to get the most out of EcoCue',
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

                                    const SizedBox(height: 40),

                                    // Feature cards
                                    Transform.translate(
                                      offset: Offset(0, 30 * (1 - cardsT)),
                                      child: Opacity(
                                        opacity: cardsT,
                                        child: Column(
                                          children: [
                                            _NotificationFeatureCard(
                                              icon: Icons.wb_sunny_rounded,
                                              title: 'Daily Reminders',
                                              description:
                                                  'Get gentle nudges to log your daily activities',
                                              accentGreen: accentGreen,
                                              textColor: textColor,
                                              isDark: isDark,
                                              progress: cardsT,
                                              delay: 0,
                                            ),
                                            const SizedBox(height: 12),
                                            _NotificationFeatureCard(
                                              icon: Icons.emoji_events_rounded,
                                              title: 'Challenge Updates',
                                              description:
                                                  'Know when new challenges are available',
                                              accentGreen: accentGreen,
                                              textColor: textColor,
                                              isDark: isDark,
                                              progress: cardsT,
                                              delay: 0.15,
                                            ),
                                            const SizedBox(height: 12),
                                            _NotificationFeatureCard(
                                              icon: Icons.auto_awesome_rounded,
                                              title: 'Milestone Celebrations',
                                              description:
                                                  'Celebrate your eco-friendly achievements',
                                              accentGreen: accentGreen,
                                              textColor: textColor,
                                              isDark: isDark,
                                              progress: cardsT,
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
                  ),
                ),

                // Bottom button
                Padding(
                  padding: EdgeInsets.fromLTRB(24, 16, 24, size.height * 0.05),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: _isRequesting ? null : _requestPermission,
                      style: FilledButton.styleFrom(
                        backgroundColor: accentGreen,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        disabledBackgroundColor: accentGreen.withAlpha(150),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child:
                          _isRequesting
                              ? SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation(
                                    isDark ? Colors.black : Colors.white,
                                  ),
                                ),
                              )
                              : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'Enable Notifications',
                                    style: TextStyle(
                                      fontFamily: 'Lexend',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.notifications_active_rounded,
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

class _NotificationFeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color accentGreen;
  final Color textColor;
  final bool isDark;
  final double progress;
  final double delay;

  const _NotificationFeatureCard({
    required this.icon,
    required this.title,
    required this.description,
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

    return Transform.translate(
      offset: Offset(20 * (1 - cardProgress), 0),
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
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentGreen.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentGreen, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                      description,
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: textColor.withAlpha(120),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
