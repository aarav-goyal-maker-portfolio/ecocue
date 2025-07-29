import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/constants/global_secrets.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../core/theme/theme_provider.dart';
import '../core/theme/app_theme.dart';// Make sure you have this import

class ForgotPasswordEmailSentPage extends StatefulWidget {
  const ForgotPasswordEmailSentPage({super.key});

  @override
  State<ForgotPasswordEmailSentPage> createState() => _ForgotPasswordEmailSentPageState();
}

class _ForgotPasswordEmailSentPageState extends State<ForgotPasswordEmailSentPage> {
  bool _isLoading = true;
  String _message = '';
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _sendPasswordResetEmail();
  }

  Future<void> _sendPasswordResetEmail() async {
    try {
      // Get email from previous page - you'll need to pass this as a parameter
      // For now, I'm showing how to handle it if passed as extra data
      final String? email = GoRouterState.of(context).extra as String?;
      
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
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'email': email,
        }),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        setState(() {
          _isLoading = false;
          _isSuccess = true;
          _message = responseData['message'] ?? 'Password reset instructions have been sent to your email.';
        });
      } else {
        // Handle 400 or other error status codes
        final errorData = json.decode(response.body);
        setState(() {
          _isLoading = false;
          _isSuccess = false;
          _message = errorData['message'] ?? 'Failed to send password reset email. Please try again.';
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
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: context.signUpTextHeader),
          onPressed: () => context.pop(),
        ),
        centerTitle: true,
        title: Text(
          'EcoHealth',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: context.signUpTextHeader,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 40),
            
            // Loading indicator or status icon
            if (_isLoading)
              const CircularProgressIndicator()
            else
              Icon(
                _isSuccess ? Icons.email_outlined : Icons.error_outline,
                size: 64,
                color: _isSuccess ? Colors.green : Colors.red,
              ),
            
            const SizedBox(height: 32),
            
            Text(
              _isLoading ? 'Sending Reset Email...' : (_isSuccess ? 'Email Sent!' : 'Something Went Wrong'),
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            
            const SizedBox(height: 16),
            
            if (!_isLoading)
              Text(
                _message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  color: context.signUpTextHeader,
                ),
              ),
            
            const SizedBox(height: 40),
            
            if (!_isLoading && !_isSuccess)
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _isLoading = true;
                    });
                    _sendPasswordResetEmail();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.signUpWithEmailButtonColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(32),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Try Again',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            
            if (!_isLoading)
              const SizedBox(height: 20),
            
            if (!_isLoading)
              TextButton(
                onPressed: () => context.pop(),
                child: Text(
                  'Back to Login',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppColors.signUpWithEmailButtonColor,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}