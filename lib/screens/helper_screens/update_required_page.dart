import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateRequiredPage extends StatefulWidget {
  const UpdateRequiredPage({super.key});

  // App store URLs
  static const String appStoreUrl =
      'https://apps.apple.com/us/app/ecocue/id6755603554';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.ecocue.health';

  @override
  State<UpdateRequiredPage> createState() => _UpdateRequiredPageState();
}

class _UpdateRequiredPageState extends State<UpdateRequiredPage>
    with TickerProviderStateMixin {
  late final AnimationController _bgController;
  late final AnimationController _contentController;
  late final AnimationController _iconController;
  bool _isLaunching = false;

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

    _iconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        _contentController.forward();
        _iconController.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _bgController.dispose();
    _contentController.dispose();
    _iconController.dispose();
    super.dispose();
  }

  Future<void> _openStore() async {
    if (_isLaunching) return;

    setState(() => _isLaunching = true);
    HapticFeedback.mediumImpact();

    final url = Platform.isIOS
        ? UpdateRequiredPage.appStoreUrl
        : UpdateRequiredPage.playStoreUrl;

    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      // Silently fail - user can manually open the store
    }

    if (mounted) {
      setState(() => _isLaunching = false);
    }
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
                      accentGreen
                          .withAlpha((25 + 15 * math.sin(t * math.pi * 4)).round()),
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
                // Top spacing
                const SizedBox(height: 56),

                // Main content
                Expanded(
                  child: AnimatedBuilder(
                    animation: _contentController,
                    builder: (context, _) {
                      final t = _contentController.value;
                      final iconT =
                          Curves.easeOutCubic.transform((t / 0.5).clamp(0.0, 1.0));
                      final titleT = Curves.easeOut
                          .transform(((t - 0.2) / 0.4).clamp(0.0, 1.0));
                      final cardsT = Curves.easeOut
                          .transform(((t - 0.4) / 0.5).clamp(0.0, 1.0));

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Animated update icon
                            Transform.scale(
                              scale: 0.8 + 0.2 * iconT,
                              child: Opacity(
                                opacity: iconT,
                                child: AnimatedBuilder(
                                  animation: _iconController,
                                  builder: (context, _) {
                                    final pulse = math.sin(
                                            _iconController.value * math.pi) *
                                        0.05;
                                    return Transform.scale(
                                      scale: 1.0 + pulse,
                                      child: Container(
                                        width: 100,
                                        height: 100,
                                        decoration: BoxDecoration(
                                          color: accentGreen.withAlpha(25),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.system_update_rounded,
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
                                  'Update Available',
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
                                  'A new version of EcoCue is available. Please update to continue using the app.',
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

                            // Feature cards showing what's new
                            Transform.translate(
                              offset: Offset(0, 30 * (1 - cardsT)),
                              child: Opacity(
                                opacity: cardsT,
                                child: Column(
                                  children: [
                                    _UpdateFeatureCard(
                                      icon: Icons.security_rounded,
                                      title: 'Security Improvements',
                                      description:
                                          'Stay protected with the latest security updates',
                                      accentGreen: accentGreen,
                                      textColor: textColor,
                                      isDark: isDark,
                                      progress: cardsT,
                                      delay: 0,
                                    ),
                                    const SizedBox(height: 12),
                                    _UpdateFeatureCard(
                                      icon: Icons.auto_awesome_rounded,
                                      title: 'New Features',
                                      description:
                                          'Enjoy the latest features and improvements',
                                      accentGreen: accentGreen,
                                      textColor: textColor,
                                      isDark: isDark,
                                      progress: cardsT,
                                      delay: 0.15,
                                    ),
                                    const SizedBox(height: 12),
                                    _UpdateFeatureCard(
                                      icon: Icons.speed_rounded,
                                      title: 'Performance Boost',
                                      description:
                                          'Experience a faster and smoother app',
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
                      onPressed: _isLaunching ? null : _openStore,
                      style: FilledButton.styleFrom(
                        backgroundColor: accentGreen,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        disabledBackgroundColor: accentGreen.withAlpha(150),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: _isLaunching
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
                                Text(
                                  Platform.isIOS
                                      ? 'Update on App Store'
                                      : 'Update on Play Store',
                                  style: const TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Platform.isIOS
                                      ? Icons.apple_rounded
                                      : Icons.shop_rounded,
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

class _UpdateFeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color accentGreen;
  final Color textColor;
  final bool isDark;
  final double progress;
  final double delay;

  const _UpdateFeatureCard({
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
                  isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(8),
            ),
            boxShadow: isDark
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
