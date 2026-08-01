// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/services/timed_http.dart' as http;

class ApiService {
  static const String baseUrl = 'https://ecocue-api.aaravgoyal.me';

  // Make authenticated API calls - Updated to use Firebase token management
  static Future<http.Response?> makeAuthenticatedRequest({
    required String endpoint,
    String method = 'GET',
    Map<String, dynamic>? body,
    Map<String, String>? additionalHeaders,
  }) async {
    try {
      // Use the new getValidAccessToken method which handles refresh automatically
      String? accessToken = await TokenManager.getValidAccessToken();

      if (accessToken == null) {
        print('No valid access token found');
        return null;
      }

      // Prepare headers
      Map<String, String> headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
        ...?additionalHeaders,
      };

      Uri uri = Uri.parse('$baseUrl$endpoint');
      http.Response response;

      // Make the request based on method
      switch (method.toLowerCase()) {
        case 'post':
          response = await http.post(
            uri,
            headers: headers,
            body: body != null ? json.encode(body) : null,
          );
          break;
        case 'put':
          response = await http.put(
            uri,
            headers: headers,
            body: body != null ? json.encode(body) : null,
          );
          break;
        case 'delete':
          response = await http.delete(uri, headers: headers);
          break;
        default:
          response = await http.get(uri, headers: headers);
      }

      // Handle token expiry (backup check in case Firebase refresh didn't work)
      if (response.statusCode == 401) {
        print('Token expired, attempting to refresh...');
        final refreshed = await TokenManager.refreshAccessToken();

        if (refreshed == true) {
          // Retry the request with new token
          accessToken = await TokenManager.getAccessToken();
          if (accessToken != null) {
            headers['Authorization'] = 'Bearer $accessToken';

            switch (method.toLowerCase()) {
              case 'post':
                response = await http.post(
                  uri,
                  headers: headers,
                  body: body != null ? json.encode(body) : null,
                );
                break;
              case 'put':
                response = await http.put(
                  uri,
                  headers: headers,
                  body: body != null ? json.encode(body) : null,
                );
                break;
              case 'delete':
                response = await http.delete(uri, headers: headers);
                break;
              default:
                response = await http.get(uri, headers: headers);
            }
          }
        } else if (refreshed == false) {
          // Refresh failed - DON'T clear tokens here
          // Let AuthProvider handle logout based on definite auth failures
          // This prevents logging out users due to temporary network issues
          print('Token refresh failed, returning 401 response');
        } else {
          // Network/temporary error while refreshing
          print('Token refresh skipped due to network/temporary error');
        }
      }

      return response;
    } catch (e) {
      print('API request error: $e');
      return null;
    }
  }

  // Get user profile - No changes needed, works with existing structure
  static Future<Map<String, dynamic>?> getUserProfile() async {
    final response = await makeAuthenticatedRequest(
      endpoint: '/api/user/profile',
      method: 'GET',
    );

    if (response != null && response.statusCode == 200) {
      final responseData = json.decode(response.body);

      // Handle the new API response structure with 'data' wrapper
      if (responseData['success'] == true && responseData['data'] != null) {
        final userData = responseData['data'];

        // Process the profile picture URL if it exists
        if (userData['profilePictureUrl'] != null &&
            userData['profilePictureUrl'].isNotEmpty) {
          // Ensure the URL is properly formatted
          final profilePictureUrl = userData['profilePictureUrl'] as String;
          userData['profilePictureUrl'] = profilePictureUrl;

          print('Profile picture URL found: $profilePictureUrl');
        } else {
          // Set to null if no profile picture exists
          userData['profilePictureUrl'] = null;
          print('No profile picture URL found');
        }

        // Process timestamps if they exist (convert Firestore timestamp format)
        if (userData['createdAt'] != null &&
            userData['createdAt']['_seconds'] != null) {
          final createdAtSeconds = userData['createdAt']['_seconds'] as int;
          userData['createdAt'] =
              DateTime.fromMillisecondsSinceEpoch(
                createdAtSeconds * 1000,
              ).toIso8601String();
        }

        if (userData['lastUpdatedAt'] != null &&
            userData['lastUpdatedAt']['_seconds'] != null) {
          final lastUpdatedAtSeconds =
              userData['lastUpdatedAt']['_seconds'] as int;
          userData['lastUpdatedAt'] =
              DateTime.fromMillisecondsSinceEpoch(
                lastUpdatedAtSeconds * 1000,
              ).toIso8601String();
        }

        // If the API returns user data in 'data.user', return that
        if (userData['user'] != null) {
          return userData['user'];
        }

        // Otherwise return the entire data object
        return userData;
      }

      // Fallback for old API structure
      return responseData;
    }

    print('Failed to fetch user profile: ${response?.statusCode}');
    return null;
  }

  // Update user profile - No changes needed, works with existing structure
  static Future<bool> updateUserProfile(Map<String, dynamic> userData) async {
    final response = await makeAuthenticatedRequest(
      endpoint: '/api/user/profile',
      method: 'PUT',
      body: userData,
    );

    if (response != null && response.statusCode == 200) {
      final responseData = json.decode(response.body);

      // Handle the new API response structure
      if (responseData['success'] == true) {
        // Update cached user data if the response includes updated user data
        if (responseData['data'] != null &&
            responseData['data']['user'] != null) {
          await TokenManager.saveTokens(
            accessToken: await TokenManager.getAccessToken() ?? '',
            refreshToken: await TokenManager.getRefreshToken() ?? '',
            userData: responseData['data']['user'],
          );
        }
        return true;
      }
    }
    return false;
  }

  // Helper method to extract user data from API responses - No changes needed
  static Map<String, dynamic>? extractUserData(
    Map<String, dynamic> responseData,
  ) {
    if (responseData['success'] == true && responseData['data'] != null) {
      if (responseData['data']['user'] != null) {
        return responseData['data']['user'];
      }
      return responseData['data'];
    }
    return responseData;
  }

  /// Sync the device's real IANA timezone with the backend (fire-and-forget).
  /// Keeps the 7 PM local reminder slot correct when the user travels or DST
  /// shifts between logins.
  static Future<void> syncTimezone() async {
    try {
      final tz = await TokenManager.getDeviceTimezone();
      await makeAuthenticatedRequest(
        endpoint: '/api/user/timezone',
        method: 'PUT',
        body: {'timezone': tz},
      );
    } catch (e) {
      print('Timezone sync failed (non-fatal): $e');
    }
  }

  // ==================== Notification API Methods ====================

  /// Register FCM token with the backend
  static Future<bool> registerFcmToken(String token) async {
    try {
      final response = await makeAuthenticatedRequest(
        endpoint: '/api/notifications/token',
        method: 'POST',
        body: {'token': token},
      );

      if (response != null && response.statusCode == 200) {
        print('FCM token registered successfully');
        return true;
      }
      print('Failed to register FCM token: ${response?.statusCode}');
      return false;
    } catch (e) {
      print('Error registering FCM token: $e');
      return false;
    }
  }

  /// Remove FCM token from the backend (on logout)
  static Future<bool> removeFcmToken() async {
    try {
      final response = await makeAuthenticatedRequest(
        endpoint: '/api/notifications/token',
        method: 'DELETE',
      );

      if (response != null && response.statusCode == 200) {
        print('FCM token removed successfully');
        return true;
      }
      return false;
    } catch (e) {
      print('Error removing FCM token: $e');
      return false;
    }
  }

  /// Get notification preferences from the backend
  static Future<Map<String, dynamic>?> getNotificationPreferences() async {
    try {
      final response = await makeAuthenticatedRequest(
        endpoint: '/api/notifications/preferences',
        method: 'GET',
      );

      if (response != null && response.statusCode == 200) {
        final responseData = json.decode(response.body);
        return responseData['preferences'];
      }
      return null;
    } catch (e) {
      print('Error getting notification preferences: $e');
      return null;
    }
  }

  /// Update notification preferences on the backend
  static Future<bool> updateNotificationPreferences(
    Map<String, bool> preferences,
  ) async {
    try {
      final response = await makeAuthenticatedRequest(
        endpoint: '/api/notifications/preferences',
        method: 'PUT',
        body: {'preferences': preferences},
      );

      if (response != null && response.statusCode == 200) {
        print('Notification preferences updated successfully');
        return true;
      }
      print('Failed to update notification preferences: ${response?.statusCode}');
      return false;
    } catch (e) {
      print('Error updating notification preferences: $e');
      return false;
    }
  }

  /// Send a test notification (for debugging)
  static Future<bool> sendTestNotification() async {
    try {
      final response = await makeAuthenticatedRequest(
        endpoint: '/api/notifications/test',
        method: 'POST',
      );

      if (response != null && response.statusCode == 200) {
        print('Test notification sent successfully');
        return true;
      }
      return false;
    } catch (e) {
      print('Error sending test notification: $e');
      return false;
    }
  }

  /// Set (or clear, with null) the user's self-chosen daily CO2e goal.
  static Future<bool> updateGoal(double? dailyTargetKg) async {
    try {
      final response = await makeAuthenticatedRequest(
        endpoint: '/api/user/goal',
        method: 'PUT',
        body: {'dailyTargetKg': dailyTargetKg},
      );
      return response != null && response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ——— Block / unblock users (App Store 1.2) ———

  /// Block [targetUid]; their posts and comments disappear from this
  /// account's feeds on the next fetch.
  static Future<bool> blockUser(String targetUid) async {
    try {
      final response = await makeAuthenticatedRequest(
        endpoint: '/api/user/block/$targetUid',
        method: 'POST',
      );
      return response != null && response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> unblockUser(String targetUid) async {
    try {
      final response = await makeAuthenticatedRequest(
        endpoint: '/api/user/block/$targetUid',
        method: 'DELETE',
      );
      return response != null && response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Blocked users for the settings management screen:
  /// [{uid, name, profilePictureUrl}].
  static Future<List<Map<String, dynamic>>?> getBlockedUsers() async {
    try {
      final response = await makeAuthenticatedRequest(
        endpoint: '/api/user/blocked',
        method: 'GET',
      );
      if (response != null && response.statusCode == 200) {
        final body = json.decode(response.body);
        final users = body['data']?['users'] as List?;
        return users?.cast<Map<String, dynamic>>() ?? <Map<String, dynamic>>[];
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
