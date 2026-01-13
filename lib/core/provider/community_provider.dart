import 'package:flutter/foundation.dart';
import 'package:ecohealth/models/community_models.dart';
import 'package:ecohealth/services/community_service.dart';

class CommunityProvider extends ChangeNotifier {
  List<Community> _myCommunities = [];
  List<Community> _suggestedCommunities = [];
  List<Community> _allCommunities = [];
  Community? _selectedCommunity;
  bool _isLoading = false;
  bool _hasInitialized = false;
  bool _isDisposed = false;
  String? _error;

  // Soft limit constants
  static const int softLimit = 5;
  static const int hardLimit = 10;

  // Getters
  List<Community> get myCommunities => _myCommunities;
  List<Community> get suggestedCommunities => _suggestedCommunities;
  List<Community> get allCommunities => _allCommunities;
  Community? get selectedCommunity => _selectedCommunity;
  bool get isLoading => _isLoading;
  bool get hasInitialized => _hasInitialized;
  String? get error => _error;

  /// Check if user is at soft limit
  bool get isAtSoftLimit => _myCommunities.length >= softLimit;

  /// Check if user is at hard limit
  bool get isAtHardLimit => _myCommunities.length >= hardLimit;

  /// Get count of joined communities
  int get joinedCount => _myCommunities.length;

  /// Get communities filtered by type
  List<Community> getCommunitiesByType(CommunityType type) {
    return _allCommunities.where((c) => c.type == type).toList();
  }

  /// Initialize and fetch communities
  void initialize() {
    if (_hasInitialized || _isDisposed) return;
    _hasInitialized = true;
    refresh();
  }

  /// Refresh all community data from backend
  Future<void> refresh({bool forceRefresh = false}) async {
    if (_isDisposed) return;

    _isLoading = true;
    _error = null;
    _safeNotifyListeners();

    try {
      // Fetch my communities and suggested in parallel
      final results = await Future.wait([
        CommunityService.getMyCommunities(forceRefresh: forceRefresh),
        CommunityService.getSuggestedCommunities(forceRefresh: forceRefresh),
      ]);

      if (!_isDisposed) {
        _myCommunities = results[0];
        _suggestedCommunities = results[1];
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('Error refreshing communities: $e');
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// Refresh only my communities (lighter refresh)
  Future<void> refreshMyCommunities({bool forceRefresh = false}) async {
    if (_isDisposed) return;

    try {
      final communities = await CommunityService.getMyCommunities(
        forceRefresh: forceRefresh,
      );
      if (!_isDisposed) {
        _myCommunities = communities;
        _safeNotifyListeners();
      }
    } catch (e) {
      debugPrint('Error refreshing my communities: $e');
    }
  }

  /// Fetch all communities for discovery
  Future<void> fetchAllCommunities({
    bool forceRefresh = false,
    String? search,
    CommunityType? type,
  }) async {
    if (_isDisposed) return;

    _isLoading = true;
    _safeNotifyListeners();

    try {
      final response = await CommunityService.getAllCommunities(
        forceRefresh: forceRefresh,
        search: search,
        type: type,
      );

      if (!_isDisposed) {
        _allCommunities = response.communities;
      }
    } catch (e) {
      debugPrint('Error fetching all communities: $e');
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// Select a community (for viewing)
  void selectCommunity(Community? community) {
    if (_isDisposed) return;
    _selectedCommunity = community;
    _safeNotifyListeners();
  }

  /// Join a community
  Future<JoinCommunityResult> joinCommunity(String communityId) async {
    if (_isDisposed) {
      return JoinCommunityResult(success: false, error: 'Provider disposed');
    }

    final result = await CommunityService.joinCommunity(communityId);

    if (result.success) {
      // Refresh to get updated lists
      await refresh(forceRefresh: true);
    }

    return result;
  }

  /// Leave a community
  Future<LeaveCommunityResult> leaveCommunity(String communityId) async {
    if (_isDisposed) {
      return LeaveCommunityResult(success: false, error: 'Provider disposed');
    }

    final result = await CommunityService.leaveCommunity(communityId);

    if (result.success) {
      // Clear selected if leaving that community
      if (_selectedCommunity?.id == communityId) {
        _selectedCommunity = null;
      }
      // Refresh to get updated lists
      await refresh(forceRefresh: true);
    }

    return result;
  }

  /// Request a new community
  Future<RequestCommunityResult> requestCommunity(
    CommunityRequest request,
  ) async {
    if (_isDisposed) {
      return RequestCommunityResult(success: false, error: 'Provider disposed');
    }

    return await CommunityService.requestCommunity(request);
  }

  /// Check if a community is joined
  bool isCommunityJoined(String communityId) {
    return _myCommunities.any((c) => c.id == communityId);
  }

  /// Get a community by ID from cache
  Community? getCommunityById(String communityId) {
    // Check my communities first
    final myCommunity = _myCommunities.where((c) => c.id == communityId);
    if (myCommunity.isNotEmpty) return myCommunity.first;

    // Check all communities
    final allCommunity = _allCommunities.where((c) => c.id == communityId);
    if (allCommunity.isNotEmpty) return allCommunity.first;

    // Check suggested
    final suggested = _suggestedCommunities.where((c) => c.id == communityId);
    if (suggested.isNotEmpty) return suggested.first;

    return null;
  }

  /// Clear all data (call on logout)
  void clear() {
    _myCommunities = [];
    _suggestedCommunities = [];
    _allCommunities = [];
    _selectedCommunity = null;
    _error = null;
    _hasInitialized = false;
    CommunityService.clearCache();
    _safeNotifyListeners();
  }

  /// Safe notify listeners that checks disposal state
  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
