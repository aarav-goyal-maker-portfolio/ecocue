// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:ecohealth/services/token_manager.dart';
import 'package:http/http.dart' as http;

class AuthService {
  static const String baseUrl = 'https://bckn.bytespheredigital.com';

  // Google login - calls one API that handles both signup and signin
  static Future<Map<String, dynamic>> googleLogin() async {
    try {
      print('Starting Google login...');
      
      // Use TokenManager's Google sign-in method
      final result = await TokenManager.signInWithGoogle();
      
      if (result == null || result['success'] != true) {
        return {
          'success': false,
          'message': result?['error'] ?? 'Google login failed',
        };
      }

      print('Google authentication successful, calling backend...');

      // Call your single backend API that handles both cases
      final backendResult = await _handleGoogleAuth(result['user']);
      
      if (!backendResult['success']) {
        print('Backend API failed: ${backendResult['message']}');
        // Still return success from Google side, but log the backend issue
        return {
          'success': true,
          'user': result['user'],
          'message': 'Google login successful (backend sync warning)',
          'backendWarning': backendResult['message'],
        };
      }

      // Update stored user data with backend response
      if (backendResult['user'] != null) {
        await TokenManager.saveTokens(
          accessToken: await TokenManager.getAccessToken() ?? '',
          refreshToken: await TokenManager.getRefreshToken() ?? '',
          userData: backendResult['user'],
          loginMethod: 'google',
        );
      }

      return {
        'success': true,
        'user': backendResult['user'] ?? result['user'],
        'message': 'Google login successful',
        'isNewUser': result['isNewUser'],
      };

    } catch (e) {
      print('Google login error: $e');
      return {
        'success': false,
        'message': 'Google login error: $e',
      };
    }
  }

  // Single API call that handles both signup and signin
  static Future<Map<String, dynamic>> _handleGoogleAuth(Map<String, dynamic> userData) async {
    try {
      // Single API endpoint that handles both new and existing users
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/google'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${await TokenManager.getAccessToken()}',
        },
        body: json.encode({
          'uid': userData['uid'],
          'email': userData['email'],
          'displayName': userData['displayName'],
          'firstName': userData['displayName']?.split(' ').first ?? '',
          'lastName': userData['displayName']?.split(' ').skip(1).join(' ') ?? '',
          'profilePictureUrl': userData['photoURL'],
          'emailVerified': userData['emailVerified'],
          'provider': 'google',
        }),
      );

      final responseData = json.decode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        return {
          'success': true,
          'user': responseData['data']?['user'],
          'message': responseData['message'] ?? 'Google auth successful',
        };
      } else {
        return {
          'success': false,
          'message': responseData['message'] ?? 'Backend auth failed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Backend error: $e',
      };
    }
  }

  // Sign out method
  static Future<Map<String, dynamic>> signOut() async {
    try {
      await TokenManager.signOut();
      return {
        'success': true,
        'message': 'Signed out successfully',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Sign out error: $e',
      };
    }
  }

  // Check if user is logged in
  static Future<bool> isLoggedIn() async {
    return await TokenManager.isLoggedIn();
  }

  // Get current user data
  static Future<Map<String, dynamic>?> getCurrentUser() async {
    return await TokenManager.getUserData();
  }
}