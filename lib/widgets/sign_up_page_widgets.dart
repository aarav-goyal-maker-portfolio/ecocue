// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

class SignUpWithEmailButton extends StatelessWidget {
  const SignUpWithEmailButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {
        context.push('/register');
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: context.signUpWithEmailButtonColor,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        elevation: 0,
      ),
      child: Text(
        'Sign up with Email',
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class SignInWithEmailButton extends StatelessWidget {
  const SignInWithEmailButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {
        context.push('/sign-in-page');
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: context.signUpWithEmailButtonColor,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        elevation: 0,
      ),
      child: Text(
        'Sign in with Email',
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class ContinueWithFacebookButton extends StatelessWidget {
  const ContinueWithFacebookButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {
        // Handle Facebook sign up
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: context.continueWithSocialButtonColor,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        elevation: 0,
      ),
      child: Text(
        'Continue with Facebook',
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class ContinueWithGoogleButton extends StatelessWidget {
  const ContinueWithGoogleButton({super.key});

  @override
  Widget build(BuildContext context) {
    // Cache required values early
    final backgroundColor = context.continueWithSocialButtonColor;
    final textColor = context.continueWithSocialTextColor;

    return ElevatedButton(
      onPressed: () {
        _handleSignIn(context);
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        elevation: 0,
      ),
      child: Text(
        'Continue with Google',
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 16,
          color: textColor,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Future<void> _handleSignIn(BuildContext context) async {
    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    final result = await AuthService.signInWithGoogle();

    if (result['success'] == true) {
      final idToken = result['idToken'] as String?;

      if (idToken != null) {
        print('Firebase ID Token: $idToken');

        // Call your backend API with the original Firebase ID token
        // This token will include the picture field, which your backend will now accept
        final backendResponse = await _callBackendSocialLogin(idToken);

        if (backendResponse['success'] == true) {
          print('Backend login successful');
          navigator.pushReplacementNamed('/dashboard');
        } else {
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Text(
                backendResponse['message'] ?? 'Backend authentication failed',
              ),
            ),
          );
        }
      }
    } else {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Sign-in failed')),
      );
    }
  }

  Future<Map<String, dynamic>> _callBackendSocialLogin(String idToken) async {
    try {
      final response = await http.post(
        Uri.parse(
          'https://bckn.bytespheredigital.com/api/auth/social-login',
        ), // Replace with your actual backend URL
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'provider': 'google',
          'idToken':
              idToken, // Original Firebase ID token with picture field included
        }),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        return {'success': true, 'data': responseData};
      } else {
        print('Backend error: ${response.body}');
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
        };
      }
    } catch (e) {
      print('Network error: $e');
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // Future<void> _handleSignIn(BuildContext context) async {
  //   final navigator = Navigator.of(context);
  //   final scaffoldMessenger = ScaffoldMessenger.of(context);

  //   final result = await AuthService.signInWithGoogle();

  //   if (result['success'] == true) {
  //     print(result['idToken']);
  //     navigator.pushReplacementNamed('/dashboard');
  //   } else {
  //     scaffoldMessenger.showSnackBar(
  //       SnackBar(content: Text(result['message'] ?? 'Sign-in failed')),
  //     );
  //   }
  // }
}

// class ContinueWithGoogleButton extends StatelessWidget {
//   const ContinueWithGoogleButton({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return ElevatedButton(
//       onPressed: () async {
//         final result = await AuthService.signInWithGoogle();
//         if (result['success'] == true) {
//           print(result['idToken']);
//           context.go('/dashboard');
//         } else {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(content: Text(result['message'] ?? 'Sign-in failed')),
//           );
//         }
//       },
//       style: ElevatedButton.styleFrom(
//         backgroundColor: context.continueWithSocialButtonColor,
//         foregroundColor: Colors.white,
//         padding: const EdgeInsets.symmetric(vertical: 16),
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
//         elevation: 0,
//       ),
//       child: Text(
//         'Continue with Google',
//         style: TextStyle(
//           fontFamily: 'Lexend',
//           fontSize: 16,
//           color: context.continueWithSocialTextColor,
//           fontWeight: FontWeight.w500,
//         ),
//       ),
//     );
//   }
// }

class DescriptionText extends StatelessWidget {
  const DescriptionText({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Sign up to start your journey towards a healthier planet and a healthier you.',
      style: TextStyle(
        fontFamily: 'Lexend',
        fontSize: 16,
        color: context.signUpTextHeader,
      ),
      textAlign: TextAlign.center,
    );
  }
}

class JoinUsText extends StatelessWidget {
  const JoinUsText({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Join us',
      style: TextStyle(
        fontFamily: 'Lexend',
        fontSize: 36,
        fontWeight: FontWeight.bold,
        color: context.signUpTextHeader,
      ),
      textAlign: TextAlign.center,
    );
  }
}

class SignUpText extends StatelessWidget {
  const SignUpText({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Sign Up',
      style: TextStyle(
        fontFamily: 'Lexend',
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: context.signUpTextHeader,
      ),
    );
  }
}
