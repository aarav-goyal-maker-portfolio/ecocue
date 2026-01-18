import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/guest_session_service.dart';

/// Service to track onboarding completion status.
/// Uses local flag for performance with backend verification as fallback.
class OnboardingService {
  static const String _completedKey = 'onboarding_completed';
  // Key to track if user has ever successfully used the app (not just signed up)
  static const String _hasUsedAppKey = 'has_used_app';

  /// Mark that the user has actively used the app (e.g., viewed dashboard)
  /// This helps distinguish returning users from mid-onboarding users on errors.
  static Future<void> markAppUsed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hasUsedAppKey, true);
  }

  /// Check if user has ever used the app before
  static Future<bool> hasUsedAppBefore() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hasUsedAppKey) ?? false;
  }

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

      // null means we couldn't determine (network/auth error)
      if (isCompleted == null) {
        // Check if this is a returning user who has used the app before
        // If so, they likely completed onboarding - go to dashboard
        // If not, they're probably mid-onboarding - send to survey
        final hasUsedBefore = prefs.getBool(_hasUsedAppKey) ?? false;
        return hasUsedBefore;
      }

      // Update local flag based on backend response
      if (isCompleted == true) {
        await prefs.setBool(_completedKey, true);
      }

      return isCompleted;
    } catch (e) {
      // On error, check if returning user
      final hasUsedBefore = prefs.getBool(_hasUsedAppKey) ?? false;
      return hasUsedBefore;
    }
  }

  /// Check onboarding status from backend.
  /// Returns: true = completed, false = not completed, null = couldn't determine (error/auth issue)
  static Future<bool?> _checkBackendOnboardingStatus() async {
    final response = await ApiService.makeAuthenticatedRequest(
      endpoint: '/api/onboarding/progress',
    );

    if (response == null) {
      return null; // Network error - can't determine
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      return null; // Auth issue - can't determine, don't assume not completed
    }

    if (response.statusCode != 200) {
      return null; // Server error - can't determine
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
    await prefs.remove(_hasUsedAppKey);
  }

  /// Migrate guest survey data to the authenticated user's account.
  /// Returns true if migration was successful, false otherwise.
  static Future<bool> migrateGuestData() async {
    try {
      // Get saved guest survey data
      final guestData = await GuestSessionService.getSurveyData();
      if (guestData == null) {
        return false;
      }

      // POST to migrate endpoint
      final response = await ApiService.makeAuthenticatedRequest(
        endpoint: '/api/onboarding/migrate-guest',
        method: 'POST',
        body: guestData,
      );

      if (response == null) {
        return false;
      }

      if (response.statusCode == 200) {
        // Clear guest data after successful migration
        await GuestSessionService.clearGuestData();

        // Mark onboarding as completed
        await markCompleted();

        // Mark app as used
        await markAppUsed();

        return true;
      }

      return false;
    } catch (e) {
      print('Error migrating guest data: $e');
      return false;
    }
  }
}
