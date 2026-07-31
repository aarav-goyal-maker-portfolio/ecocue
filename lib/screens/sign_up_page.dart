import 'dart:ui';

import 'package:ecohealth/services/guest_session_service.dart';
import 'package:ecohealth/widgets/sign_up_page_widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

class SignUpPage extends StatefulWidget {
  final bool isGuestConversion;

  const SignUpPage({super.key, this.isGuestConversion = false});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entryController;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);

    final accentGreen = isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
    // White text for glass effect readability
    const textColor = Colors.white;
    // Glassmorphism colors
    final cardColor = isDark
        ? Colors.white.withAlpha(20)
        : Colors.white.withAlpha(50);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Background image
            Image.asset(
              'assets/images/loginbg1.jpg',
              fit: BoxFit.cover,
            ),
            // Gradient overlay for better readability
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? [
                          Colors.black.withAlpha(120),
                          Colors.black.withAlpha(180),
                        ]
                      : [
                          Colors.black.withAlpha(80),
                          Colors.black.withAlpha(140),
                        ],
                ),
              ),
            ),
            // Content
            AnimatedBuilder(
              animation: _entryController,
              builder: (context, _) {
                final entryT = Curves.easeOut.transform(_entryController.value);

                return SafeArea(
                  child: Column(
                    children: [
                      // Header
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        child: Row(
                          children: [
                            _BackButton(
                              textColor: textColor,
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go('/welcome');
                                }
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
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // Title
                                    Transform.translate(
                                      offset: Offset(0, 20 * (1 - entryT)),
                                      child: Opacity(
                                        opacity: entryT,
                                        child: const Text(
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
                                            color: textColor.withAlpha(180),
                                            height: 1.5,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),

                                    SizedBox(height: size.height * 0.05),

                                    // Buttons card with glassmorphism
                                    Transform.translate(
                                      offset: Offset(0, 30 * (1 - entryT)),
                                      child: Opacity(
                                        opacity: entryT,
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(24),
                                          child: BackdropFilter(
                                            filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                                            child: Container(
                                              padding: const EdgeInsets.all(24),
                                              decoration: BoxDecoration(
                                                color: cardColor,
                                                borderRadius: BorderRadius.circular(24),
                                              ),
                                              child: Column(
                                                children: [
                                                  // Social sign-in buttons (side-by-side).
                                                  // Apple sign-in shows on iOS only; on Android
                                                  // Google takes the full width.
                                                  Row(
                                                    children: [
                                                      if (defaultTargetPlatform ==
                                                          TargetPlatform.iOS) ...[
                                                        Expanded(
                                                          child: CompactAppleButton(
                                                            accentGreen: accentGreen,
                                                            isDark: true,
                                                          ),
                                                        ),
                                                        const SizedBox(width: 12),
                                                      ],
                                                      Expanded(
                                                        child: CompactGoogleButton(
                                                          accentGreen: accentGreen,
                                                          isDark: true,
                                                        ),
                                                      ),
                                                    ],
                                                  ),

                                                  const SizedBox(height: 12),

                                                  // Email button
                                                  ModernEmailButton(
                                                    textColor: textColor,
                                                    accentGreen: accentGreen,
                                                    isDark: true,
                                                  ),

                                                  // Continue as Guest button (hidden for guest conversion)
                                                  if (!widget.isGuestConversion) ...[
                                                    const SizedBox(height: 16),

                                                    // Divider
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: Container(
                                                            height: 1,
                                                            color: textColor.withAlpha(30),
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
                                                              color: textColor.withAlpha(120),
                                                            ),
                                                          ),
                                                        ),
                                                        Expanded(
                                                          child: Container(
                                                            height: 1,
                                                            color: textColor.withAlpha(30),
                                                          ),
                                                        ),
                                                      ],
                                                    ),

                                                    const SizedBox(height: 16),

                                                    GestureDetector(
                                                      onTap: () async {
                                                        HapticFeedback.lightImpact();
                                                        await GuestSessionService.startGuestSession();
                                                        if (context.mounted) {
                                                          context.go('/country-selection');
                                                        }
                                                      },
                                                      child: Container(
                                                        height: 56,
                                                        decoration: BoxDecoration(
                                                          color: Colors.transparent,
                                                          borderRadius: BorderRadius.circular(16),
                                                          border: Border.all(
                                                            color: textColor.withAlpha(60),
                                                            width: 1.5,
                                                          ),
                                                        ),
                                                        child: Row(
                                                          mainAxisAlignment: MainAxisAlignment.center,
                                                          children: [
                                                            Icon(
                                                              Icons.explore_outlined,
                                                              size: 20,
                                                              color: textColor.withAlpha(200),
                                                            ),
                                                            const SizedBox(width: 12),
                                                            Text(
                                                              'Continue as Guest',
                                                              style: TextStyle(
                                                                fontFamily: 'Lexend',
                                                                fontSize: 16,
                                                                fontWeight: FontWeight.w600,
                                                                color: textColor.withAlpha(200),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Already have account (hidden for guest conversion)
                                    if (!widget.isGuestConversion) ...[
                                      SizedBox(height: size.height * 0.03),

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
                                                  color: textColor.withAlpha(180),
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
                                    ],

                                    SizedBox(height: size.height * 0.08),

                                    // Photo credit
                                    Opacity(
                                      opacity: entryT,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Photo by Jai Bhandari (',
                                            style: TextStyle(
                                              fontFamily: 'Lexend',
                                              fontSize: 11,
                                              color: textColor.withAlpha(100),
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () => launchUrl(
                                              Uri.parse('https://instagram.com/seasalt.jpeg'),
                                              mode: LaunchMode.externalApplication,
                                            ),
                                            child: Text(
                                              '@seasalt.jpeg',
                                              style: TextStyle(
                                                fontFamily: 'Lexend',
                                                fontSize: 11,
                                                color: textColor.withAlpha(150),
                                                decoration: TextDecoration.underline,
                                                decorationColor: textColor.withAlpha(150),
                                              ),
                                            ),
                                          ),
                                          Text(
                                            ')',
                                            style: TextStyle(
                                              fontFamily: 'Lexend',
                                              fontSize: 11,
                                              color: textColor.withAlpha(100),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    SizedBox(height: size.height * 0.03),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final Color textColor;
  final VoidCallback onPressed;

  const _BackButton({
    required this.textColor,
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
          color: Colors.white.withAlpha(10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withAlpha(15),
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
        style: const TextStyle(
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
