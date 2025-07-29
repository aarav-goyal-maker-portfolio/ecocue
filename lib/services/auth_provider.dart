// lib/core/provider/auth_provider.dart
import 'package:flutter/material.dart';
import '../../services/token_manager.dart';

class AuthProvider extends ChangeNotifier {
  bool _isSignedIn = false;
  bool _isLoading = true;

  bool get isSignedIn => _isSignedIn;
  bool get isLoading => _isLoading;

  AuthProvider() {
    _checkInitialAuthState();
  }

  Future<void> _checkInitialAuthState() async {
    try {
      final token = await TokenManager.getValidAccessToken();
      _isSignedIn = token != null;
    } catch (e) {
      _isSignedIn = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Call this after successful sign-in in your UI
  Future<void> signIn() async {
    _isSignedIn = true;
    notifyListeners();
  }

  // Call this after sign-out in your UI
  Future<void> signOut() async {
    _isSignedIn = false;
    notifyListeners();
  }
}