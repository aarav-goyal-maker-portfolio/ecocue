import 'dart:convert';
import 'dart:ui';

import 'package:ecohealth/constants/countries.dart';
import 'package:ecohealth/constants/global_secrets.dart';
import 'package:ecohealth/services/guest_session_service.dart';
import 'package:ecohealth/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _referredByController = TextEditingController();

  String? _selectedGender;
  String? _selectedCountry;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  final List<String> _genders = ['Male', 'Female', 'Prefer not to say', 'Other'];
  final List<String> _countries = kAllCountries;

  late final AnimationController _entryController;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _loadGuestCountry();
  }

  Future<void> _loadGuestCountry() async {
    final guestCountry = await GuestSessionService.getCountry();
    if (guestCountry != null && _countries.contains(guestCountry)) {
      if (mounted) {
        setState(() => _selectedCountry = guestCountry);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _referredByController.dispose();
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
    final inputFillColor = isDark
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
                              isDark: true,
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
                              const SizedBox(height: 8),

                              // Title
                              Transform.translate(
                                offset: Offset(0, 20 * (1 - entryT)),
                                child: Opacity(
                                  opacity: entryT,
                                  child: const Text(
                                    'Create Account',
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

                              const SizedBox(height: 8),

                              // Subtitle
                              Transform.translate(
                                offset: Offset(0, 20 * (1 - entryT)),
                                child: Opacity(
                                  opacity: entryT,
                                  child: Text(
                                    'Join thousands making a difference',
                                    style: TextStyle(
                                      fontFamily: 'Lexend',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                      color: textColor.withAlpha(180),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 24),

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
                                        padding: const EdgeInsets.all(20),
                                        decoration: BoxDecoration(
                                          color: cardColor,
                                          borderRadius: BorderRadius.circular(24),
                                        ),
                                        child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    _ModernTextField(
                                      controller: _nameController,
                                      hintText: 'Full Name',
                                      icon: Icons.person_outline_rounded,
                                      textColor: textColor,
                                      accentGreen: accentGreen,
                                      isDark: isDark,
                                      fillColor: inputFillColor,
                                    ),
                                    const SizedBox(height: 14),
                                    _ModernTextField(
                                      controller: _emailController,
                                      hintText: 'Email',
                                      icon: Icons.email_outlined,
                                      keyboardType: TextInputType.emailAddress,
                                      textColor: textColor,
                                      accentGreen: accentGreen,
                                      isDark: isDark,
                                      fillColor: inputFillColor,
                                    ),
                                    const SizedBox(height: 14),
                                    _ModernTextField(
                                      controller: _passwordController,
                                      hintText: 'Password',
                                      icon: Icons.lock_outline_rounded,
                                      obscureText: _obscurePassword,
                                      textColor: textColor,
                                      accentGreen: accentGreen,
                                      isDark: isDark,
                                      fillColor: inputFillColor,
                                      suffixIcon: GestureDetector(
                                        onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                                        child: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                          size: 20,
                                          color: textColor.withAlpha(150),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    _ModernTextField(
                                      controller: _confirmPasswordController,
                                      hintText: 'Confirm Password',
                                      icon: Icons.lock_outline_rounded,
                                      obscureText: _obscureConfirmPassword,
                                      textColor: textColor,
                                      accentGreen: accentGreen,
                                      isDark: isDark,
                                      fillColor: inputFillColor,
                                      suffixIcon: GestureDetector(
                                        onTap: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                                        child: Icon(
                                          _obscureConfirmPassword
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                          size: 20,
                                          color: textColor.withAlpha(150),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    _ModernDropdown(
                                      value: _selectedGender,
                                      hintText: 'Gender',
                                      items: _genders,
                                      onChanged: (v) => setState(() => _selectedGender = v),
                                      textColor: textColor,
                                      accentGreen: accentGreen,
                                      isDark: isDark,
                                      fillColor: inputFillColor,
                                    ),
                                    const SizedBox(height: 14),
                                    _ModernDropdown(
                                      value: _selectedCountry,
                                      hintText: 'Country',
                                      items: _countries,
                                      onChanged: (v) => setState(() => _selectedCountry = v),
                                      textColor: textColor,
                                      accentGreen: accentGreen,
                                      isDark: isDark,
                                      fillColor: inputFillColor,
                                    ),
                                    const SizedBox(height: 14),
                                    _ModernTextField(
                                      controller: _referredByController,
                                      hintText: 'Referral Code (Optional)',
                                      icon: Icons.card_giftcard_outlined,
                                      textColor: textColor,
                                      accentGreen: accentGreen,
                                      isDark: isDark,
                                      fillColor: inputFillColor,
                                    ),
                                    const SizedBox(height: 24),
                                    _RegisterButton(
                                      isLoading: _isLoading,
                                      accentGreen: accentGreen,
                                      isDark: isDark,
                                      onPressed: _register,
                                    ),
                                  ],
                                ),
                              ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                              const SizedBox(height: 20),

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

                              SizedBox(height: size.height * 0.02),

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

  String? _validatePassword(String password) {
    if (password.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (!RegExp(r'[a-z]').hasMatch(password)) {
      return 'Password must contain at least 1 lowercase letter';
    }
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return 'Password must contain at least 1 uppercase letter';
    }
    if (!RegExp(r'\d').hasMatch(password)) {
      return 'Password must contain at least 1 number';
    }
    if (!RegExp(r'[!@#$%^&*]').hasMatch(password)) {
      return 'Password must contain at least 1 special character (!@#\$%^&*)';
    }
    return null;
  }

  String? _validateName(String name) {
    if (name.length < 3) {
      return 'Name must be at least 3 characters';
    }
    if (name.length > 20) {
      return 'Name cannot exceed 20 characters';
    }
    return null;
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

  Future<void> _register() async {
    HapticFeedback.mediumImpact();

    // Validate required fields
    if (_nameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        _confirmPasswordController.text.isEmpty ||
        _selectedGender == null ||
        _selectedCountry == null) {
      _showSnackBar('Please fill in all required fields', isError: true);
      return;
    }

    // Validate name length
    final nameError = _validateName(_nameController.text.trim());
    if (nameError != null) {
      _showSnackBar(nameError, isError: true);
      return;
    }

    // Validate email format
    if (!RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,}$').hasMatch(_emailController.text.trim())) {
      _showSnackBar('Please enter a valid email address', isError: true);
      return;
    }

    // Validate password requirements
    final passwordError = _validatePassword(_passwordController.text);
    if (passwordError != null) {
      _showSnackBar(passwordError, isError: true);
      return;
    }

    // Check if passwords match
    if (_passwordController.text != _confirmPasswordController.text) {
      _showSnackBar('Passwords do not match', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? fcmToken;
      try {
        fcmToken = await NotificationService.getToken();
      } catch (_) {
        fcmToken = null;
      }
      final Map<String, dynamic> requestBody = {
        "email": _emailController.text.trim(),
        "password": _passwordController.text,
        "name": _nameController.text.trim(),
        "gender": _selectedGender,
        "country": _selectedCountry,
        "role": "user",
      };

      if (fcmToken != null && fcmToken.isNotEmpty) {
        requestBody["fcmToken"] = fcmToken;
      }

      if (_referredByController.text.trim().isNotEmpty) {
        requestBody['referredBy'] = _referredByController.text.trim();
      }

      final response = await http.post(
        Uri.parse(GlobalSecrets.backendUrlSignUp),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      );

      if (!mounted) return;

      final responseData = json.decode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (responseData['success'] == true) {
          _showSnackBar(responseData['message'] ?? 'Registration successful!');
          context.go('/email-verification?email=${Uri.encodeComponent(_emailController.text.trim())}&password=${Uri.encodeComponent(_passwordController.text)}');
        } else {
          _showSnackBar(
            responseData['message'] ?? 'Registration failed. Please try again.',
            isError: true,
          );
        }
      } else {
        _showSnackBar(
          responseData['message'] ?? 'Registration failed. Please try again.',
          isError: true,
        );
      }
    } on FormatException {
      _showSnackBar('Invalid response from server', isError: true);
    } on http.ClientException {
      _showSnackBar('Network error. Please check your connection.', isError: true);
    } catch (e) {
      _showSnackBar('An unexpected error occurred', isError: true);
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

class _ModernTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final bool obscureText;
  final TextInputType keyboardType;
  final Widget? suffixIcon;
  final Color textColor;
  final Color accentGreen;
  final bool isDark;
  final Color? fillColor;

  const _ModernTextField({
    required this.controller,
    required this.hintText,
    required this.icon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.suffixIcon,
    required this.textColor,
    required this.accentGreen,
    required this.isDark,
    this.fillColor,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: TextStyle(
        fontFamily: 'Lexend',
        color: textColor,
        fontSize: 15,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          fontFamily: 'Lexend',
          color: textColor.withAlpha(100),
          fontSize: 15,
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
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Colors.white.withAlpha(60),
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Colors.white.withAlpha(60),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: accentGreen,
            width: 2,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
      ),
    );
  }
}

class _ModernDropdown extends StatelessWidget {
  final String? value;
  final String hintText;
  final List<String> items;
  final Function(String?) onChanged;
  final Color textColor;
  final Color accentGreen;
  final bool isDark;
  final Color? fillColor;

  const _ModernDropdown({
    required this.value,
    required this.hintText,
    required this.items,
    required this.onChanged,
    required this.textColor,
    required this.accentGreen,
    required this.isDark,
    this.fillColor,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      onChanged: onChanged,
      dropdownColor: const Color(0xFF2A2A2A),
      hint: Text(
        hintText,
        style: TextStyle(
          fontFamily: 'Lexend',
          color: textColor.withAlpha(100),
          fontSize: 15,
        ),
      ),
      style: TextStyle(
        fontFamily: 'Lexend',
        color: textColor,
        fontSize: 15,
      ),
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        color: textColor.withAlpha(150),
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: fillColor ?? (isDark ? Colors.white.withAlpha(8) : Colors.black.withAlpha(5)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Colors.white.withAlpha(60),
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Colors.white.withAlpha(60),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: accentGreen,
            width: 2,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
      ),
      items: items.map((String item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(item),
        );
      }).toList(),
    );
  }
}

class _RegisterButton extends StatelessWidget {
  final bool isLoading;
  final Color accentGreen;
  final bool isDark;
  final VoidCallback onPressed;

  const _RegisterButton({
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
                    'Creating account...',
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
                    Icons.how_to_reg_rounded,
                    size: 20,
                    color: isDark ? Colors.black : Colors.white,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Create Account',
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
