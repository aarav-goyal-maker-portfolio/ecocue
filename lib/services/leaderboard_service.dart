import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/models/leaderboard_models.dart';
import 'package:ecohealth/services/api_service.dart';

class LeaderboardService {
  static const String _baseUrl = '${ApiService.baseUrl}/api';

  // Cache for leaderboard data per period
  static final Map<LeaderboardPeriod, LeaderboardResponse?> _cache = {};
  static final Map<LeaderboardPeriod, DateTime?> _lastFetchTime = {};
  static const Duration _cacheValidDuration = Duration(minutes: 2);

  /// Fetch leaderboard data with caching
  static Future<LeaderboardResponse?> getLeaderboard({
    LeaderboardPeriod period = LeaderboardPeriod.allTime,
    int limit = 50,
    int offset = 0,
    bool forceRefresh = false,
  }) async {
    // Return cached if valid and first page
    if (!forceRefresh && offset == 0 && _isCacheValid(period)) {
      return _cache[period];
    }

    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) return _cache[period];

      // Get current user ID for marking current user in results
      final userData = await TokenManager.getUserData();
      final currentUserId = userData?['uid'] ?? userData?['id'];

      final queryParams = {
        'period': period.value,
        'limit': limit.toString(),
        'offset': offset.toString(),
        'includeUser': 'true',
      };

      final uri = Uri.parse('$_baseUrl/gamification/leaderboard')
          .replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final leaderboardResponse = LeaderboardResponse.fromJson(
          data,
          currentUserId: currentUserId,
        );

        // Cache only first page
        if (offset == 0) {
          _cache[period] = leaderboardResponse;
          _lastFetchTime[period] = DateTime.now();
        }

        return leaderboardResponse;
      }

      return _cache[period];
    } catch (e) {
      debugPrint('Error fetching leaderboard: $e');
      return _cache[period];
    }
  }

  /// Load more entries for pagination
  static Future<List<LeaderboardEntry>> loadMore({
    required LeaderboardPeriod period,
    required int offset,
    int limit = 50,
  }) async {
    final response = await getLeaderboard(
      period: period,
      limit: limit,
      offset: offset,
      forceRefresh: true,
    );
    return response?.entries ?? [];
  }

  static bool _isCacheValid(LeaderboardPeriod period) {
    return _cache[period] != null &&
        _lastFetchTime[period] != null &&
        DateTime.now().difference(_lastFetchTime[period]!) < _cacheValidDuration;
  }

  /// Clear cache (call on sign-out)
  static void clearCache() {
    _cache.clear();
    _lastFetchTime.clear();
  }
}
