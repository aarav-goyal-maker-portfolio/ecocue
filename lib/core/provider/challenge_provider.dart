import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:ecohealth/models/challenge_models.dart';
import 'package:ecohealth/models/challenge_filter_state.dart';
import 'package:ecohealth/services/challenge_service.dart';

class ChallengeProvider extends ChangeNotifier {
  List<Challenge> _availableChallenges = [];
  List<Challenge> _myChallenges = [];
  bool _isLoading = false;
  bool _hasInitialized = false;
  bool _isDisposed = false;
  String? _error;

  // Filter state for challenges screen
  ChallengeFilterState _filterState = const ChallengeFilterState();

  // Stream controller for check-in events (for animations)
  final StreamController<CheckInEvent> _checkInController =
      StreamController<CheckInEvent>.broadcast();

  // Getters
  List<Challenge> get availableChallenges => _availableChallenges;
  List<Challenge> get myChallenges => _myChallenges;

  // Filter state getter
  ChallengeFilterState get filterState => _filterState;

  // Filtered challenges based on current filter state (excluding already joined)
  List<Challenge> get filteredAvailableChallenges {
    // Get IDs of joined challenges to exclude from explore section
    final joinedIds = _myChallenges.map((c) => c.id).toSet();
    // Filter out joined challenges, then apply category/difficulty filters
    final notJoined = _availableChallenges.where((c) => !joinedIds.contains(c.id)).toList();
    return _filterState.apply(notJoined);
  }

  // Challenge counts by category for tab badges
  Map<ChallengeType?, int> get challengeCountsByCategory {
    final counts = <ChallengeType?, int>{null: _availableChallenges.length};
    for (final type in ChallengeType.values) {
      counts[type] = _availableChallenges.where((c) => c.type == type).length;
    }
    return counts;
  }

  // Challenge counts by difficulty
  Map<ChallengeDifficulty, int> get challengeCountsByDifficulty {
    final counts = <ChallengeDifficulty, int>{};
    for (final difficulty in ChallengeDifficulty.values) {
      counts[difficulty] =
          _availableChallenges.where((c) => c.difficulty == difficulty).length;
    }
    return counts;
  }
  List<Challenge> get activeChallenges =>
      _myChallenges.where((c) => c.isActive).toList();
  List<Challenge> get completedChallenges =>
      _myChallenges.where((c) => c.isCompleted).toList();
  bool get isLoading => _isLoading;
  bool get hasInitialized => _hasInitialized;
  String? get error => _error;

  /// Stream of check-in events for triggering animations
  Stream<CheckInEvent> get checkInStream => _checkInController.stream;

  /// Initialize and fetch challenges
  void initialize() {
    if (_hasInitialized || _isDisposed) return;
    _hasInitialized = true;
    refresh();
  }

  /// Refresh all challenges from backend
  Future<void> refresh({bool forceRefresh = false}) async {
    if (_isDisposed) return;

    _isLoading = true;
    _error = null;
    _safeNotifyListeners();

    try {
      // Fetch both lists in parallel
      final results = await Future.wait([
        ChallengeService.getAvailableChallenges(forceRefresh: forceRefresh),
        ChallengeService.getMyChallenges(forceRefresh: forceRefresh),
      ]);

      if (!_isDisposed) {
        _availableChallenges = results[0];
        _myChallenges = results[1];
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('Error refreshing challenges: $e');
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// Refresh only my challenges (lighter refresh)
  Future<void> refreshMyChallenges({bool forceRefresh = false}) async {
    if (_isDisposed) return;

    try {
      final challenges = await ChallengeService.getMyChallenges(
        forceRefresh: forceRefresh,
      );
      if (!_isDisposed) {
        _myChallenges = challenges;
        _safeNotifyListeners();
      }
    } catch (e) {
      debugPrint('Error refreshing my challenges: $e');
    }
  }

  /// Join a challenge
  Future<JoinChallengeResult> joinChallenge(String challengeId) async {
    if (_isDisposed) {
      return JoinChallengeResult(success: false, error: 'Provider disposed');
    }

    final result = await ChallengeService.joinChallenge(challengeId);

    if (result.success) {
      // Refresh to get updated lists
      await refresh(forceRefresh: true);
    }

    return result;
  }

  /// Leave a challenge
  Future<bool> leaveChallenge(String challengeId) async {
    if (_isDisposed) return false;

    final success = await ChallengeService.leaveChallenge(challengeId);

    if (success) {
      // Refresh to get updated lists
      await refresh(forceRefresh: true);
    }

    return success;
  }

  /// Perform daily check-in for a challenge
  Future<CheckInResult?> checkIn(String challengeId, {String? note}) async {
    if (_isDisposed) return null;

    final result = await ChallengeService.checkIn(challengeId, note: note);

    if (result.success) {
      // Emit check-in event for animations
      _checkInController.add(CheckInEvent(
        challengeId: challengeId,
        newProgress: result.newProgress?.toInt() ?? 0,
        pointsAwarded: result.pointsAwarded ?? 0,
        challengeCompleted: result.challengeCompleted ?? false,
      ));

      // Refresh my challenges to get updated progress
      await refreshMyChallenges(forceRefresh: true);
    }

    return result;
  }

  /// Perform check-in with photo verification
  Future<CheckInResult?> checkInWithPhoto(
    String challengeId,
    File photo, {
    String? note,
  }) async {
    if (_isDisposed) return null;

    final result = await ChallengeService.checkInWithPhoto(
      challengeId,
      photo,
      note: note,
    );

    if (result.success) {
      // Emit check-in event for animations
      _checkInController.add(CheckInEvent(
        challengeId: challengeId,
        newProgress: result.newProgress?.toInt() ?? 0,
        pointsAwarded: result.pointsAwarded ?? 0,
        challengeCompleted: result.challengeCompleted ?? false,
      ));

      // Refresh my challenges to get updated progress
      await refreshMyChallenges(forceRefresh: true);
    }

    return result;
  }

  /// Get challenge progress with check-in history
  Future<ChallengeProgress?> getChallengeProgress(String challengeId) async {
    return await ChallengeService.getChallengeProgress(challengeId);
  }

  /// Check if user has joined a challenge
  bool isJoined(String challengeId) {
    return _myChallenges.any((c) => c.id == challengeId);
  }

  /// Get specific challenge by ID (from either list)
  Challenge? getChallengeById(String id) {
    // First check my challenges (more likely to be looking for joined ones)
    final myChallenge = _myChallenges.cast<Challenge?>().firstWhere(
          (c) => c?.id == id,
          orElse: () => null,
        );
    if (myChallenge != null) return myChallenge;

    // Then check available challenges
    return _availableChallenges.cast<Challenge?>().firstWhere(
          (c) => c?.id == id,
          orElse: () => null,
        );
  }

  /// Update a challenge in the local lists
  void updateChallenge(Challenge updatedChallenge) {
    if (_isDisposed) return;

    // Update in my challenges
    final myIndex = _myChallenges.indexWhere((c) => c.id == updatedChallenge.id);
    if (myIndex >= 0) {
      _myChallenges[myIndex] = updatedChallenge;
    }

    // Update in available challenges
    final availIndex =
        _availableChallenges.indexWhere((c) => c.id == updatedChallenge.id);
    if (availIndex >= 0) {
      _availableChallenges[availIndex] = updatedChallenge;
    }

    _safeNotifyListeners();
  }

  /// Update the filter state
  void updateFilter(ChallengeFilterState newState) {
    if (_isDisposed) return;
    _filterState = newState;
    _safeNotifyListeners();
  }

  /// Set category filter
  void setCategory(ChallengeType? category) {
    if (_isDisposed) return;
    _filterState = _filterState.copyWith(
      selectedCategory: category,
      clearCategory: category == null,
    );
    _safeNotifyListeners();
  }

  /// Toggle difficulty filter
  void toggleDifficulty(ChallengeDifficulty difficulty) {
    if (_isDisposed) return;
    final newDifficulties = Set<ChallengeDifficulty>.from(
      _filterState.selectedDifficulties,
    );
    if (newDifficulties.contains(difficulty)) {
      newDifficulties.remove(difficulty);
    } else {
      newDifficulties.add(difficulty);
    }
    _filterState = _filterState.copyWith(selectedDifficulties: newDifficulties);
    _safeNotifyListeners();
  }

  /// Set view mode
  void setViewMode(ChallengeViewMode mode) {
    if (_isDisposed) return;
    _filterState = _filterState.copyWith(viewMode: mode);
    _safeNotifyListeners();
  }

  /// Clear all filters
  void clearFilters() {
    if (_isDisposed) return;
    _filterState = const ChallengeFilterState();
    _safeNotifyListeners();
  }

  /// Clear state on logout
  void clear() {
    if (_isDisposed) return;

    _availableChallenges = [];
    _myChallenges = [];
    _hasInitialized = false;
    _error = null;
    ChallengeService.clearCache();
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
    _checkInController.close();
    super.dispose();
  }
}
