// lib/core/provider/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/token_manager.dart';

class AuthProvider extends ChangeNotifier {
  bool _isSignedIn = false;
  SharedPreferences? _prefs;

  bool get isSignedIn => _isSignedIn;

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
  }

  // Call this when user logs out
  Future<void> signOut() async {
    _isSignedIn = false;
    notifyListeners();
  }

  // Force refresh auth state (useful for manual checks)
  Future<void> refreshAuthState() async {
    await _validateAuthInBackground();
  }
}
// lib/core/provider/auth_provider.dart
// import 'package:flutter/material.dart';
// import '../../services/token_manager.dart';

// class AuthProvider extends ChangeNotifier {
//   bool _isSignedIn = false;

//   bool get isSignedIn => _isSignedIn;

//   AuthProvider() {
//     // Check auth state in background, don't block UI
//     _checkInitialAuthState();
//   }

//   Future<void> _checkInitialAuthState() async {
//     try {
//       final token = await TokenManager.getValidAccessToken();
//       if (_isSignedIn != (token != null)) {
//         _isSignedIn = token != null;
//         notifyListeners(); // Only notify if state actually changed
//       }
//     } catch (e) {
//       if (_isSignedIn != false) {
//         _isSignedIn = false;
//         notifyListeners();
//       }
//     }
//   }

//   Future<void> signIn() async {
//     _isSignedIn = true;
//     notifyListeners();
//   }

//   Future<void> signOut() async {
//     _isSignedIn = false;
//     notifyListeners();
//   }
// }