// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:google_sign_in/google_sign_in.dart';

// class AuthService {
//   static final FirebaseAuth _auth = FirebaseAuth.instance;
//   static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
//   static bool _isInitialized = false;

//   static Future<void> _init() async {
//     if (!_isInitialized) {
//       await _googleSignIn.initialize(
//         serverClientId: '10996871263-aehte4ljvf61cmkg2pd4gvm9e183vkdj.apps.googleusercontent.com', // ⬅️ Replace this
//       );
//       _isInitialized = true;
//     }
//   }

//   static Future<Map<String, dynamic>> signInWithGoogle() async {
//     await _init();
//     try {
//       final account = await _googleSignIn.authenticate(scopeHint: ['email']);
//       final auth = account.authentication;

//       final credential = GoogleAuthProvider.credential(
//         accessToken: auth.idToken,
//         idToken: auth.idToken,
//       );

//       final userCred = await _auth.signInWithCredential(credential);
//       final idToken = await userCred.user?.getIdToken();

//       return {
//         'success': true,
//         'uid': userCred.user?.uid,
//         'email': userCred.user?.email,
//         'name': userCred.user?.displayName,
//         'idToken': idToken,
//       };
//     } catch (e) {
//       return {'success': false, 'message': 'Google sign-in failed: $e'};
//     }
//   }

//   static Future<void> signOut() async {
//     await _googleSignIn.signOut();
//     await _auth.signOut();
//   }
// }

import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:ecohealth/services/token_manager.dart'; // Add this import

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  static bool _isInitialized = false;

  static Future<void> _init() async {
    if (!_isInitialized) {
      await _googleSignIn.initialize(
        // Web client ID for com.ecocue.health (from google-services.json)
        serverClientId: '1074589421259-ap7phdb3gjgh5kc4mdpcoeur8id66e3g.apps.googleusercontent.com',
      );
      _isInitialized = true;
    }
  }

  static Future<Map<String, dynamic>> signInWithGoogle() async {
    await _init();
    try {
      final account = await _googleSignIn.authenticate(scopeHint: ['email']);
      final auth = account.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: auth.idToken,
        idToken: auth.idToken,
      );

      final userCred = await _auth.signInWithCredential(credential);
      final idToken = await userCred.user?.getIdToken();
      final refreshToken = userCred.user?.refreshToken;

      if (idToken != null && refreshToken != null && userCred.user != null) {
        // Calculate expiration time (Firebase tokens expire after 1 hour)
        final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final expiresAt = currentTimestamp + 3600; // 1 hour

        // Create user data object matching your existing TokenManager structure
        final userData = {
          'uid': userCred.user!.uid,
          'email': userCred.user!.email,
          'displayName': userCred.user!.displayName ?? account.displayName,
          'photoURL': userCred.user!.photoURL ?? account.photoUrl,
          'emailVerified': userCred.user!.emailVerified,
          'providerId': 'google.com',
          'createdAt': userCred.user!.metadata.creationTime?.toIso8601String(),
          'lastSignInTime': userCred.user!.metadata.lastSignInTime?.toIso8601String(),
        };

        // Save tokens using TokenManager
        await TokenManager.saveTokens(
          accessToken: idToken,
          refreshToken: refreshToken,
          userData: userData,
          expiresAt: expiresAt,
          loginMethod: 'google',
        );

        print('Tokens saved successfully via TokenManager');
      }

      return {
        'success': true,
        'uid': userCred.user?.uid,
        'email': userCred.user?.email,
        'name': userCred.user?.displayName,
        'idToken': idToken,
        'isNewUser': userCred.additionalUserInfo?.isNewUser ?? false,
      };
    } catch (e) {
      return {'success': false, 'message': 'Google sign-in failed: $e'};
    }
  }

  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
    // Clear tokens using TokenManager
    await TokenManager.clearTokens();
  }
}