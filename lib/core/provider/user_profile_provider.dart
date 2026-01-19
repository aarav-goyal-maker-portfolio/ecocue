import 'package:flutter/foundation.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/token_manager.dart';

class UserProfileProvider extends ChangeNotifier {
  Map<String, dynamic>? _profile;
  bool _isLoading = false;
  bool _hasInitialized = false;
  bool _isDisposed = false;
  DateTime? _lastFetchTime;

  static const Duration _cacheValidDuration = Duration(minutes: 5);

  bool get _isCacheFresh {
    if (_lastFetchTime == null) return false;
    return DateTime.now().difference(_lastFetchTime!) < _cacheValidDuration;
  }

  // Getters
  Map<String, dynamic>? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get hasInitialized => _hasInitialized;

  // Convenience getters
  String? get name => _profile?['name'] ?? _profile?['displayName'];
  String? get profilePictureUrl => _profile?['profilePictureUrl'];
  String? get gender => _profile?['gender'];
  String? get country => _profile?['country'];
  String? get referralCode => _profile?['referralCode'];

  /// Initialize and fetch the initial profile
  void initialize() {
    if (_hasInitialized || _isDisposed) return;
    _hasInitialized = true;
    refreshProfile();
  }

  /// Refresh profile from cache first, then from backend
  Future<void> refreshProfile({bool forceRefresh = false}) async {
    if (_isDisposed) return;

    // Skip API call if cache is fresh and not forcing refresh
    if (!forceRefresh && _isCacheFresh && _profile != null) {
      return;
    }

    _isLoading = true;
    _safeNotifyListeners();

    try {
      // First load from cache for immediate display
      if (!forceRefresh) {
        final cachedData = await TokenManager.getUserData();
        if (!_isDisposed && cachedData != null) {
          _profile = cachedData;
          _safeNotifyListeners();

          // If cache is still fresh, skip API call
          if (_isCacheFresh) {
            _isLoading = false;
            _safeNotifyListeners();
            return;
          }
        }
      }

      // Then fetch fresh data from API
      final freshProfile = await ApiService.getUserProfile();
      if (!_isDisposed && freshProfile != null) {
        _profile = freshProfile;
        _lastFetchTime = DateTime.now();

        // Update cache with fresh data
        final accessToken = await TokenManager.getAccessToken();
        final refreshToken = await TokenManager.getRefreshToken();
        if (accessToken != null && refreshToken != null) {
          await TokenManager.saveTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
            userData: freshProfile,
          );
        }
      }
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// Invalidate cache to force fresh fetch on next refresh
  void invalidateCache() {
    _lastFetchTime = null;
  }

  /// Update the local profile data (useful after edit profile saves)
  void updateProfile(Map<String, dynamic> newProfile) {
    if (_isDisposed) return;
    _profile = newProfile;
    _safeNotifyListeners();
  }

  /// Clear state on logout
  void clear() {
    if (_isDisposed) return;
    _profile = null;
    _hasInitialized = false;
    _lastFetchTime = null;
    _safeNotifyListeners();
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void notifyListeners() {
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
