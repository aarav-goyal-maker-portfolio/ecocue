

// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'package:ecohealth/constants/global_secrets.dart';
import 'package:ecohealth/screens/helper_screens/daily_log_page.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ecohealth/services/notification_service.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class TokenManager {
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userDataKey = 'user_data';
  static const String _expiresAtKey = 'expires_at';
  static const String _loginMethodKey = 'login_method';

  static const String firebaseApiKey = GlobalSecrets.firebaseApiKey;
  static const String backendUrl = 'https://bckn.bytespheredigital.com/api/auth/social-login';

  /// Get the device's IANA timezone identifier based on offset
  static String _getDeviceTimezone() {
    final offset = DateTime.now().timeZoneOffset;
    final hours = offset.inHours;
    final minutes = offset.inMinutes.abs() % 60;

    // Common timezone mappings based on offset
    const timezones = {
      330: 'Asia/Kolkata',      // +5:30
      240: 'Asia/Dubai',        // +4:00
      -300: 'America/New_York', // -5:00
      -480: 'America/Los_Angeles', // -8:00
      0: 'Europe/London',       // +0:00
      60: 'Europe/Paris',       // +1:00
      480: 'Asia/Singapore',    // +8:00
      540: 'Asia/Tokyo',        // +9:00
      180: 'Asia/Riyadh',       // +3:00
      -240: 'America/Toronto',  // -4:00
      600: 'Australia/Sydney',  // +10:00
    };

    final offsetMinutes = hours * 60 + (hours >= 0 ? minutes : -minutes);
    return timezones[offsetMinutes] ?? 'Asia/Kolkata';
  }
  // Web client ID from google-services.json (client_type 3)
  static const String googleServerClientId =
      '1074589421259-ap7phdb3gjgh5kc4mdpcoeur8id66e3g.apps.googleusercontent.com';

  // Apple Sign-In configuration for Android/Web
  static const String appleServiceId = 'com.health.ecocue';
  static const String appleRedirectUri =
      'https://bckn.bytespheredigital.com/callbacks/sign_in_with_apple';

  static Future<String?> _getFcmTokenBestEffort() async {
    try {
      final token = await NotificationService.getToken();
      if (token == null || token.isEmpty) return null;
      return token;
    } catch (e) {
      return null;
    }
  }

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    Map<String, dynamic>? userData,
    int? expiresAt,
    String? loginMethod,
  }) async {
    print('💾 Saving tokens to SharedPreferences...');
    print('💾 Access token length: ${accessToken.length}');
    print('💾 Refresh token length: ${refreshToken.length}');
    print('💾 ExpiresAt: $expiresAt');
    print('💾 Login method: $loginMethod');
    print('💾 User data: $userData');
    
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
    
    print('✅ Tokens saved successfully');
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

static Future<Map<String, dynamic>?> signInWithGoogle() async {
  try {
    print('Starting Google Sign-In...');

    // Aggressively clear any cached credentials
    try {
      print('Disconnecting any existing Google account...');
      await GoogleSignIn.instance.disconnect();
    } catch (e) {
      print('Disconnect not needed or failed: $e');
    }
    
    try {
      print('Signing out from Google...');
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      print('Sign out failed: $e');
    }

    // Initialize GoogleSignIn instance with server client ID
    print('Initializing Google Sign-In...');
    await GoogleSignIn.instance.initialize(
      serverClientId: googleServerClientId,
    );

    // Authenticate the user
    print('Requesting Google authentication...');
    final GoogleSignInAccount? googleUser =
        await GoogleSignIn.instance.authenticate();
    
    if (googleUser == null) {
      print('User cancelled Google Sign-In');
      return {'success': false, 'error': 'Sign-in cancelled by user'};
    }

    print('Google user authenticated: ${googleUser.email}');

    // Get the ID token for Firebase
    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

    if (googleAuth.idToken == null) {
      print('Failed to get Google ID token');
      return {'success': false, 'error': 'Failed to get Google ID token'};
    }

    // Get access token using authorizationClient
    final GoogleSignInClientAuthorization? clientAuth = await googleUser
        .authorizationClient
        .authorizationForScopes(['email', 'profile']);

    if (clientAuth?.accessToken == null) {
      print('Failed to get Google access token');
      return {'success': false, 'error': 'Failed to get Google access token'};
    }

    print('Got Google tokens, preparing for backend authentication...');

    final String googleIdToken = googleAuth.idToken!;
    print('Google ID token: $googleIdToken');

    // Get Google user profile info
    final String? photoUrl = googleUser.photoUrl;
    final String? displayName = googleUser.displayName;
    final String email = googleUser.email;

    print('Google user info - Email: $email, Name: $displayName, Photo: $photoUrl');

    // Call your backend API with the Google ID token and profile info
    final backendResult = await _callBackendSocialLogin(
      googleIdToken,
      photoUrl: photoUrl,
      displayName: displayName,
    );

    if (backendResult['success'] == true) {
      final backendData = backendResult['data'];
      bool isProfileComplete = backendData['user']?['profileComplete'] ?? false;
      // Calculate expiration time
      final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final expiresInValue = backendData['expiresIn'];
      final expiresIn = expiresInValue is int ? expiresInValue : int.parse(expiresInValue.toString());
      final expiresAt = currentTimestamp + expiresIn;
      print('Saving backend tokens and user data...');

      // Save backend tokens and user data (backend tokens take priority)
      await saveTokens(
        accessToken: backendData['accessToken'],  // Use backend access token
        refreshToken: backendData['refreshToken'], // Use backend refresh token
        expiresAt: expiresAt,
        userData: backendData['user'],
        loginMethod: 'google',
      );

      print('Google Sign-In with backend integration completed successfully');

      return {
        'success': true,
        'email': backendData['user']['email'],
        'isProfileComplete': isProfileComplete
      };
    } else {
      print('Backend authentication failed');
      
      // Clean up on backend failure
      await GoogleSignIn.instance.signOut();
      await FirebaseAuth.instance.signOut();
      
      return {
        'success': false, 
        'error': backendResult['message'] ?? 'Backend authentication failed'
      };
    }
  } catch (e) {
    print('Google Sign-In error: $e');

    // Sign out from Google and Firebase on error
    try {
      await GoogleSignIn.instance.signOut();
      await FirebaseAuth.instance.signOut();
    } catch (signOutError) {
      print('Error during cleanup: $signOutError');
    }

    return {'success': false, 'error': e.toString()};
  }
}

  // Sign in with Apple
  static Future<Map<String, dynamic>?> signInWithApple() async {
    try {
      print('Starting Apple Sign-In...');

      // Check if Apple Sign In is available
      final isAvailable = await SignInWithApple.isAvailable();
      if (!isAvailable) {
        print('Apple Sign-In is not available on this device');
        return {'success': false, 'error': 'Apple Sign-In is not available'};
      }

      // Request Apple credentials
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        // Web authentication options required for Android
        webAuthenticationOptions: Platform.isAndroid
            ? WebAuthenticationOptions(
                clientId: appleServiceId,
                redirectUri: Uri.parse(appleRedirectUri),
              )
            : null,
      );

      print('Apple credential received');
      print('User identifier: ${appleCredential.userIdentifier}');
      print('Email: ${appleCredential.email}');
      print('Given name: ${appleCredential.givenName}');
      print('Family name: ${appleCredential.familyName}');

      // Get the identity token
      final String? identityToken = appleCredential.identityToken;
      if (identityToken == null) {
        print('Failed to get Apple identity token');
        return {'success': false, 'error': 'Failed to get Apple identity token'};
      }

      // Create an OAuthCredential for Firebase
      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken: identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      // Sign in to Firebase with the Apple credential
      final userCredential = await FirebaseAuth.instance.signInWithCredential(oauthCredential);

      // Get the Firebase ID token for backend auth
      final firebaseIdToken = await userCredential.user?.getIdToken();

      if (firebaseIdToken == null) {
        print('Failed to get Firebase ID token');
        return {'success': false, 'error': 'Failed to get Firebase ID token'};
      }

      // Build display name from Apple credential (only provided on first sign in)
      String? displayName;
      if (appleCredential.givenName != null || appleCredential.familyName != null) {
        displayName = [appleCredential.givenName, appleCredential.familyName]
            .where((n) => n != null && n.isNotEmpty)
            .join(' ');
        if (displayName.isEmpty) displayName = null;
      }

      // Use Firebase display name as fallback
      displayName ??= userCredential.user?.displayName;

      print('Got Firebase ID token, calling backend...');

      // Call backend with the Firebase ID token
      final backendResult = await _callBackendAppleLogin(
        firebaseIdToken,
        displayName: displayName,
        email: appleCredential.email ?? userCredential.user?.email,
      );

      if (backendResult['success'] == true) {
        final backendData = backendResult['data'];
        bool isProfileComplete = backendData['user']?['profileComplete'] ?? false;

        final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final expiresInValue = backendData['expiresIn'];
        final expiresIn = expiresInValue is int ? expiresInValue : int.parse(expiresInValue.toString());
        final expiresAt = currentTimestamp + expiresIn;

        print('Saving backend tokens and user data...');

        await saveTokens(
          accessToken: backendData['accessToken'],
          refreshToken: backendData['refreshToken'],
          expiresAt: expiresAt,
          userData: backendData['user'],
          loginMethod: 'apple',
        );

        print('Apple Sign-In with backend integration completed successfully');

        return {
          'success': true,
          'email': backendData['user']['email'],
          'isProfileComplete': isProfileComplete
        };
      } else {
        print('Backend authentication failed');

        await FirebaseAuth.instance.signOut();

        return {
          'success': false,
          'error': backendResult['message'] ?? 'Backend authentication failed'
        };
      }
    } on SignInWithAppleAuthorizationException catch (e) {
      print('Apple Sign-In authorization error: ${e.code} - ${e.message}');

      if (e.code == AuthorizationErrorCode.canceled) {
        return {'success': false, 'error': 'Sign-in cancelled by user'};
      }

      return {'success': false, 'error': 'Apple Sign-In failed: ${e.message}'};
    } catch (e) {
      print('Apple Sign-In error: $e');

      try {
        await FirebaseAuth.instance.signOut();
      } catch (signOutError) {
        print('Error during cleanup: $signOutError');
      }

      return {'success': false, 'error': e.toString()};
    }
  }

  // Backend API call method for Apple login
  static Future<Map<String, dynamic>> _callBackendAppleLogin(
    String idToken, {
    String? displayName,
    String? email,
  }) async {
    try {
      print('🍎 Calling backend social login for Apple...');
      print('🍎 URL: $backendUrl');
      print('🍎 Display Name: $displayName');
      print('🍎 Email: $email');

      final fcmToken = await _getFcmTokenBestEffort();

      // Backend only accepts idToken - it extracts user info from Firebase token
      final timezone = _getDeviceTimezone();
      final response = await http.post(
        Uri.parse(backendUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idToken': idToken,
          'timezone': timezone,
          if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
        }),
      ).timeout(const Duration(seconds: 30));

      print('🟢 Backend response status: ${response.statusCode}');
      print('🟢 Backend response body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['success'] == true) {
          print('✅ Backend Apple authentication successful!');
          return {'success': true, 'data': responseData};
        } else {
          print('❌ Backend returned success=false: ${responseData['message']}');
          return {
            'success': false,
            'message': responseData['message'] ?? 'Backend authentication failed',
          };
        }
      } else {
        print('❌ Backend error status ${response.statusCode}: ${response.body}');
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
        };
      }
    } catch (e) {
      print('❌ Network error calling backend: $e');
      return {'success': false, 'message': 'Network error. Please check your connection and try again.'};
    }
  }

  // Backend API call method
  static Future<Map<String, dynamic>> _callBackendSocialLogin(
    String idToken, {
    String? photoUrl,
    String? displayName,
  }) async {
    try {
      print('🔵 Calling backend social login...');
      print('🔵 URL: $backendUrl');
      print('🔵 ID Token (first 50 chars): ${idToken.substring(0, 50)}...');
      print('🔵 Photo URL: $photoUrl');
      print('🔵 Display Name: $displayName');

      final fcmToken = await _getFcmTokenBestEffort();

      final timezone = _getDeviceTimezone();
      final response = await http.post(
        Uri.parse(backendUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idToken': idToken,
          'timezone': timezone,
          if (photoUrl != null) 'photoUrl': photoUrl,
          if (displayName != null) 'displayName': displayName,
          if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
        }),
      ).timeout(const Duration(seconds: 30));

      print('🟢 Backend response status: ${response.statusCode}');
      print('🟢 Backend response body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('🟢 Parsed response data: $responseData');
        print('🟢 Response data type: ${responseData.runtimeType}');
        print('🟢 Response success field: ${responseData['success']}');
        print('🟢 Response data keys: ${responseData.keys}');
        
        if (responseData['success'] == true) {
          print('✅ Backend authentication successful!');
          print('✅ User data: ${responseData['user']}');
          print('✅ Access token present: ${responseData['accessToken'] != null}');
          print('✅ Refresh token present: ${responseData['refreshToken'] != null}');
          print('✅ ExpiresIn: ${responseData['expiresIn']}');
          return {'success': true, 'data': responseData};
        } else {
          print('❌ Backend returned success=false: ${responseData['message']}');
          return {
            'success': false,
            'message': responseData['message'] ?? 'Backend authentication failed',
          };
        }
      } else {
        print('❌ Backend error status ${response.statusCode}: ${response.body}');
        try {
          final errorData = jsonDecode(response.body);
          print('❌ Parsed error data: $errorData');
        } catch (e) {
          print('❌ Could not parse error response as JSON');
        }
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode} - ${response.body}',
        };
      }
    } catch (e) {
      print('❌ Network error calling backend: $e');
      return {'success': false, 'message': 'Network error. Please check your connection and try again.'};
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
      WeeklySummaryService.onUserSignOut();

      print('Sign out completed');
    } catch (e) {
      print('Error during sign out: $e');
      // Still clear tokens even if sign out fails
      await clearTokens();
    }
  }

  // Updated refresh token method - uses custom backend for token refresh
  // Returns: true = success, false = auth failure (should logout), null = network error (should retry)
  static Future<bool?> _refreshAccessTokenOnce() async {
    try {
      final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final refreshToken = await getRefreshToken();
      final loginMethod = await getLoginMethod();

      if (refreshToken == null) {
        print('No refresh token found');
        return false; // Auth failure - no token to refresh
      }

      print('🔄 Refreshing access token using backend...');

      // Call backend token refresh endpoint with timeout
      final url = 'https://bckn.bytespheredigital.com/api/auth/refresh-token';
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      ).timeout(const Duration(seconds: 15));

      print('🟢 Token refresh response status: ${response.statusCode}');
      print('🟢 Token refresh response body: ${response.body}');

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded is! Map<String, dynamic>) {
          print('❌ Refresh response not a JSON object');
          return null; // Unexpected server response; treat as temporary error
        }

        if (decoded['success'] == true) {
          final tokenDataRaw = decoded['data'] ?? decoded;
          if (tokenDataRaw is! Map<String, dynamic>) {
            print('❌ Refresh response missing token data');
            return null;
          }

          final newAccessToken = tokenDataRaw['accessToken'];
          final newRefreshToken = tokenDataRaw['refreshToken'];
          final expiresIn = int.tryParse(tokenDataRaw['expiresIn'].toString()) ?? 3600;
          final newExpiresAt = currentTimestamp + expiresIn;

          final existingUserData = await getUserData();

          if (newAccessToken == null || newRefreshToken == null) {
            print('❌ Refresh response missing access/refresh token');
            return null;
          }

          await saveTokens(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken,
            userData: existingUserData,
            expiresAt: newExpiresAt,
            loginMethod: loginMethod,
          );

          print('✅ Token refreshed successfully via backend');
          return true;
        } else {
          print("❌ Backend refresh failed: ${decoded['message']}");
          return false; // Auth failure - backend rejected the token
        }
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        print("❌ Refresh token invalid (${response.statusCode})");
        return false; // Auth failure - token is invalid
      } else {
        print("❌ Refresh failed with status ${response.statusCode}: ${response.body}");
        return null; // Server error - might be temporary, should retry
      }
    } on SocketException catch (e) {
      print('Network error refreshing token: $e');
      return null; // Network error - should retry
    } on http.ClientException catch (e) {
      print('Client error refreshing token: $e');
      return null; // Network error - should retry
    } catch (e) {
      if (e.toString().contains('TimeoutException')) {
        print('Timeout refreshing token: $e');
        return null; // Timeout - should retry
      }
      print('Error refreshing token: $e');
      return null; // Unknown error - treat as network issue, should retry
    }
  }

  // Refresh with retry logic - only returns false for definite auth failures
  static Future<bool?> refreshAccessToken() async {
    const maxRetries = 3;
    const baseDelay = Duration(seconds: 1);

    for (int attempt = 0; attempt < maxRetries; attempt++) {
      if (attempt > 0) {
        // Exponential backoff: 1s, 2s, 4s
        final delay = baseDelay * (1 << (attempt - 1));
        print('🔄 Retry attempt $attempt after ${delay.inSeconds}s delay...');
        await Future.delayed(delay);
      }

      final result = await _refreshAccessTokenOnce();

      if (result == true) {
        return true; // Success
      } else if (result == false) {
        return false; // Definite auth failure, don't retry
      }
      // result == null means network/temporary error, continue retrying
      print('⚠️ Token refresh attempt ${attempt + 1}/$maxRetries failed (network error), will retry...');
    }

    print('❌ All token refresh attempts failed due to network issues');
    return null;
  }

  static int? _tryGetJwtExp(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return null;
      final payload = parts[1];
      final normalized = payload.padRight((payload.length + 3) & ~3, '=');
      final decoded = utf8.decode(base64Url.decode(normalized));
      final jsonPayload = json.decode(decoded);
      if (jsonPayload is! Map<String, dynamic>) return null;
      final exp = jsonPayload['exp'];
      if (exp is int) return exp;
      if (exp is num) return exp.toInt();
      if (exp is String) return int.tryParse(exp);
      return null;
    } catch (_) {
      return null;
    }
  }

  static int? _minNonNullInt(int? a, int? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a < b ? a : b;
  }

  // Get valid access token - returns existing token if refresh fails (for API retry)
  static Future<String?> getValidAccessToken() async {
    final currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final accessToken = await getAccessToken();
    final expiresAt = await getExpiresAt();

    // Derive expiry from JWT itself (more reliable than stored expiry if it was saved incorrectly).
    final jwtExp = accessToken != null ? _tryGetJwtExp(accessToken) : null;
    final effectiveExpiresAt = _minNonNullInt(expiresAt, jwtExp);

    // Check if access token is still valid (with 60 second buffer)
    if (accessToken != null &&
        effectiveExpiresAt != null &&
        currentTimestamp < effectiveExpiresAt - 60) {
      return accessToken;
    }

    // Token expired or missing - try to refresh
    final refreshed = await refreshAccessToken();
    if (refreshed == true) {
      // Refresh succeeded - return new token
      return await getAccessToken();
    }

    // Definite auth failure (invalid/expired refresh token) -> clear session.
    if (refreshed == false) {
      print('❌ Refresh token rejected; signing out');
      await signOut();
      return null;
    }

    // Temporary/network failure -> keep existing token (some requests may still succeed).
    if (accessToken != null) {
      print('⚠️ Refresh failed due to network/temporary error; using existing token');
      return accessToken;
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
