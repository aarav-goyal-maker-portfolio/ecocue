// // ignore_for_file: avoid_print

// import 'dart:convert';
// import 'package:ecohealth/constants/global_secrets.dart';
// import 'package:ecohealth/screens/helper_screens/daily_log_page.dart';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';

// class TokenManager {
//   static const String _accessTokenKey = 'access_token'; // Updated to match TokenStorage
//   static const String _refreshTokenKey = 'refresh_token'; // Updated to match TokenStorage
//   static const String _userDataKey = 'user_data';
//   static const String _expiresAtKey = 'expires_at'; // New key for expiration
  
//   // Add your Firebase API key here
//   static const String firebaseApiKey = GlobalSecrets.firebaseApiKey;

//   static Future<void> saveTokens({
//     required String accessToken,
//     required String refreshToken,
//     Map<String, dynamic>? userData,
//     int? expiresAt,
//   }) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setString(_accessTokenKey, accessToken);
//     await prefs.setString(_refreshTokenKey, refreshToken);
    
//     if (userData != null) {
//       await prefs.setString(_userDataKey, json.encode(userData));
//     }
    
//     if (expiresAt != null) {
//       await prefs.setInt(_expiresAtKey, expiresAt);
//     }
//   }

//   static Future<String?> getAccessToken() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(_accessTokenKey);
//   }

//   static Future<String?> getRefreshToken() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(_refreshTokenKey);
//   }

//   static Future<int?> getExpiresAt() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getInt(_expiresAtKey);
//   }

//   static Future<Map<String, dynamic>?> getUserData() async {
//     final prefs = await SharedPreferences.getInstance();
//     final userDataString = prefs.getString(_userDataKey);
//     if (userDataString != null) {
//       return json.decode(userDataString);
//     }
//     return null;
//   }

//   static Future<void> clearTokens() async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.remove(_accessTokenKey);
//     await prefs.remove(_refreshTokenKey);
//     await prefs.remove(_userDataKey);
//     await prefs.remove(_expiresAtKey);
//     await CarbonFootprintData.clearDataOnSignOut(); // 👈 Call the new method

//   }

//   static Future<bool> isLoggedIn() async {
//     final accessToken = await getAccessToken();
//     return accessToken != null && accessToken.isNotEmpty;
//   }

//   // Updated to use Firebase token refresh
//   static Future<bool> refreshAccessToken() async {
//     try {
//       final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
//       final refreshToken = await getRefreshToken();
      
//       if (refreshToken == null) {
//         print('No refresh token found');
//         return false;
//       }

//       final url = 'https://securetoken.googleapis.com/v1/token?key=$firebaseApiKey';
//       final response = await http.post(
//         Uri.parse(url),
//         headers: {'Content-Type': 'application/x-www-form-urlencoded'},
//         body: {
//           'grant_type': 'refresh_token',
//           'refresh_token': refreshToken,
//         },
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         final newAccessToken = data['access_token'];
//         final newRefreshToken = data['refresh_token'];
//         final expiresIn = int.parse(data['expires_in']); // in seconds
//         final newExpiresAt = currentTimestamp + expiresIn;

//         // Get existing user data to preserve it
//         final existingUserData = await getUserData();

//         await saveTokens(
//           accessToken: newAccessToken,
//           refreshToken: newRefreshToken,
//           userData: existingUserData,
//           expiresAt: newExpiresAt,
//         );
        
//         print('Token refreshed successfully');
//         return true;
//       } else {
//         print("❌ Refresh failed: ${response.body}");
//         return false;
//       }
//     } catch (e) {
//       print('Error refreshing token: $e');
//       return false;
//     }
//   }

//   // New method to get a valid access token (handles refresh automatically)
//   static Future<String?> getValidAccessToken() async {
//     final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
//     final accessToken = await getAccessToken();
//     final expiresAt = await getExpiresAt();

//     // Check if access token is still valid (with 60 second buffer)
//     if (accessToken != null && expiresAt != null && currentTimestamp < expiresAt - 60) {
//       return accessToken; // Still valid
//     }

//     // Try to refresh the token
//     final refreshed = await refreshAccessToken();
//     if (refreshed) {
//       return await getAccessToken();
//     }

//     return null; // Couldn't refresh
//   }
// }
// ignore_for_file: avoid_print

// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:ecohealth/constants/global_secrets.dart';
import 'package:ecohealth/screens/helper_screens/daily_log_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class TokenManager {
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userDataKey = 'user_data';
  static const String _expiresAtKey = 'expires_at';
  static const String _loginMethodKey = 'login_method';
  
  static const String firebaseApiKey = GlobalSecrets.firebaseApiKey;

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    Map<String, dynamic>? userData,
    int? expiresAt,
    String? loginMethod,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessTokenKey, accessToken);
    await prefs.setString(_refreshTokenKey, refreshToken);
    
    if (userData != null) {
      await prefs.setString(_userDataKey, json.encode(userData));
    }
    
    if (expiresAt != null) {
      await prefs.setInt(_expiresAtKey, expiresAt);
    }
    
    if (loginMethod != null) {
      await prefs.setString(_loginMethodKey, loginMethod);
    }
  }

  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_accessTokenKey);
  }

  static Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_refreshTokenKey);
  }

  static Future<int?> getExpiresAt() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_expiresAtKey);
  }

  static Future<String?> getLoginMethod() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_loginMethodKey);
  }

  static Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString(_userDataKey);
    if (userDataString != null) {
      return json.decode(userDataString);
    }
    return null;
  }

  static Future<void> clearTokens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_userDataKey);
    await prefs.remove(_expiresAtKey);
    await prefs.remove(_loginMethodKey);
    await CarbonFootprintData.clearDataOnSignOut();
  }

  static Future<bool> isLoggedIn() async {
    final accessToken = await getAccessToken();
    return accessToken != null && accessToken.isNotEmpty;
  }

  // Google Sign-In method - Updated for 7.1.1 API
  static Future<Map<String, dynamic>?> signInWithGoogle() async {
    try {
      print('Starting Google Sign-In...');
      
      // Initialize GoogleSignIn instance
      await GoogleSignIn.instance.initialize();
      
      // Authenticate the user
      final GoogleSignInAccount googleUser = await GoogleSignIn.instance.authenticate();
      
      print('Google user authenticated: ${googleUser.email}');

      // Get the ID token for Firebase
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      
      if (googleAuth.idToken == null) {
        print('Failed to get Google ID token');
        return null;
      }

      // Get access token using authorizationClient
      final GoogleSignInClientAuthorization? clientAuth = 
          await googleUser.authorizationClient.authorizationForScopes(['email', 'profile']);
      
      if (clientAuth?.accessToken == null) {
        print('Failed to get Google access token');
        return null;
      }

      print('Got Google tokens, creating Firebase credential...');

      // Create a new credential for Firebase
      final credential = GoogleAuthProvider.credential(
        accessToken: clientAuth!.accessToken,
        idToken: googleAuth.idToken,
      );

      print('Attempting Firebase authentication...');

      // Sign in to Firebase with the Google credential
      final UserCredential userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user == null) {
        print('Firebase authentication failed');
        return null;
      }

      print('Firebase authentication successful: ${user.email}');

      // Get the Firebase ID token
      final String? idToken = await user.getIdToken();
      final String? refreshToken = user.refreshToken;

      if (idToken == null || refreshToken == null) {
        print('Failed to get Firebase tokens');
        return null;
      }

      // Calculate expiration time (Firebase tokens expire after 1 hour)
      final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final expiresAt = currentTimestamp + 3600; // 1 hour

      // Create user data object
      final userData = {
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName ?? googleUser.displayName,
        'photoURL': user.photoURL ?? googleUser.photoUrl,
        'emailVerified': user.emailVerified,
        'providerId': 'google.com',
        'createdAt': user.metadata.creationTime?.toIso8601String(),
        'lastSignInTime': user.metadata.lastSignInTime?.toIso8601String(),
      };

      print('Saving tokens and user data...');

      // Save tokens and user data
      await saveTokens(
        accessToken: idToken,
        refreshToken: refreshToken,
        userData: userData,
        expiresAt: expiresAt,
        loginMethod: 'google',
      );

      print('Google Sign-In completed successfully');

      return {
        'success': true,
        'user': userData,
        'accessToken': idToken,
        'isNewUser': userCredential.additionalUserInfo?.isNewUser ?? false,
      };

    } catch (e) {
      print('Google Sign-In error: $e');
      
      // Sign out from Google and Firebase on error
      try {
        await GoogleSignIn.instance.signOut();
        await FirebaseAuth.instance.signOut();
      } catch (signOutError) {
        print('Error during cleanup: $signOutError');
      }
      
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Sign out method - Updated for 7.1.1 API
  static Future<void> signOut() async {
    try {
      final loginMethod = await getLoginMethod();
      
      // Sign out from Firebase
      await FirebaseAuth.instance.signOut();
      
      // If user signed in with Google, also sign out from Google
      if (loginMethod == 'google') {
        await GoogleSignIn.instance.signOut();
        print('Signed out from Google');
      }
      
      // Clear local tokens
      await clearTokens();
      
      print('Sign out completed');
    } catch (e) {
      print('Error during sign out: $e');
      // Still clear tokens even if sign out fails
      await clearTokens();
    }
  }

  // Updated refresh token method
  static Future<bool> refreshAccessToken() async {
    try {
      final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final refreshToken = await getRefreshToken();
      final loginMethod = await getLoginMethod();
      
      if (refreshToken == null) {
        print('No refresh token found');
        return false;
      }

      // For Google login, try to refresh through Firebase Auth first
      if (loginMethod == 'google') {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          try {
            // Force refresh the token
            final newIdToken = await currentUser.getIdToken(true);
            final newRefreshToken = currentUser.refreshToken;
            
            if (newIdToken != null && newRefreshToken != null) {
              final newExpiresAt = currentTimestamp + 3600; // 1 hour
              final existingUserData = await getUserData();

              await saveTokens(
                accessToken: newIdToken,
                refreshToken: newRefreshToken,
                userData: existingUserData,
                expiresAt: newExpiresAt,
                loginMethod: loginMethod,
              );
              
              print('Firebase token refreshed successfully');
              return true;
            }
          } catch (e) {
            print('Firebase token refresh failed, trying REST API: $e');
            // Fall through to REST API method
          }
        }
      }

      // Fallback to REST API method (works for both email and Google)
      final url = 'https://securetoken.googleapis.com/v1/token?key=$firebaseApiKey';
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'grant_type': 'refresh_token',
          'refresh_token': refreshToken,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final newAccessToken = data['access_token'];
        final newRefreshToken = data['refresh_token'];
        final expiresIn = int.parse(data['expires_in']);
        final newExpiresAt = currentTimestamp + expiresIn;

        final existingUserData = await getUserData();

        await saveTokens(
          accessToken: newAccessToken,
          refreshToken: newRefreshToken,
          userData: existingUserData,
          expiresAt: newExpiresAt,
          loginMethod: loginMethod,
        );
        
        print('Token refreshed successfully via REST API');
        return true;
      } else {
        print("❌ Refresh failed: ${response.body}");
        return false;
      }
    } catch (e) {
      print('Error refreshing token: $e');
      return false;
    }
  }

  // Get valid access token (unchanged)
  static Future<String?> getValidAccessToken() async {
    final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final accessToken = await getAccessToken();
    final expiresAt = await getExpiresAt();

    // Check if access token is still valid (with 60 second buffer)
    if (accessToken != null && expiresAt != null && currentTimestamp < expiresAt - 60) {
      return accessToken;
    }

    // Try to refresh the token
    final refreshed = await refreshAccessToken();
    if (refreshed) {
      return await getAccessToken();
    }

    return null;
  }

  // Helper method to check if user is signed in with Google
  static Future<bool> isGoogleUser() async {
    final loginMethod = await getLoginMethod();
    return loginMethod == 'google';
  }

  // Helper method to get current Firebase user
  static User? getCurrentFirebaseUser() {
    return FirebaseAuth.instance.currentUser;
  }
}