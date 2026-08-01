import 'dart:convert';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/models/eco_points_models.dart';
import 'package:ecohealth/services/api_service.dart';

class EcoPointsService {
  static const String _baseUrl = '${ApiService.baseUrl}/api';

  // Cache for the profile data
  static EcoPointsProfile? _cachedProfile;
  static DateTime? _lastFetchTime;
  static const Duration _cacheValidDuration = Duration(minutes: 5);

  /// Fetch the user's current EcoPoints profile
  static Future<EcoPointsProfile?> getProfile({bool forceRefresh = false}) async {
    // Return cached if valid and not forcing refresh
    if (!forceRefresh && _isCacheValid()) {
      return _cachedProfile;
    }

    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return _cachedProfile ?? EcoPointsProfile.empty();
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/gamification/profile'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _cachedProfile = EcoPointsProfile.fromJson(data);
        _lastFetchTime = DateTime.now();
        return _cachedProfile;
      }

      // Return cached or empty on error
      return _cachedProfile ?? EcoPointsProfile.empty();
    } catch (e) {
      // Return stale cache on error rather than null
      return _cachedProfile ?? EcoPointsProfile.empty();
    }
  }

  /// Parse gamification block from any API response and return a PointsChangeEvent
  /// Returns null if no gamification data present or no points change
  static PointsChangeEvent? parseGamificationResponse(
    Map<String, dynamic> responseData,
  ) {
    final gamificationData = responseData['gamification'] as Map<String, dynamic>?;
    if (gamificationData == null) return null;

    final previousPoints = _cachedProfile?.currentPoints ?? 0;
    final newPoints = gamificationData['ecoPoints'] as int? ?? previousPoints;

    // Update cache with new data
    _updateCacheFromGamification(gamificationData);

    // Only emit event if there's actually a change
    final delta = gamificationData['pointsDelta'] as int? ?? (newPoints - previousPoints);
    if (delta == 0 && newPoints == previousPoints) return null;

    return PointsChangeEvent.fromApiResponse(
      previousPoints: previousPoints,
      gamificationData: gamificationData,
    );
  }

  /// Update the cached profile from a gamification response block
  static void _updateCacheFromGamification(Map<String, dynamic> gamificationData) {
    final newPoints = gamificationData['ecoPoints'] as int?;
    final streak = gamificationData['streak'] as Map<String, dynamic>?;

    if (_cachedProfile == null) {
      _cachedProfile = EcoPointsProfile(
        currentPoints: newPoints ?? 0,
        dailyLogStreak: streak?['dailyLog'] ?? 0,
        communityPostStreak: streak?['communityPosting'] ?? 0,
      );
    } else {
      _cachedProfile = _cachedProfile!.copyWith(
        currentPoints: newPoints ?? _cachedProfile!.currentPoints,
        dailyLogStreak: streak?['dailyLog'] ?? _cachedProfile!.dailyLogStreak,
        communityPostStreak: streak?['communityPosting'] ?? _cachedProfile!.communityPostStreak,
      );
    }
    _lastFetchTime = DateTime.now();
  }

  /// Get current cached points (for quick access without API call)
  static int get cachedPoints => _cachedProfile?.currentPoints ?? 0;

  /// Check if we have cached data
  static bool get hasCachedData => _cachedProfile != null;

  /// Clear cache (call on sign-out)
  static void clearCache() {
    _cachedProfile = null;
    _lastFetchTime = null;
  }

  static bool _isCacheValid() {
    return _cachedProfile != null &&
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!) < _cacheValidDuration;
  }
}
