import 'package:ecohealth/constants/global_secrets.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/widgets/footer.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:provider/provider.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Variables to store tokens
  String? accessToken;
  String? refreshToken;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      resizeToAvoidBottomInset:
          false, // Prevents layout changes when keyboard appears
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: MediaQuery.of(context).size.height * 0.0,
            horizontal: MediaQuery.of(context).size.width * 0.03,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      context.pop();
                    },
                    icon: Icon(
                      Icons.arrow_back,
                      color: context.signUpTextHeader,
                      size: 28,
                    ),
                  ),
                ],
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.02),
              Text(
                'Sign in to EcoHealth',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: MediaQuery.of(context).size.width * 0.047,
                  fontWeight: FontWeight.bold,
                  color: context.signUpTextHeader,
                ),
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.08),
              Expanded(
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).size.height * 0.25,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTextField(
                              controller: _emailController,
                              hintText: 'Email',
                              fillColor: Color(0xFF91CA7B), // Darker green
                              keyboardType: TextInputType.emailAddress,
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _passwordController,
                              hintText: 'Password',
                              fillColor: Color(0xFF9EC794), // Lighter green
                              obscureText: true,
                            ),
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.01,
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: GestureDetector(
                                // Replace your current onTap with this:
                                onTap: () {
                                  // Assuming you have the email from a text controller or form
                                  // Replace 'emailController.text' with your actual email source
                                  final String email =
                                      _emailController.text.trim();

                                  if (email.isEmpty) {
                                    // Show error if email is empty
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please enter your email address',
                                        ),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                    return;
                                  }

                                  // Navigate to forgot password page with email as extra data
                                  context.push(
                                    '/forgot-password',
                                    extra: email,
                                  );
                                },
                                child: Text(
                                  'Forgot Password?',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.challengeCardText,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(
                              height:
                                  MediaQuery.of(context).size.height * 0.023,
                            ),
                            ElevatedButton(
                              onPressed: () {
                                _signIn();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    AppColors.registerAndGoogleButtonColor,
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(
                                  vertical:
                                      MediaQuery.of(context).size.height *
                                      0.0176,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                elevation: 0,
                              ),
                              child: Text(
                                'Sign In',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).size.height * 0.02,
                ),
                child: FooterCustom(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required Color fillColor,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: TextStyle(
        fontFamily: 'Lexend',
        color: const Color.fromARGB(255, 255, 255, 255),
        fontSize: 16,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          fontFamily: 'Lexend',
          color: const Color.fromARGB(255, 255, 255, 255),
          fontSize: 16,
        ),
        filled: true,
        fillColor: fillColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 16,
        ),
      ),
    );
  }

  void _signIn() async {
    if (_formKey.currentState!.validate()) {
      // Validate required fields
      if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: Duration(seconds: 2),
            content: Text(
              'Please fill in all fields',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      try {
        // Prepare the request body
        final Map<String, dynamic> requestBody = {
          "email": _emailController.text.trim(),
          "password": _passwordController.text,
        };

        // Make the API call
        final response = await http.post(
          Uri.parse(GlobalSecrets.backendUrlLogin),
          headers: {'Content-Type': 'application/json'},
          body: json.encode(requestBody),
        );

        if (!mounted) return;

        if (response.statusCode == 200) {
          // Parse the response
          final responseData = json.decode(response.body);

          // Check if the response has success field and is successful
          if (responseData['success'] == true && responseData['data'] != null) {
            final data = responseData['data'];

            // Store tokens and user data using TokenManager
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

            // Get user data from the nested structure
            final userData = data['user'];

            if (!mounted) return;

            // Show success message
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                duration: Duration(seconds: 1),
                content: Text(
                  'Welcome back, ${userData['name']}!',
                  style: TextStyle(fontFamily: 'Lexend'),
                ),
                backgroundColor: const Color(0xFF8BC34A),
              ),
            );

            // Navigate to dashboard after successful sign in
            if (mounted) {
              context.go('/survey');
            }
          } else {
            // Handle case where success is false
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                duration: Duration(seconds: 3),
                content: Text(
                  responseData['message'] ??
                      'Sign in failed. Please try again.',
                  style: TextStyle(fontFamily: 'Lexend'),
                ),
                backgroundColor: Colors.red,
              ),
            );
          }
        } else if (response.statusCode == 401) {
          // Handle invalid credentials
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              duration: Duration(seconds: 3),
              content: Text(
                'Invalid email or password. Please try again.',
                style: TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: Colors.red,
            ),
          );
        } else {
          // Handle other API errors
          if (!mounted) return;
          try {
            final responseData = json.decode(response.body);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                duration: Duration(seconds: 3),
                content: Text(
                  responseData['message'] ??
                      'Sign in failed. Please try again.',
                  style: TextStyle(fontFamily: 'Lexend'),
                ),
                backgroundColor: Colors.red,
              ),
            );
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                duration: Duration(seconds: 3),
                content: Text(
                  'Sign in failed. Status: ${response.statusCode}',
                  style: TextStyle(fontFamily: 'Lexend'),
                ),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (!mounted) return;
        // Handle network or parsing errors
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: Duration(seconds: 3),
            content: Text(
              'Network error. Please check your connection and try again.',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
