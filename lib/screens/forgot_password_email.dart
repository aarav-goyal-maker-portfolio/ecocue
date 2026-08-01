import 'dart:convert';
import 'dart:math' as math;

import 'package:ecohealth/constants/global_secrets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/services/timed_http.dart' as http;

class ForgotPasswordEmailSentPage extends StatefulWidget {
  const ForgotPasswordEmailSentPage({super.key});

  @override
  State<ForgotPasswordEmailSentPage> createState() =>
      _ForgotPasswordEmailSentPageState();
}

class _ForgotPasswordEmailSentPageState
    extends State<ForgotPasswordEmailSentPage> with TickerProviderStateMixin {
  bool _isLoading = true;
  String _message = '';
  bool _isSuccess = false;
  String? _email;

  late final AnimationController _entryController;
  late final AnimationController _pulseController;
  late final AnimationController _floatController;

  @override
  void initState() {
    super.initState();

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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sendPasswordResetEmail();
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    _pulseController.dispose();
    _floatController.dispose();
    super.dispose();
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

  Future<void> _sendPasswordResetEmail() async {
    try {
      final String? email = GoRouterState.of(context).extra as String?;
      _email = email;

      if (email == null || email.isEmpty) {
        setState(() {
          _isLoading = false;
          _isSuccess = false;
          _message = 'Email address is required';
        });
        return;
      }

      final response = await http.post(
        Uri.parse(GlobalSecrets.backendResetPassword),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email}),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        setState(() {
          _isLoading = false;
          _isSuccess = true;
          _message = responseData['message'] ??
              'Password reset instructions have been sent to your email.';
        });
      } else {
        final errorData = json.decode(response.body);
        setState(() {
          _isLoading = false;
          _isSuccess = false;
          _message = errorData['message'] ??
              'Failed to send password reset email. Please try again.';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isSuccess = false;
        _message = 'Network error. Please check your connection and try again.';
      });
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
        animation: Listenable.merge(
            [_entryController, _pulseController, _floatController]),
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
                          horizontal: 20, vertical: 12),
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
                            SizedBox(height: size.height * 0.08),

                            // Animated Icon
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
                                          (_isLoading
                                                  ? accentGreen
                                                  : (_isSuccess
                                                      ? accentGreen
                                                      : Colors.red))
                                              .withAlpha(40),
                                          (_isLoading
                                                  ? accentGreen
                                                  : (_isSuccess
                                                      ? accentGreen
                                                      : Colors.red))
                                              .withAlpha(10),
                                          Colors.transparent,
                                        ],
                                        stops: const [0.3, 0.6, 1.0],
                                      ),
                                    ),
                                    child: Center(
                                      child: _isLoading
                                          ? SizedBox(
                                              width: 50,
                                              height: 50,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 3,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                        Color>(accentGreen),
                                              ),
                                            )
                                          : Container(
                                              width: 80,
                                              height: 80,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: (_isSuccess
                                                        ? accentGreen
                                                        : Colors.red)
                                                    .withAlpha(30),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: (_isSuccess
                                                            ? accentGreen
                                                            : Colors.red)
                                                        .withAlpha(
                                                            (30 + 20 * pulseT)
                                                                .toInt()),
                                                    blurRadius: 20 + 10 * pulseT,
                                                    spreadRadius: 5 * pulseT,
                                                  ),
                                                ],
                                              ),
                                              child: Icon(
                                                _isSuccess
                                                    ? Icons.mark_email_read_outlined
                                                    : Icons.error_outline_rounded,
                                                size: 36,
                                                color: _isSuccess
                                                    ? accentGreen
                                                    : Colors.red,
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
                                  _isLoading
                                      ? 'Sending Reset Email...'
                                      : (_isSuccess
                                          ? 'Email Sent!'
                                          : 'Something Went Wrong'),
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

                            // Email display
                            if (_email != null && _isSuccess)
                              Transform.translate(
                                offset: Offset(0, 20 * (1 - entryT)),
                                child: Opacity(
                                  opacity: entryT,
                                  child: Column(
                                    children: [
                                      Text(
                                        'Sent to',
                                        style: TextStyle(
                                          fontFamily: 'Lexend',
                                          fontSize: 14,
                                          fontWeight: FontWeight.w400,
                                          color: textColor.withAlpha(150),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _email!,
                                        style: TextStyle(
                                          fontFamily: 'Lexend',
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: accentGreen,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            const SizedBox(height: 24),

                            // Message Card
                            if (!_isLoading)
                              Transform.translate(
                                offset: Offset(0, 30 * (1 - entryT)),
                                child: Opacity(
                                  opacity: entryT,
                                  child: Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white.withAlpha(8)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(20),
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
                                    child: Text(
                                      _message,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'Lexend',
                                        fontSize: 14,
                                        color: textColor.withAlpha(200),
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                            const SizedBox(height: 32),

                            // Try Again Button (only on error)
                            if (!_isLoading && !_isSuccess)
                              Transform.translate(
                                offset: Offset(0, 30 * (1 - entryT)),
                                child: Opacity(
                                  opacity: entryT,
                                  child: _ActionButton(
                                    label: 'Try Again',
                                    accentGreen: accentGreen,
                                    isDark: isDark,
                                    isPrimary: true,
                                    onPressed: () {
                                      HapticFeedback.mediumImpact();
                                      setState(() {
                                        _isLoading = true;
                                      });
                                      _sendPasswordResetEmail();
                                    },
                                  ),
                                ),
                              ),

                            if (!_isLoading && !_isSuccess)
                              const SizedBox(height: 14),

                            // Back to Login Button
                            if (!_isLoading)
                              Transform.translate(
                                offset: Offset(0, 30 * (1 - entryT)),
                                child: Opacity(
                                  opacity: entryT,
                                  child: _ActionButton(
                                    label: 'Back to Login',
                                    accentGreen: accentGreen,
                                    isDark: isDark,
                                    isPrimary: _isSuccess,
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      context.pop();
                                    },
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
      Size size, Color accentGreen, double floatT) {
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
          color: isDark ? Colors.white.withAlpha(10) : Colors.black.withAlpha(5),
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

class _ActionButton extends StatelessWidget {
  final String label;
  final Color accentGreen;
  final bool isDark;
  final bool isPrimary;
  final VoidCallback onPressed;

  const _ActionButton({
    required this.label,
    required this.accentGreen,
    required this.isDark,
    required this.isPrimary,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          gradient: isPrimary
              ? LinearGradient(
                  colors: [
                    accentGreen,
                    accentGreen.withAlpha(220),
                  ],
                )
              : null,
          color: isPrimary
              ? null
              : (isDark
                  ? Colors.white.withAlpha(10)
                  : Colors.black.withAlpha(5)),
          borderRadius: BorderRadius.circular(16),
          border: isPrimary
              ? null
              : Border.all(
                  color: accentGreen.withAlpha(60),
                  width: 1.5,
                ),
          boxShadow: isPrimary
              ? [
                  BoxShadow(
                    color: accentGreen.withAlpha(50),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isPrimary
                  ? (isDark ? Colors.black : Colors.white)
                  : accentGreen,
            ),
          ),
        ),
      ),
    );
  }
}
