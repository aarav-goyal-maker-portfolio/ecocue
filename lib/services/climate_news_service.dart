import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/models/climate_news_models.dart';
import 'package:ecohealth/services/api_service.dart';

class ClimateNewsService {
  static const String _baseUrl = '${ApiService.baseUrl}/api';

  // In-memory cache
  static List<ClimateNewsArticle>? _cachedArticles;
  static DateTime? _lastFetchTime;
  static const Duration _cacheValidDuration = Duration(minutes: 30);

  /// Fetch climate news articles
  static Future<List<ClimateNewsArticle>> getClimateNews({
    bool forceRefresh = false,
    int limit = 10,
  }) async {
    // Return cached data if valid and not forcing refresh
    if (!forceRefresh && _isCacheValid()) {
      return _cachedArticles ?? [];
    }

    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        // Return cached data as fallback
        return _cachedArticles ?? [];
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/news/climate?limit=$limit'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final newsResponse = ClimateNewsResponse.fromJson(data);

        if (newsResponse.success) {
          _cachedArticles = newsResponse.articles;
          _lastFetchTime = DateTime.now();
          return _cachedArticles!;
        }
      }

      // On API failure, return cached data
      debugPrint('Failed to fetch climate news: ${response.statusCode}');
      return _cachedArticles ?? [];
    } catch (e) {
      debugPrint('Error fetching climate news: $e');
      // Return cached data on error
      return _cachedArticles ?? [];
    }
  }

  /// Check if cache is valid
  static bool _isCacheValid() {
    return _cachedArticles != null &&
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!) < _cacheValidDuration;
  }

  /// Check if we have cached data
  static bool get hasCachedData =>
      _cachedArticles != null && _cachedArticles!.isNotEmpty;

  /// Get cached articles without fetching
  static List<ClimateNewsArticle> get cachedArticles => _cachedArticles ?? [];

  /// Clear cache (call on sign-out)
  static void clearCache() {
    _cachedArticles = null;
    _lastFetchTime = null;
  }
}
