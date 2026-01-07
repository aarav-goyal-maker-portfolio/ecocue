import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ecohealth/services/api_service.dart';

/// Service to track onboarding completion status.
/// Uses local flag for performance with backend verification as fallback.
class OnboardingService {
  static const String _completedKey = 'onboarding_completed';

  /// Check if onboarding is completed.
  /// First checks local flag, then verifies with backend if needed.
  static Future<bool> isOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();

    // Check local flag first (fast path)
    final localFlag = prefs.getBool(_completedKey);
    if (localFlag == true) {
      return true;
    }

    // Local flag is false or missing - verify with backend
    // This handles cases like:
    // - App was closed during onboarding
    // - App reinstalled
    // - Cache cleared
    try {
      final isCompleted = await _checkBackendOnboardingStatus();

      // Update local flag based on backend response
      if (isCompleted) {
        await prefs.setBool(_completedKey, true);
      }

      return isCompleted;
    } catch (e) {
      // On error, assume not completed to be safe
      // User will be sent to survey which will handle accordingly
      return false;
    }
  }

  /// Check onboarding status from backend.
  static Future<bool> _checkBackendOnboardingStatus() async {
    final response = await ApiService.makeAuthenticatedRequest(
      endpoint: '/api/onboarding/progress',
    );

    if (response == null || response.statusCode != 200) {
      return false;
    }

    final data = json.decode(response.body);
    return data['isCompleted'] == true;
  }

  /// Mark onboarding as completed locally.
  /// Call this after successful survey submission.
  static Future<void> markCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_completedKey, true);
  }

  /// Clear completion flag (for logout or testing).
  static Future<void> clearCompletionFlag() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_completedKey);
  }
}
