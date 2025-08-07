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

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _ageController = TextEditingController();

  String? _selectedGender;
  String? _selectedBloodType;

  final List<String> _genders = ['Male', 'Female', 'Other'];
  final List<String> _bloodTypes = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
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
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ],
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.02),
              Text(
                'Create your account on EcoHealth',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: MediaQuery.of(context).size.width * 0.047,
                  fontWeight: FontWeight.bold,
                  color: context.signUpTextHeader,
                ),
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.03),
              Expanded(
                child: SingleChildScrollView(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTextFieldDarker(
                          controller: _nameController,
                          hintText: 'Name',
                        ),
                        const SizedBox(height: 16),
                        _buildTextFieldLighter(
                          controller: _emailController,
                          hintText: 'Email',
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 16),
                        _buildTextFieldDarker(
                          controller: _passwordController,
                          hintText: 'Password',
                          obscureText: true,
                        ),
                        const SizedBox(height: 16),
                        _buildTextFieldLighter(
                          controller: _confirmPasswordController,
                          hintText: 'Confirm Password',
                          obscureText: true,
                        ),
                        const SizedBox(height: 16),
                        _buildDropdownField(
                          value: _selectedGender,
                          hintText: 'Gender',
                          items: _genders,
                          onChanged: (value) {
                            setState(() {
                              _selectedGender = value;
                            });
                          },
                        ),
                        const SizedBox(height: 16),
                        _buildTextFieldLighter(
                          controller: _ageController,
                          hintText: 'Age',
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 16),
                        _buildDropdownField(
                          value: _selectedBloodType,
                          hintText: 'Blood Type',
                          items: _bloodTypes,
                          onChanged: (value) {
                            setState(() {
                              _selectedBloodType = value;
                            });
                          },
                        ),
                        const SizedBox(height: 30),

                        ElevatedButton(
                          onPressed: () {
                            _register();
                            // context.go('/survey');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                AppColors.registerAndGoogleButtonColor,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              vertical:
                                  MediaQuery.of(context).size.height * 0.0176,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            'Register',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),

                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.018,
                        ),
                        ContinueWithGoogleButton2(),
                        const SizedBox(height: 20),
                        FooterCustom(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextFieldDarker({
    required TextEditingController controller,
    required String hintText,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: const TextStyle(
        fontFamily: 'Lexend',
        color: Colors.white,
        fontSize: 16,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          fontFamily: 'Lexend',
          color: Colors.white70,
          fontSize: 16,
        ),
        filled: true,
        fillColor: const Color(0xFF91CA7B),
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

  Widget _buildTextFieldLighter({
    required TextEditingController controller,
    required String hintText,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: const TextStyle(
        fontFamily: 'Lexend',
        color: Colors.white,
        fontSize: 16,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          fontFamily: 'Lexend',
          color: Colors.white70,
          fontSize: 16,
        ),
        filled: true,
        fillColor: const Color(0xFF9EC794),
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

  Widget _buildDropdownField({
    required String? value,
    required String hintText,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      onChanged: onChanged,
      dropdownColor: AppColors.dropdownBgColor,
      style: const TextStyle(
        fontFamily: 'Lexend',
        color: Colors.white,
        fontSize: 16,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          fontFamily: 'Lexend',
          color: Colors.white70,
          fontSize: 16,
        ),
        filled: true,
        fillColor: AppColors.dropdownBgColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 16,
        ),
      ),
      icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
      items:
          items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(
                item,
                style: const TextStyle(
                  fontFamily: 'Lexend',
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
            );
          }).toList(),
    );
  }

  void _register() async {
    if (_formKey.currentState!.validate()) {
      // Validate required fields
      if (_nameController.text.isEmpty ||
          _emailController.text.isEmpty ||
          _passwordController.text.isEmpty ||
          _confirmPasswordController.text.isEmpty ||
          _ageController.text.isEmpty ||
          _selectedGender == null ||
          _selectedBloodType == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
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

      // Check if passwords match
      if (_passwordController.text != _confirmPasswordController.text) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text(
              'Passwords do not match',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      try {
        // Prepare the registration request body
        final Map<String, dynamic> requestBody = {
          "email": _emailController.text.trim(),
          "password": _passwordController.text,
          "name": _nameController.text.trim(),
          "age": int.parse(_ageController.text),
          "gender": _selectedGender,
          "bloodGroup": _selectedBloodType,
        };

        // Make the registration API call
        final response = await http.post(
          Uri.parse(GlobalSecrets.backendUrlSignUp.toString()),
          headers: {'Content-Type': 'application/json'},
          body: json.encode(requestBody),
        );

        if (!mounted) return;

        // Parse the response
        final responseData = json.decode(response.body);

        if (response.statusCode == 201 || response.statusCode == 200) {
          // Check if registration was successful
          if (responseData['success'] == true) {
            // Show registration success message
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                duration: const Duration(seconds: 1),
                content: Text(
                  responseData['message'] ?? 'Registration successful!',
                  style: const TextStyle(fontFamily: 'Lexend'),
                ),
                backgroundColor: const Color(0xFF8BC34A),
              ),
            );

            // Now automatically sign in the user
            await _autoSignIn(
              _emailController.text.trim(),
              _passwordController.text,
            );
          } else {
            // API returned success: false
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                duration: const Duration(seconds: 3),
                content: Text(
                  responseData['message'] ??
                      'Registration failed. Please try again.',
                  style: const TextStyle(fontFamily: 'Lexend'),
                ),
                backgroundColor: Colors.red,
              ),
            );
          }
        } else {
          // Handle HTTP error status codes
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 3),
              content: Text(
                responseData['message'] ??
                    'Registration failed. Please try again.',
                style: const TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      } on FormatException {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 3),
            content: Text(
              'Invalid response from server. Please try again.',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red,
          ),
        );
      } on http.ClientException {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 3),
            content: Text(
              'Network error. Please check your connection and try again.',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 3),
            content: Text(
              'An unexpected error occurred. Please try again.',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // New function to handle automatic sign-in after registration
  Future<void> _autoSignIn(String email, String password) async {
    try {
      // Prepare the sign-in request body
      final Map<String, dynamic> requestBody = {
        "email": email,
        "password": password,
      };

      // Make the sign-in API call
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

          // Show welcome message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 2),
              content: Text(
                'Welcome to EcoHealth, ${userData['name']}!',
                style: const TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: const Color(0xFF8BC34A),
            ),
          );

          // Navigate to survey page after successful auto sign-in
          if (mounted) {
            context.go('/survey');
          }
        } else {
          // Handle case where auto sign-in failed
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 2),
              content: Text(
                'Registration successful! Please sign in manually.',
                style: TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: Color(0xFF8BC34A),
            ),
          );
          // Navigate to sign-in page
          context.go('/sign-in-page');
        }
      } else {
        // Handle auto sign-in failure - still navigate to sign-in page
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text(
              'Registration successful! Please sign in manually.',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Color(0xFF8BC34A),
          ),
        );
        context.go('/sign-in-page');
      }
    } catch (e) {
      if (!mounted) return;
      // If auto sign-in fails, still show success and navigate to sign-in
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text(
            'Registration successful! Please sign in manually.',
            style: TextStyle(fontFamily: 'Lexend'),
          ),
          backgroundColor: Color(0xFF8BC34A),
        ),
      );
      context.go('/sign-in-page');
    }
  }

  // Add this to your existing _register method (replace the current one)
  // void _register() async {
  //     if (_formKey.currentState!.validate()) {
  //       // Validate required fields
  //       if (_nameController.text.isEmpty ||
  //           _emailController.text.isEmpty ||
  //           _passwordController.text.isEmpty ||
  //           _confirmPasswordController.text.isEmpty ||
  //           _ageController.text.isEmpty ||
  //           _selectedGender == null ||
  //           _selectedBloodType == null) {
  //         if (!mounted) return;
  //         ScaffoldMessenger.of(context).showSnackBar(
  //           const SnackBar(
  //             duration: Duration(seconds: 2),
  //             content: Text(
  //               'Please fill in all fields',
  //               style: TextStyle(fontFamily: 'Lexend'),
  //             ),
  //             backgroundColor: Colors.red,
  //           ),
  //         );
  //         return;
  //       }

  //       // Check if passwords match
  //       if (_passwordController.text != _confirmPasswordController.text) {
  //         if (!mounted) return;
  //         ScaffoldMessenger.of(context).showSnackBar(
  //           const SnackBar(
  //             duration: Duration(seconds: 2),
  //             content: Text(
  //               'Passwords do not match',
  //               style: TextStyle(fontFamily: 'Lexend'),
  //             ),
  //             backgroundColor: Colors.red,
  //           ),
  //         );
  //         return;
  //       }

  //       try {
  //         // Prepare the request body
  //         final Map<String, dynamic> requestBody = {
  //           "email": _emailController.text.trim(),
  //           "password": _passwordController.text,
  //           "name": _nameController.text.trim(),
  //           "age": int.parse(_ageController.text),
  //           "gender": _selectedGender,
  //           "bloodGroup": _selectedBloodType,
  //         };

  //         // Make the API call
  //         final response = await http.post(
  //           Uri.parse(GlobalSecrets.backendUrlSignUp.toString()),
  //           headers: {'Content-Type': 'application/json'},
  //           body: json.encode(requestBody),
  //         );

  //         if (!mounted) return;

  //         // Parse the response
  //         final responseData = json.decode(response.body);

  //         if (response.statusCode == 201 || response.statusCode == 200) {
  //           // Check if registration was successful
  //           if (responseData['success'] == true) {
  //             // Show success message
  //             ScaffoldMessenger.of(context).showSnackBar(
  //               SnackBar(
  //                 duration: const Duration(seconds: 2),
  //                 content: Text(
  //                   responseData['message'] ?? 'Registration successful!',
  //                   style: const TextStyle(fontFamily: 'Lexend'),
  //                 ),
  //                 backgroundColor: const Color(0xFF8BC34A),
  //               ),
  //             );

  //             // Navigate to survey page
  //             context.go('/sign-in-page');
  //           } else {
  //             // API returned success: false
  //             ScaffoldMessenger.of(context).showSnackBar(
  //               SnackBar(
  //                 duration: const Duration(seconds: 3),
  //                 content: Text(
  //                   responseData['message'] ?? 'Registration failed. Please try again.',
  //                   style: const TextStyle(fontFamily: 'Lexend'),
  //                 ),
  //                 backgroundColor: Colors.red,
  //               ),
  //             );
  //           }
  //         } else {
  //           // Handle HTTP error status codes
  //           ScaffoldMessenger.of(context).showSnackBar(
  //             SnackBar(
  //               duration: const Duration(seconds: 3),
  //               content: Text(
  //                 responseData['message'] ?? 'Registration failed. Please try again.',
  //                 style: const TextStyle(fontFamily: 'Lexend'),
  //               ),
  //               backgroundColor: Colors.red,
  //             ),
  //           );
  //         }
  //       } on FormatException {
  //         if (!mounted) return;
  //         // Handle JSON parsing errors
  //         ScaffoldMessenger.of(context).showSnackBar(
  //           const SnackBar(
  //             duration: Duration(seconds: 3),
  //             content: Text(
  //               'Invalid response from server. Please try again.',
  //               style: TextStyle(fontFamily: 'Lexend'),
  //             ),
  //             backgroundColor: Colors.red,
  //           ),
  //         );
  //       } on http.ClientException {
  //         if (!mounted) return;
  //         // Handle network errors
  //         ScaffoldMessenger.of(context).showSnackBar(
  //           const SnackBar(
  //             duration: Duration(seconds: 3),
  //             content: Text(
  //               'Network error. Please check your connection and try again.',
  //               style: TextStyle(fontFamily: 'Lexend'),
  //             ),
  //             backgroundColor: Colors.red,
  //           ),
  //         );
  //       } catch (e) {
  //         if (!mounted) return;
  //         // Handle any other errors
  //         ScaffoldMessenger.of(context).showSnackBar(
  //           const SnackBar(
  //             duration: Duration(seconds: 3),
  //             content: Text(
  //               'An unexpected error occurred. Please try again.',
  //               style: TextStyle(fontFamily: 'Lexend'),
  //             ),
  //             backgroundColor: Colors.red,
  //           ),
  //         );
  //       }
  //     }
  //   }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _ageController.dispose();
    super.dispose();
  }
}

class ContinueWithGoogleButton2 extends StatelessWidget {
  const ContinueWithGoogleButton2({super.key});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {},
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.registerAndGoogleButtonColor,
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(
          vertical: MediaQuery.of(context).size.height * 0.0176,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        elevation: 0,
      ),
      child: Text(
        'Continue with Google',
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}
