import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/constants/global_secrets.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:provider/provider.dart';

class EmailVerificationPage extends StatefulWidget {
  final String email;
  final String password;
  
  const EmailVerificationPage({super.key, required this.email, required this.password});

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage> {
  int _countdown = 60;
  bool _canResend = false;
  Timer? _timer;
  bool _isResending = false;
  bool _isChecking = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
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

  Future<void> _checkVerificationAndContinue() async {
    setState(() {
      _isChecking = true;
      _errorMessage = null;
    });

    try {
      final response = await http.post(
        Uri.parse(GlobalSecrets.backendUrlLogin),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'email': widget.email,
          'password': widget.password,
        }),
      );

      if (!mounted) return;

      final responseData = json.decode(response.body);

      if (response.statusCode == 200) {
        // Email is verified, proceed with login
        if (responseData['success'] == true && responseData['data'] != null) {
          final data = responseData['data'];

          // Store tokens and user data using TokenManager
          final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          final expiresIn = data['expiresIn'] as int? ?? 3600;

          await TokenManager.saveTokens(
            accessToken: data['accessToken'],
            refreshToken: data['refreshToken'],
            userData: data['user'],
            expiresAt: currentTimestamp + expiresIn,
          );

          if (!mounted) return;
          await Provider.of<AuthProvider>(context, listen: false).signIn();

          // Get user data
          final userData = data['user'];

          if (!mounted) return;

          // Show welcome message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 2),
              content: Text(
                'Welcome to EcoCue, ${userData['name']}!',
                style: const TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: const Color(0xFF8BC34A),
            ),
          );

          // Navigate to survey page
          if (mounted) {
            context.go('/survey');
          }
        }
      } else if (response.statusCode == 400) {
        // Email not verified yet
        final errorData = responseData['errors'] as Map<String, dynamic>?;
        if (errorData != null && errorData['emailVerified'] == false) {
          setState(() {
            _errorMessage = errorData['message'] as String? ?? 
                'Email verification required. Click the link in your verification email.';
          });
        } else {
          setState(() {
            _errorMessage = responseData['message'] ?? 'Please verify your email first.';
          });
        }
      } else {
        setState(() {
          _errorMessage = responseData['message'] ?? 'An error occurred. Please try again.';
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

    setState(() {
      _isResending = true;
    });

    try {
      final response = await http.post(
        Uri.parse('https://bckn.bytespheredigital.com/api/auth/resend-verification'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'email': widget.email,
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Verification email sent successfully!',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: Colors.white,
                ),
              ),
              backgroundColor: Colors.green,
            ),
          );
          _startCountdown();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Failed to resend verification email. Please try again.',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: Colors.white,
                ),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Network error. Please check your connection.',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: Colors.white,
              ),
            ),
            backgroundColor: Colors.red,
          ),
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
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: context.signUpTextHeader,
          ),
          onPressed: () {
            context.go('/signup');
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width * 0.06,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Email Icon
              Container(
                width: MediaQuery.of(context).size.width * 0.3,
                height: MediaQuery.of(context).size.width * 0.3,
                decoration: BoxDecoration(
                  color: context.signUpTextHeader.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.email_outlined,
                  size: MediaQuery.of(context).size.width * 0.15,
                  color: context.signUpTextHeader,
                ),
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.04),

              // Title
              Text(
                'Check Your Email',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: MediaQuery.of(context).size.width * 0.07,
                  fontWeight: FontWeight.bold,
                  color: context.signUpTextHeader,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.02),

              // Subtitle
              Text(
                'We\'ve sent a verification link to',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: MediaQuery.of(context).size.width * 0.04,
                  color: context.dashboardEcoTipText,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.01),

              // Email
              Text(
                widget.email,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: MediaQuery.of(context).size.width * 0.045,
                  fontWeight: FontWeight.w600,
                  color: context.signUpTextHeader,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.03),

              // Instructions
              Container(
                padding: EdgeInsets.all(
                  MediaQuery.of(context).size.width * 0.04,
                ),
                decoration: BoxDecoration(
                  color: context.trackCardBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: context.signUpTextHeader.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Please check your email and click the verification link to continue.',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: MediaQuery.of(context).size.width * 0.035,
                        color: context.signUpTextHeader,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: MediaQuery.of(context).size.height * 0.015),
                    Text(
                      'Don\'t forget to check your spam folder!',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: MediaQuery.of(context).size.width * 0.03,
                        color: context.dashboardEcoTipText,
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.04),

              // Error Message
              if (_errorMessage != null)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(
                    MediaQuery.of(context).size.width * 0.04,
                  ),
                  margin: EdgeInsets.only(
                    bottom: MediaQuery.of(context).size.height * 0.02,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.red,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: MediaQuery.of(context).size.width * 0.05,
                      ),
                      SizedBox(width: MediaQuery.of(context).size.width * 0.03),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: MediaQuery.of(context).size.width * 0.035,
                            color: Colors.red,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Check Verification Button
              GestureDetector(
                onTap: _isChecking ? null : _checkVerificationAndContinue,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    vertical: MediaQuery.of(context).size.height * 0.02,
                  ),
                  decoration: BoxDecoration(
                    color: _isChecking
                        ? context.signUpWithEmailButtonColor.withOpacity(0.5)
                        : context.signUpWithEmailButtonColor,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: _isChecking
                      ? Center(
                          child: SizedBox(
                            width: MediaQuery.of(context).size.width * 0.05,
                            height: MediaQuery.of(context).size.width * 0.05,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                        )
                      : Text(
                          'I\'ve Verified My Email',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: MediaQuery.of(context).size.width * 0.04,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                ),
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.02),

              // Resend Button
              GestureDetector(
                onTap: _canResend && !_isResending ? _resendVerificationEmail : null,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    vertical: MediaQuery.of(context).size.height * 0.02,
                  ),
                  decoration: BoxDecoration(
                    color: _canResend && !_isResending
                        ? context.signUpTextHeader
                        : context.signUpTextHeader.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: _isResending
                      ? Center(
                          child: SizedBox(
                            width: MediaQuery.of(context).size.width * 0.05,
                            height: MediaQuery.of(context).size.width * 0.05,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                        )
                      : Text(
                          _canResend
                              ? 'Resend Verification Email'
                              : 'Resend in ${_countdown}s',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: MediaQuery.of(context).size.width * 0.04,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                ),
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.02),

              // Back to Sign Up
              TextButton(
                onPressed: () {
                  context.go('/signup');
                },
                child: Text(
                  'Back to Sign Up',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: MediaQuery.of(context).size.width * 0.04,
                    color: context.signUpTextHeader,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
