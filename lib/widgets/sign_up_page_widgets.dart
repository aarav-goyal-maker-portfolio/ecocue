// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:ecohealth/services/auth_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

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

// class ContinueWithGoogleButton extends StatefulWidget {
//   const ContinueWithGoogleButton({super.key});

//   @override
//   State<ContinueWithGoogleButton> createState() =>
//       _ContinueWithGoogleButtonState();
// }

// class _ContinueWithGoogleButtonState extends State<ContinueWithGoogleButton> {
//   // Move the loading state to the class level
//   bool _isGoogleLoading = false;
//   @override
//   Widget build(BuildContext context) {
//     // Cache required values early
//     final backgroundColor = context.continueWithSocialButtonColor;
//     final textColor = context.continueWithSocialTextColor;

//     return ElevatedButton(
//       onPressed: _isGoogleLoading ? null : () => _handleGoogleSignIn(context),
//       style: ElevatedButton.styleFrom(
//         backgroundColor: backgroundColor,
//         foregroundColor: Colors.white,
//         padding: const EdgeInsets.symmetric(vertical: 16),
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
//         elevation: 0,
//       ),
//       child:
//           _isGoogleLoading
//               ? Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   SizedBox(
//                     width: 20,
//                     height: 20,
//                     child: CircularProgressIndicator(
//                       strokeWidth: 2,
//                       valueColor: AlwaysStoppedAnimation<Color>(textColor),
//                     ),
//                   ),
//                   const SizedBox(width: 12),
//                   Text(
//                     'Signing in...',
//                     style: TextStyle(
//                       fontFamily: 'Lexend',
//                       fontSize: 16,
//                       color: textColor,
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                 ],
//               )
//               : Text(
//                 'Continue with Google',
//                 style: TextStyle(
//                   fontFamily: 'Lexend',
//                   fontSize: 16,
//                   color: textColor,
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//     );
//   }

//   Future<void> _handleGoogleSignIn(BuildContext context) async {
//     // Update loading state properly
//     setState(() {
//       _isGoogleLoading = true;
//     });

//     try {
//       print('Starting Google Sign-In process...');

//       // Use TokenManager's Google sign-in method
//       final result = await TokenManager.signInWithGoogle();
//       String email = result?['email'] ?? '';
//       bool isProfileComplete = result?['isProfileComplete'] ?? false;
//       if (result?['success'] == true) {
//         final authProvider = Provider.of<AuthProvider>(context, listen: false);
//         authProvider.signIn();

//         print('Google Sign-In successful');

//         // Show success message
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(
//               content: Text('Successfully signed in with Google!'),
//               backgroundColor: Colors.green,
//               duration: Duration(seconds: 2),
//             ),
//           );

//           print(isProfileComplete);
//           print('🔥🔥🔥🔥🔥🔥🔥🔥');
//           if (isProfileComplete) {
//             context.go('/dashboard');
//           } else {
//             context.go('/register-google', extra: email);
//           }
//         }
//       } else {
//         // Handle sign-in failure
//         final errorMessage = result?['error'] ?? 'Google Sign-in failed';
//         print('Google Sign-In failed: $errorMessage');

//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text('Sign-in failed'),
//               backgroundColor: Colors.red,
//               duration: const Duration(seconds: 3),
//             ),
//           );
//         }
//       }
//     } catch (error) {
//       print('Unexpected error during Google Sign-In: $error');

//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('An unexpected error occurred: ${error.toString()}'),
//             backgroundColor: Colors.red,
//             duration: const Duration(seconds: 3),
//           ),
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isGoogleLoading = false;
//         });
//       }
//     }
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
