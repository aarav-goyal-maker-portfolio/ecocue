// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:ecohealth/constants/global_secrets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class TokenManager {
  static const String _accessTokenKey = 'access_token'; // Updated to match TokenStorage
  static const String _refreshTokenKey = 'refresh_token'; // Updated to match TokenStorage
  static const String _userDataKey = 'user_data';
  static const String _expiresAtKey = 'expires_at'; // New key for expiration
  
  // Add your Firebase API key here
  static const String firebaseApiKey = GlobalSecrets.firebaseApiKey;

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    Map<String, dynamic>? userData,
    int? expiresAt,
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
  }

  static Future<bool> isLoggedIn() async {
    final accessToken = await getAccessToken();
    return accessToken != null && accessToken.isNotEmpty;
  }

  // Updated to use Firebase token refresh
  static Future<bool> refreshAccessToken() async {
    try {
      final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final refreshToken = await getRefreshToken();
      
      if (refreshToken == null) {
        print('No refresh token found');
        return false;
      }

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
        final expiresIn = int.parse(data['expires_in']); // in seconds
        final newExpiresAt = currentTimestamp + expiresIn;

        // Get existing user data to preserve it
        final existingUserData = await getUserData();

        await saveTokens(
          accessToken: newAccessToken,
          refreshToken: newRefreshToken,
          userData: existingUserData,
          expiresAt: newExpiresAt,
        );
        
        print('Token refreshed successfully');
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

  // New method to get a valid access token (handles refresh automatically)
  static Future<String?> getValidAccessToken() async {
    final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final accessToken = await getAccessToken();
    final expiresAt = await getExpiresAt();

    // Check if access token is still valid (with 60 second buffer)
    if (accessToken != null && expiresAt != null && currentTimestamp < expiresAt - 60) {
      return accessToken; // Still valid
    }

    // Try to refresh the token
    final refreshed = await refreshAccessToken();
    if (refreshed) {
      return await getAccessToken();
    }

    return null; // Couldn't refresh
  }
}