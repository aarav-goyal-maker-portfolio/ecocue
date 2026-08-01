import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/models/community_models.dart';
import 'package:ecohealth/services/api_service.dart';

class CommunityService {
  static const String _baseUrl = '${ApiService.baseUrl}/api';

  // Cache storage
  static List<Community>? _cachedMyCommunities;
  static List<Community>? _cachedSuggestedCommunities;
  static List<Community>? _cachedAllCommunities;
  static DateTime? _lastMyFetchTime;
  static DateTime? _lastSuggestedFetchTime;
  static DateTime? _lastAllFetchTime;
  static const Duration _cacheValidDuration = Duration(minutes: 5);

  /// Check if my communities cache is valid
  static bool _isMyCacheValid() {
    if (_cachedMyCommunities == null || _lastMyFetchTime == null) return false;
    return DateTime.now().difference(_lastMyFetchTime!) < _cacheValidDuration;
  }

  /// Check if suggested communities cache is valid
  static bool _isSuggestedCacheValid() {
    if (_cachedSuggestedCommunities == null || _lastSuggestedFetchTime == null) {
      return false;
    }
    return DateTime.now().difference(_lastSuggestedFetchTime!) <
        _cacheValidDuration;
  }

  /// Check if all communities cache is valid
  static bool _isAllCacheValid() {
    if (_cachedAllCommunities == null || _lastAllFetchTime == null) return false;
    return DateTime.now().difference(_lastAllFetchTime!) < _cacheValidDuration;
  }

  /// Invalidate all caches
  static void _invalidateCaches() {
    _cachedMyCommunities = null;
    _cachedSuggestedCommunities = null;
    _cachedAllCommunities = null;
    _lastMyFetchTime = null;
    _lastSuggestedFetchTime = null;
    _lastAllFetchTime = null;
  }

  /// Clear cache (call on logout)
  static void clearCache() {
    _invalidateCaches();
  }

  /// Fetch all approved communities
  static Future<CommunitiesResponse> getAllCommunities({
    bool forceRefresh = false,
    int limit = 20,
    String? lastCommunityId,
    String? search,
    CommunityType? type,
  }) async {
    // Return cached first page if valid and no filters/pagination
    if (!forceRefresh &&
        _isAllCacheValid() &&
        lastCommunityId == null &&
        search == null &&
        type == null) {
      return CommunitiesResponse(
        communities: _cachedAllCommunities ?? [],
        hasMore: false,
        count: _cachedAllCommunities?.length ?? 0,
      );
    }

    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return CommunitiesResponse(
          communities: _cachedAllCommunities ?? [],
          hasMore: false,
          count: _cachedAllCommunities?.length ?? 0,
        );
      }

      // Build query parameters
      final queryParams = <String, String>{
        'limit': limit.toString(),
      };
      if (lastCommunityId != null) {
        queryParams['lastCommunityId'] = lastCommunityId;
      }
      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }
      if (type != null) {
        queryParams['type'] = type.name;
      }

      final uri = Uri.parse('$_baseUrl/communities')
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
        final result = CommunitiesResponse.fromJson(data);

        // Only cache first page without filters
        if (lastCommunityId == null && search == null && type == null) {
          _cachedAllCommunities = result.communities;
          _lastAllFetchTime = DateTime.now();
        }

        return result;
      }

      return CommunitiesResponse(
        communities: _cachedAllCommunities ?? [],
        hasMore: false,
        count: _cachedAllCommunities?.length ?? 0,
      );
    } catch (e) {
      debugPrint('Error fetching all communities: $e');
      return CommunitiesResponse(
        communities: _cachedAllCommunities ?? [],
        hasMore: false,
        count: _cachedAllCommunities?.length ?? 0,
      );
    }
  }

  /// Fetch user's joined communities
  static Future<List<Community>> getMyCommunities({
    bool forceRefresh = false,
  }) async {
    // Return cached if valid and not forcing refresh
    if (!forceRefresh && _isMyCacheValid()) {
      return _cachedMyCommunities ?? [];
    }

    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return _cachedMyCommunities ?? [];
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/communities/my-communities'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final result = CommunitiesResponse.fromJson(data);

        _cachedMyCommunities = result.communities;
        _lastMyFetchTime = DateTime.now();
        return _cachedMyCommunities!;
      }

      return _cachedMyCommunities ?? [];
    } catch (e) {
      debugPrint('Error fetching my communities: $e');
      return _cachedMyCommunities ?? [];
    }
  }

  /// Fetch suggested communities for onboarding/discovery
  static Future<List<Community>> getSuggestedCommunities({
    bool forceRefresh = false,
    int limit = 6,
  }) async {
    // Return cached if valid and not forcing refresh
    if (!forceRefresh && _isSuggestedCacheValid()) {
      return _cachedSuggestedCommunities ?? [];
    }

    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return _cachedSuggestedCommunities ?? [];
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/communities/suggested?limit=$limit'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final result = CommunitiesResponse.fromJson(data);

        _cachedSuggestedCommunities = result.communities;
        _lastSuggestedFetchTime = DateTime.now();
        return _cachedSuggestedCommunities!;
      }

      return _cachedSuggestedCommunities ?? [];
    } catch (e) {
      debugPrint('Error fetching suggested communities: $e');
      return _cachedSuggestedCommunities ?? [];
    }
  }

  /// Get community details by ID
  static Future<Community?> getCommunityById(String communityId) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) return null;

      final response = await http.get(
        Uri.parse('$_baseUrl/communities/$communityId'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['data'] != null) {
          return Community.fromJson(data['data'] as Map<String, dynamic>);
        }
        return Community.fromJson(data as Map<String, dynamic>);
      }

      return null;
    } catch (e) {
      debugPrint('Error fetching community by id: $e');
      return null;
    }
  }

  /// Join a community
  static Future<JoinCommunityResult> joinCommunity(String communityId) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return JoinCommunityResult(
          success: false,
          error: 'Not authenticated',
        );
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/communities/$communityId/join'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);

        // Invalidate caches to refresh membership lists
        _invalidateCaches();

        return JoinCommunityResult(
          success: true,
          communityId: data['data']?['communityId']?.toString() ?? communityId,
          communityName: data['data']?['communityName']?.toString(),
        );
      }

      final errorData = json.decode(response.body);
      return JoinCommunityResult(
        success: false,
        error: errorData['message']?.toString() ?? 'Failed to join community',
      );
    } catch (e) {
      debugPrint('Error joining community: $e');
      return JoinCommunityResult(
        success: false,
        error: 'Network error: $e',
      );
    }
  }

  /// Leave a community
  static Future<LeaveCommunityResult> leaveCommunity(String communityId) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return LeaveCommunityResult(
          success: false,
          error: 'Not authenticated',
        );
      }

      final response = await http.delete(
        Uri.parse('$_baseUrl/communities/$communityId/leave'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Invalidate caches
        _invalidateCaches();

        return LeaveCommunityResult(
          success: true,
          communityId: communityId,
        );
      }

      final errorData = json.decode(response.body);
      return LeaveCommunityResult(
        success: false,
        error: errorData['message']?.toString() ?? 'Failed to leave community',
      );
    } catch (e) {
      debugPrint('Error leaving community: $e');
      return LeaveCommunityResult(
        success: false,
        error: 'Network error: $e',
      );
    }
  }

  /// Request a new community
  static Future<RequestCommunityResult> requestCommunity(
    CommunityRequest request,
  ) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return RequestCommunityResult(
          success: false,
          error: 'Not authenticated',
        );
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/communities/request'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode(request.toJson()),
      );

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return RequestCommunityResult(
          success: true,
          communityId: data['data']?['communityId']?.toString(),
          communityName: data['data']?['name']?.toString(),
        );
      }

      final errorData = json.decode(response.body);
      return RequestCommunityResult(
        success: false,
        error:
            errorData['message']?.toString() ?? 'Failed to submit request',
      );
    } catch (e) {
      debugPrint('Error requesting community: $e');
      return RequestCommunityResult(
        success: false,
        error: 'Network error: $e',
      );
    }
  }
}

/// Result class for join operation
class JoinCommunityResult {
  final bool success;
  final String? communityId;
  final String? communityName;
  final String? error;

  JoinCommunityResult({
    required this.success,
    this.communityId,
    this.communityName,
    this.error,
  });
}

/// Result class for leave operation
class LeaveCommunityResult {
  final bool success;
  final String? communityId;
  final String? error;

  LeaveCommunityResult({
    required this.success,
    this.communityId,
    this.error,
  });
}

/// Result class for request operation
class RequestCommunityResult {
  final bool success;
  final String? communityId;
  final String? communityName;
  final String? error;

  RequestCommunityResult({
    required this.success,
    this.communityId,
    this.communityName,
    this.error,
  });
}
