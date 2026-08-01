import 'dart:async';
import 'package:ecohealth/services/streak_widget_service.dart';
import 'package:flutter/foundation.dart';
import 'package:ecohealth/models/eco_points_models.dart';
import 'package:ecohealth/services/eco_points_service.dart';

class EcoPointsProvider extends ChangeNotifier {
  EcoPointsProfile? _profile;
  bool _isLoading = false;
  bool _hasInitialized = false;
  bool _isDisposed = false;

  // Stream controller for point change events (for animations)
  final StreamController<PointsChangeEvent> _pointsChangeController =
      StreamController<PointsChangeEvent>.broadcast();

  // Getters
  EcoPointsProfile? get profile => _profile;
  int get currentPoints => _profile?.currentPoints ?? 0;
  int get dailyLogStreak => _profile?.dailyLogStreak ?? 0;
  int get communityPostStreak => _profile?.communityPostStreak ?? 0;
  int get streakFreezes => _profile?.streakFreezes ?? 1;
  bool get isLoading => _isLoading;
  bool get hasInitialized => _hasInitialized;

  /// Stream of point change events for triggering animations
  Stream<PointsChangeEvent> get pointsChangeStream =>
      _pointsChangeController.stream;

  /// Initialize and fetch the initial profile
  void initialize() {
    if (_hasInitialized || _isDisposed) return;
    _hasInitialized = true;
    refreshProfile();
  }

  /// Refresh profile from backend
  Future<void> refreshProfile({bool forceRefresh = false}) async {
    if (_isDisposed) return;

    _isLoading = true;
    _safeNotifyListeners();

    try {
      final profile = await EcoPointsService.getProfile(forceRefresh: forceRefresh);
      if (!_isDisposed && profile != null) {
        _profile = profile;
        // Keep the home-screen widget's streak in sync (fire-and-forget).
        StreakWidgetService.update(streak: profile.dailyLogStreak);
      }
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// Update from a gamification block in an API response
  /// Call this after any action that might affect points (daily log, post, challenge)
  /// Returns the PointsChangeEvent if points changed, null otherwise
  PointsChangeEvent? updateFromApiResponse(Map<String, dynamic> responseData) {
    if (_isDisposed) return null;

    final event = EcoPointsService.parseGamificationResponse(responseData);

    if (event != null) {
      // Update local profile state
      _profile = _profile?.copyWith(currentPoints: event.newPoints) ??
          EcoPointsProfile(
            currentPoints: event.newPoints,
            dailyLogStreak: 0,
            communityPostStreak: 0,
          );

      // Emit event for animations
      _pointsChangeController.add(event);
      _safeNotifyListeners();
    }

    return event;
  }

  /// Manually trigger a points change event (useful for testing animations)
  void triggerPointsChange(PointsChangeEvent event) {
    if (_isDisposed) return;

    _profile = _profile?.copyWith(currentPoints: event.newPoints);
    _pointsChangeController.add(event);
    _safeNotifyListeners();
  }

  /// Clear state on logout
  void clear() {
    if (_isDisposed) return;

    _profile = null;
    _hasInitialized = false;
    EcoPointsService.clearCache();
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
    _pointsChangeController.close();
    super.dispose();
  }
}
