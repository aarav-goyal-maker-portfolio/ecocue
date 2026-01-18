import 'dart:convert';
import 'dart:ui';

import 'package:ecohealth/constants/global_secrets.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/provider/user_profile_provider.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:ecohealth/services/notification_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _isLoading = false;
  bool _obscurePassword = true;

  late final AnimationController _entryController;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _entryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);

    final accentGreen = isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
    // Text is white in both modes since we have a dark image background
    const textColor = Colors.white;
    // Card colors adapt to theme for readability
    // Glassmorphism colors
    final cardColor = isDark
        ? Colors.white.withAlpha(20)
        : Colors.white.withAlpha(50);
    final inputFillColor = isDark
        ? Colors.white.withAlpha(20)
        : Colors.white.withAlpha(50);
    // White text for glass effect readability
    const cardTextColor = Colors.white;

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
                            isDark: true, // Always use dark style for glass effect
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
                            SizedBox(height: size.height * 0.06),

                            // Title
                            Transform.translate(
                              offset: Offset(0, 20 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: const Text(
                                  'Welcome Back',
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

                            const SizedBox(height: 8),

                            // Subtitle
                            Transform.translate(
                              offset: Offset(0, 20 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: Text(
                                  'Sign in to continue your\nsustainable journey',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w400,
                                    color: textColor.withAlpha(200),
                                    height: 1.5,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),

                            SizedBox(height: size.height * 0.05),

                            // Form card with glassmorphism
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
                                      child: Form(
                                    key: _formKey,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        // Email field
                                        _ModernTextField(
                                          controller: _emailController,
                                          focusNode: _emailFocus,
                                          hintText: 'Email',
                                          icon: Icons.email_outlined,
                                          keyboardType: TextInputType.emailAddress,
                                          textInputAction: TextInputAction.next,
                                          textColor: cardTextColor,
                                          accentGreen: accentGreen,
                                          isDark: isDark,
                                          fillColor: inputFillColor,
                                          onSubmitted: (_) {
                                            FocusScope.of(context).requestFocus(_passwordFocus);
                                          },
                                        ),

                                        const SizedBox(height: 16),

                                        // Password field
                                        _ModernTextField(
                                          controller: _passwordController,
                                          focusNode: _passwordFocus,
                                          hintText: 'Password',
                                          icon: Icons.lock_outline_rounded,
                                          obscureText: _obscurePassword,
                                          textInputAction: TextInputAction.done,
                                          textColor: cardTextColor,
                                          accentGreen: accentGreen,
                                          isDark: isDark,
                                          fillColor: inputFillColor,
                                          suffixIcon: GestureDetector(
                                            onTap: () {
                                              setState(() {
                                                _obscurePassword = !_obscurePassword;
                                              });
                                            },
                                            child: Icon(
                                              _obscurePassword
                                                  ? Icons.visibility_off_outlined
                                                  : Icons.visibility_outlined,
                                              size: 20,
                                              color: cardTextColor.withAlpha(150),
                                            ),
                                          ),
                                          onSubmitted: (_) => _signIn(),
                                        ),

                                        const SizedBox(height: 12),

                                        // Forgot password
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: GestureDetector(
                                            onTap: _handleForgotPassword,
                                            child: Text(
                                              'Forgot Password?',
                                              style: TextStyle(
                                                fontFamily: 'Lexend',
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: accentGreen,
                                              ),
                                            ),
                                          ),
                                        ),

                                        const SizedBox(height: 24),

                                        // Sign in button
                                        _SignInButton(
                                          isLoading: _isLoading,
                                          accentGreen: accentGreen,
                                          isDark: isDark,
                                          onPressed: _signIn,
                                        ),
                                      ],
                                    ),
                                  ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            SizedBox(height: size.height * 0.03),

                            // Don't have account
                            Transform.translate(
                              offset: Offset(0, 20 * (1 - entryT)),
                              child: Opacity(
                                opacity: entryT,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      "Don't have an account? ",
                                      style: TextStyle(
                                        fontFamily: 'Lexend',
                                        fontSize: 14,
                                        color: textColor.withAlpha(200),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () {
                                        HapticFeedback.lightImpact();
                                        context.push('/signup');
                                      },
                                      child: Text(
                                        'Sign up',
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

  void _handleForgotPassword() {
    HapticFeedback.lightImpact();
    final String email = _emailController.text.trim();

    if (email.isEmpty) {
      _showSnackBar('Please enter your email address', isError: true);
      return;
    }

    context.push('/forgot-password', extra: email);
  }

  void _showSnackBar(String message, {bool isError = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentGreen = isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: 'Lexend'),
        ),
        backgroundColor: isError ? Colors.red.shade600 : accentGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: Duration(seconds: isError ? 3 : 2),
      ),
    );
  }

  Future<void> _signIn() async {
    HapticFeedback.mediumImpact();

    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showSnackBar('Please fill in all fields', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    // Capture providers before async gaps
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final ecoPointsProvider = context.read<EcoPointsProvider>();
    final userProfileProvider = context.read<UserProfileProvider>();

    try {
      String? fcmToken;
      try {
        fcmToken = await NotificationService.getToken();
      } catch (_) {
        fcmToken = null;
      }
      final requestBody = <String, dynamic>{
        "email": _emailController.text.trim(),
        "password": _passwordController.text,
        if (fcmToken != null && fcmToken.isNotEmpty) "fcmToken": fcmToken,
      };

      final response = await http.post(
        Uri.parse(GlobalSecrets.backendUrlLogin),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          ...requestBody,
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        if (responseData['success'] == true && responseData['data'] != null) {
          final data = responseData['data'];
          final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          final expiresIn = data['expiresIn'] as int? ?? 3600;

          await TokenManager.saveTokens(
            accessToken: data['accessToken'],
            refreshToken: data['refreshToken'],
            userData: data['user'],
            expiresAt: currentTimestamp + expiresIn,
          );

          if (!mounted) return;
          await authProvider.signIn();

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
          _showSnackBar('Welcome back, ${userData['name']}!');

          if (mounted) {
            context.go('/survey');
          }
        } else {
          _showSnackBar(
            responseData['message'] ?? 'Sign in failed. Please try again.',
            isError: true,
          );
        }
      } else if (response.statusCode == 401) {
        _showSnackBar('Invalid email or password', isError: true);
      } else {
        try {
          final responseData = json.decode(response.body);
          _showSnackBar(
            responseData['message'] ?? 'Sign in failed',
            isError: true,
          );
        } catch (_) {
          _showSnackBar('Sign in failed. Status: ${response.statusCode}', isError: true);
        }
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Network error. Please check your connection.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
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

class _ModernTextField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final IconData icon;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final Widget? suffixIcon;
  final Function(String)? onSubmitted;
  final Color textColor;
  final Color accentGreen;
  final bool isDark;
  final Color? fillColor;

  const _ModernTextField({
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.icon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.done,
    this.suffixIcon,
    this.onSubmitted,
    required this.textColor,
    required this.accentGreen,
    required this.isDark,
    this.fillColor,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted,
      style: TextStyle(
        fontFamily: 'Lexend',
        color: textColor,
        fontSize: 16,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          fontFamily: 'Lexend',
          color: textColor.withAlpha(100),
          fontSize: 16,
        ),
        prefixIcon: Icon(
          icon,
          size: 20,
          color: textColor.withAlpha(150),
        ),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: fillColor ?? (isDark ? Colors.white.withAlpha(8) : Colors.black.withAlpha(5)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withAlpha(60),
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withAlpha(60),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: accentGreen,
            width: 2,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
      ),
    );
  }
}

class _SignInButton extends StatelessWidget {
  final bool isLoading;
  final Color accentGreen;
  final bool isDark;
  final VoidCallback onPressed;

  const _SignInButton({
    required this.isLoading,
    required this.accentGreen,
    required this.isDark,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              accentGreen,
              accentGreen.withAlpha(220),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: accentGreen.withAlpha(50),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: isLoading
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isDark ? Colors.black : Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Signing in...',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.login_rounded,
                    size: 20,
                    color: isDark ? Colors.black : Colors.white,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Sign In',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
