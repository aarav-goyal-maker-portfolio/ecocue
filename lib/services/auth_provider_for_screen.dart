// lib/core/provider/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ecohealth/services/notification_service.dart';
import '../../services/token_manager.dart';

class AuthProvider extends ChangeNotifier {
  bool _isSignedIn = false;
  SharedPreferences? _prefs;

  bool get isSignedIn {
    return _isSignedIn;
  }

  AuthProvider() {
    _initializeSync();
  }

  // This runs synchronously - instant startup
  void _initializeSync() {
    _loadSyncAuthState();
    _validateAuthInBackground(); // Run validation in background
  }

  // Load auth state synchronously from cache
  void _loadSyncAuthState() {
    SharedPreferences.getInstance().then((prefs) {
      _prefs = prefs;
      // Check if we have tokens stored (instant check)
      final hasAccessToken = prefs.getString('access_token')?.isNotEmpty ?? false;
      final hasRefreshToken = prefs.getString('refresh_token')?.isNotEmpty ?? false;
      
      
      _isSignedIn = hasAccessToken && hasRefreshToken;
      notifyListeners();
    });
  }

  // Validate tokens in background (like big apps do)
  Future<void> _validateAuthInBackground() async {
    try {
      // This checks if tokens are valid and refreshes if needed
      final validToken = await TokenManager.getValidAccessToken();
      final newAuthState = validToken != null;

      // Only notify if state changed
      if (_isSignedIn != newAuthState) {
        _isSignedIn = newAuthState;
        notifyListeners();

        // If token is invalid, clear everything
        if (!newAuthState) {
          await TokenManager.clearTokens();
        }
      }

      // Register FCM token if user is authenticated
      if (newAuthState) {
        NotificationService.registerTokenWithBackend();
      }
    } catch (e) {
      // If validation fails, user is not signed in
      if (_isSignedIn) {
        _isSignedIn = false;
        await TokenManager.clearTokens();
        notifyListeners();
      }
    }
  }

  // Call this after successful login
  Future<void> signIn() async {
    _isSignedIn = true;
    notifyListeners();

    await _validateAuthInBackground();

    // Register FCM token with backend after successful sign-in
    // IMPORTANT: Await this to ensure token is registered before navigation
    await NotificationService.registerTokenWithBackend();
  }

  // Call this when user logs out
  Future<void> signOut() async {
    // Unregister FCM token from backend before sign-out
    await NotificationService.unregisterToken();

    _isSignedIn = false;
    notifyListeners();
  }

  // Force refresh auth state (useful for manual checks)
  Future<void> refreshAuthState() async {
    await _validateAuthInBackground();
  }
}