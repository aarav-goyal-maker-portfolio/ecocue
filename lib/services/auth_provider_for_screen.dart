// lib/core/provider/auth_provider.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ecohealth/services/notification_service.dart';
import 'package:ecohealth/services/onboarding_service.dart';
import 'package:ecohealth/services/api_service.dart';
import '../../services/token_manager.dart';

class AuthProvider extends ChangeNotifier {
  bool _isSignedIn = false;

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
      // First check if we have tokens stored at all
      final hasStoredTokens = await _hasStoredTokens();

      if (!hasStoredTokens) {
        // No tokens stored - user is definitely not logged in
        if (_isSignedIn) {
          _isSignedIn = false;
          notifyListeners();
        }
        return;
      }

      // We have tokens stored - user should be considered logged in
      // Try to validate/refresh them, but don't log out on failure
      final validToken = await TokenManager.getValidAccessToken();

      // getValidAccessToken now returns existing token even if refresh fails
      // It only returns null if there's truly no token stored
      if (validToken != null) {
        if (!_isSignedIn) {
          _isSignedIn = true;
          notifyListeners();
        }
        // Register FCM token if user is authenticated
        NotificationService.registerTokenWithBackend();
        // Keep the backend's reminder timezone in sync with the device
        unawaited(ApiService.syncTimezone());
      } else {
        // No token at all (shouldn't happen if hasStoredTokens was true)
        // This means tokens were cleared or corrupted
        if (_isSignedIn) {
          _isSignedIn = false;
          await TokenManager.clearTokens();
          notifyListeners();
        }
      }
    } catch (e) {
      // On exceptions (network errors, etc.), DON'T clear tokens
      // Keep user logged in - they can retry when network is back
      print('⚠️ Auth validation error (keeping user logged in): $e');

      // If we had tokens stored, keep user logged in despite the error
      final hasStoredTokens = await _hasStoredTokens();
      if (hasStoredTokens && !_isSignedIn) {
        _isSignedIn = true;
        notifyListeners();
      }
    }
  }

  // Helper to check if tokens are stored without validating them
  Future<bool> _hasStoredTokens() async {
    final prefs = await SharedPreferences.getInstance();
    final hasAccessToken = prefs.getString('access_token')?.isNotEmpty ?? false;
    final hasRefreshToken = prefs.getString('refresh_token')?.isNotEmpty ?? false;
    return hasAccessToken && hasRefreshToken;
  }

  // Call this after successful login
  Future<void> signIn() async {
    _isSignedIn = true;
    notifyListeners();

    await _validateAuthInBackground();

    // Register FCM token with backend after successful sign-in
    // Do not block navigation on token registration.
    unawaited(NotificationService.registerTokenWithBackend());
    unawaited(ApiService.syncTimezone());
  }

  // Call this when user logs out
  // NOTE: FCM token should be unregistered by caller BEFORE clearing auth tokens
  // (the API call requires valid authentication)
  Future<void> signOut() async {
    // Clear onboarding completion flag
    await OnboardingService.clearCompletionFlag();

    _isSignedIn = false;
    notifyListeners();
  }

  // Force refresh auth state (useful for manual checks)
  Future<void> refreshAuthState() async {
    await _validateAuthInBackground();
  }
}
