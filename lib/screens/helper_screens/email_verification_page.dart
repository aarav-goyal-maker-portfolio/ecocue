import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:ecohealth/constants/global_secrets.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:ecohealth/services/notification_service.dart';
import 'package:ecohealth/services/guest_session_service.dart';
import 'package:ecohealth/services/onboarding_service.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/provider/user_profile_provider.dart';
import 'package:provider/provider.dart';
import 'package:ecohealth/services/api_service.dart';

class EmailVerificationPage extends StatefulWidget {
  final String email;
  final String password;

  const EmailVerificationPage({
    super.key,
    required this.email,
    required this.password,
  });

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage>
    with TickerProviderStateMixin {
  int _countdown = 60;
  bool _canResend = false;
  Timer? _timer;
  bool _isResending = false;
  bool _isChecking = false;
  String? _errorMessage;

  late final AnimationController _entryController;
  late final AnimationController _pulseController;
  late final AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _startCountdown();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _entryController.dispose();
    _pulseController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    setState(() {
      _countdown = 60;
      _canResend = false;
    });

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 0) {
        setState(() {
          _countdown--;
        });
      } else {
        setState(() {
          _canResend = true;
        });
        timer.cancel();
      }
    });
  }

  void _showSnackBar(String message, {bool isError = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentGreen =
        isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'Lexend')),
        backgroundColor: isError ? Colors.red.shade600 : accentGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: Duration(seconds: isError ? 3 : 2),
      ),
    );
  }

  Future<void> _checkVerificationAndContinue() async {
    HapticFeedback.mediumImpact();

    // Capture providers before async gaps
    final ecoPointsProvider = context.read<EcoPointsProvider>();
    final userProfileProvider = context.read<UserProfileProvider>();

    setState(() {
      _isChecking = true;
      _errorMessage = null;
    });

    try {
      String? fcmToken;
      try {
        fcmToken = await NotificationService.getToken();
      } catch (_) {
        fcmToken = null;
      }
      final response = await http.post(
        Uri.parse(GlobalSecrets.backendUrlLogin),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': widget.email,
          'password': widget.password,
          if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
        }),
      );

      if (!mounted) return;

      final responseData = json.decode(response.body);

      if (response.statusCode == 200) {
        if (responseData['success'] == true && responseData['data'] != null) {
          final data = responseData['data'];

          final currentTimestamp =
              DateTime.now().millisecondsSinceEpoch ~/ 1000;
          final expiresIn = data['expiresIn'] as int? ?? 3600;

          await TokenManager.saveTokens(
            accessToken: data['accessToken'],
            refreshToken: data['refreshToken'],
            userData: data['user'],
            expiresAt: currentTimestamp + expiresIn,
          );

          if (!mounted) return;
          await Provider.of<AuthProvider>(context, listen: false).signIn();

          // Refresh EcoPoints and UserProfile data after login (await both)
          await Future.wait([
            ecoPointsProvider.refreshProfile(forceRefresh: true),
            userProfileProvider.refreshProfile(forceRefresh: true),
          ]);

          // Precache profile picture if available
          final profilePictureUrl = userProfileProvider.profilePictureUrl;
          if (mounted && profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
            precacheImage(NetworkImage(profilePictureUrl), context).catchError((_) {});
          }

          final userData = data['user'];

          if (!mounted) return;

          // Check if there's guest survey data to migrate
          final hasGuestData = await GuestSessionService.hasCompletedSurvey();
          if (hasGuestData) {
            final migrated = await OnboardingService.migrateGuestData();
            if (migrated) {
              // Refresh providers again after migration to get updated ecopoints and profile
              await Future.wait([
                ecoPointsProvider.refreshProfile(forceRefresh: true),
                userProfileProvider.refreshProfile(forceRefresh: true),
              ]);

              _showSnackBar('Welcome to EcoCue, ${userData['name']}! Your data has been saved.');
              if (mounted) {
                context.go('/dashboard');
              }
              return;
            }
          }

          _showSnackBar('Welcome to EcoCue, ${userData['name']}!');

          if (mounted) {
            context.go('/survey');
          }
        }
      } else if (response.statusCode == 400) {
        final errorData = responseData['errors'] as Map<String, dynamic>?;
        if (errorData != null && errorData['emailVerified'] == false) {
          setState(() {
            _errorMessage =
                errorData['message'] as String? ??
                'Email not verified yet. Please check your inbox.';
          });
        } else {
          setState(() {
            _errorMessage =
                responseData['message'] ?? 'Please verify your email first.';
          });
        }
      } else {
        setState(() {
          _errorMessage =
              responseData['message'] ?? 'An error occurred. Please try again.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Network error. Please check your connection.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
  }

  Future<void> _resendVerificationEmail() async {
    if (!_canResend || _isResending) return;

    HapticFeedback.lightImpact();

    setState(() {
      _isResending = true;
    });

    try {
      final response = await http.post(
        Uri.parse(
          '${ApiService.baseUrl}/api/auth/resend-verification-email',
        ),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': widget.email}),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          _showSnackBar('Verification email sent!');
          _startCountdown();
        }
      } else {
        if (mounted) {
          _showSnackBar('Failed to resend. Please try again.', isError: true);
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(
          'Network error. Please check your connection.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isResending = false;
        });
      }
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
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _entryController,
          _pulseController,
          _floatController,
        ]),
        builder: (context, _) {
          final entryT = Curves.easeOut.transform(_entryController.value);
          final pulseT = Curves.easeInOut.transform(_pulseController.value);
          final floatT = Curves.easeInOut.transform(_floatController.value);

          return Stack(
            children: [
              // Floating particles background
              ..._buildFloatingParticles(size, accentGreen, floatT),

              SafeArea(
                child: Column(
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          _BackButton(
                            textColor: textColor,
                            isDark: isDark,
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              context.go('/signup');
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

                            // Animated Email Icon
                            Transform.translate(
                              offset: Offset(0, 30 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: Transform.translate(
                                  offset: Offset(0, 6 * floatT - 3),
                                  child: Container(
                                    width: 120,
                                    height: 120,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          accentGreen.withAlpha(40),
                                          accentGreen.withAlpha(10),
                                          Colors.transparent,
                                        ],
                                        stops: const [0.3, 0.6, 1.0],
                                      ),
                                    ),
                                    child: Center(
                                      child: Container(
                                        width: 80,
                                        height: 80,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: accentGreen.withAlpha(30),
                                          boxShadow: [
                                            BoxShadow(
                                              color: accentGreen.withAlpha(
                                                (30 + 20 * pulseT).toInt(),
                                              ),
                                              blurRadius: 20 + 10 * pulseT,
                                              spreadRadius: 5 * pulseT,
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          Icons.mark_email_unread_outlined,
                                          size: 36,
                                          color: accentGreen,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 32),

                            // Title
                            Transform.translate(
                              offset: Offset(0, 20 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: Text(
                                  'Check Your Email',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    color: textColor,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Subtitle with email
                            Transform.translate(
                              offset: Offset(0, 20 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: Column(
                                  children: [
                                    Text(
                                      "We've sent a verification link to",
                                      style: TextStyle(
                                        fontFamily: 'Lexend',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w400,
                                        color: textColor.withAlpha(150),
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      widget.email,
                                      style: TextStyle(
                                        fontFamily: 'Lexend',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: accentGreen,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 28),

                            // Instructions Card
                            Transform.translate(
                              offset: Offset(0, 30 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color:
                                        isDark
                                            ? Colors.white.withAlpha(8)
                                            : Colors.white,
                                    borderRadius: BorderRadius.circular(20),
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
                                                color: Colors.black.withAlpha(
                                                  10,
                                                ),
                                                blurRadius: 30,
                                                offset: const Offset(0, 10),
                                              ),
                                            ],
                                  ),
                                  child: Column(
                                    children: [
                                      _InstructionRow(
                                        icon: Icons.touch_app_outlined,
                                        text: 'Click the link in your email',
                                        textColor: textColor,
                                        accentGreen: accentGreen,
                                      ),
                                      const SizedBox(height: 14),
                                      _InstructionRow(
                                        icon: Icons.folder_outlined,
                                        text: "Check spam if you don't see it",
                                        textColor: textColor,
                                        accentGreen: accentGreen,
                                      ),
                                      const SizedBox(height: 14),
                                      _InstructionRow(
                                        icon: Icons.arrow_back_outlined,
                                        text:
                                            'Come back and tap the button below',
                                        textColor: textColor,
                                        accentGreen: accentGreen,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Error Message
                            if (_errorMessage != null)
                              Transform.translate(
                                offset: Offset(0, 20 * (1 - entryT)),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  margin: const EdgeInsets.only(bottom: 16),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withAlpha(20),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.red.withAlpha(80),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.error_outline_rounded,
                                        color: Colors.red.shade400,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _errorMessage!,
                                          style: TextStyle(
                                            fontFamily: 'Lexend',
                                            fontSize: 13,
                                            color: Colors.red.shade400,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            // Continue Button
                            Transform.translate(
                              offset: Offset(0, 30 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: _ActionButton(
                                  label: "I've Verified My Email",
                                  isLoading: _isChecking,
                                  loadingLabel: 'Checking...',
                                  accentGreen: accentGreen,
                                  isDark: isDark,
                                  onPressed: _checkVerificationAndContinue,
                                  isPrimary: true,
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Resend Button
                            Transform.translate(
                              offset: Offset(0, 30 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: _ActionButton(
                                  label:
                                      _canResend
                                          ? 'Resend Email'
                                          : 'Resend in ${_countdown}s',
                                  isLoading: _isResending,
                                  loadingLabel: 'Sending...',
                                  accentGreen: accentGreen,
                                  isDark: isDark,
                                  onPressed:
                                      _canResend
                                          ? _resendVerificationEmail
                                          : null,
                                  isPrimary: false,
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Back to Sign Up
                            Transform.translate(
                              offset: Offset(0, 20 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: GestureDetector(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    context.go('/signup');
                                  },
                                  child: Text(
                                    'Back to Sign Up',
                                    style: TextStyle(
                                      fontFamily: 'Lexend',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: textColor.withAlpha(150),
                                      decoration: TextDecoration.underline,
                                      decorationColor: textColor.withAlpha(100),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            SizedBox(height: size.height * 0.04),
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

  List<Widget> _buildFloatingParticles(
    Size size,
    Color accentGreen,
    double floatT,
  ) {
    final particles = <Widget>[];
    final random = math.Random(42);

    for (int i = 0; i < 8; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height * 0.6 + size.height * 0.2;
      final particleSize = 4.0 + random.nextDouble() * 6;
      final offset = (random.nextDouble() - 0.5) * 30;

      particles.add(
        Positioned(
          left: x,
          top: y + offset * floatT,
          child: Container(
            width: particleSize,
            height: particleSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accentGreen.withAlpha(20 + (10 * floatT).toInt()),
            ),
          ),
        ),
      );
    }

    return particles;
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
          color:
              isDark ? Colors.white.withAlpha(10) : Colors.black.withAlpha(5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color:
                isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(8),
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

class _InstructionRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color textColor;
  final Color accentGreen;

  const _InstructionRow({
    required this.icon,
    required this.text,
    required this.textColor,
    required this.accentGreen,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: accentGreen.withAlpha(20),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: accentGreen),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: textColor.withAlpha(200),
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final String loadingLabel;
  final bool isLoading;
  final Color accentGreen;
  final bool isDark;
  final VoidCallback? onPressed;
  final bool isPrimary;

  const _ActionButton({
    required this.label,
    required this.loadingLabel,
    required this.isLoading,
    required this.accentGreen,
    required this.isDark,
    required this.onPressed,
    required this.isPrimary,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null && !isLoading;

    return GestureDetector(
      onTap: isEnabled ? onPressed : null,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          gradient:
              isPrimary
                  ? LinearGradient(
                    colors: [
                      isEnabled ? accentGreen : accentGreen.withAlpha(100),
                      isEnabled
                          ? accentGreen.withAlpha(220)
                          : accentGreen.withAlpha(80),
                    ],
                  )
                  : null,
          color:
              isPrimary
                  ? null
                  : (isEnabled
                      ? (isDark
                          ? Colors.white.withAlpha(10)
                          : Colors.black.withAlpha(5))
                      : (isDark
                          ? Colors.white.withAlpha(5)
                          : Colors.black.withAlpha(3))),
          borderRadius: BorderRadius.circular(16),
          border:
              isPrimary
                  ? null
                  : Border.all(
                    color:
                        isEnabled
                            ? accentGreen.withAlpha(60)
                            : accentGreen.withAlpha(30),
                    width: 1.5,
                  ),
          boxShadow:
              isPrimary && isEnabled
                  ? [
                    BoxShadow(
                      color: accentGreen.withAlpha(50),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ]
                  : null,
        ),
        child:
            isLoading
                ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isPrimary
                              ? (isDark ? Colors.black : Colors.white)
                              : accentGreen,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      loadingLabel,
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color:
                            isPrimary
                                ? (isDark ? Colors.black : Colors.white)
                                : accentGreen,
                      ),
                    ),
                  ],
                )
                : Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color:
                          isPrimary
                              ? (isDark ? Colors.black : Colors.white)
                              : (isEnabled
                                  ? accentGreen
                                  : accentGreen.withAlpha(100)),
                    ),
                  ),
                ),
      ),
    );
  }
}
