import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to manage guest session data stored locally.
/// Allows users to complete carbon footprint survey without signing in.
class GuestSessionService {
  static const String _guestSessionIdKey = 'guest_session_id';
  static const String _guestSurveyDataKey = 'guest_survey_data';
  static const String _guestResultsKey = 'guest_carbon_results';
  static const String _isGuestModeKey = 'is_guest_mode';
  static const String _guestSessionTimestampKey = 'guest_session_timestamp';
  static const String _guestCountryKey = 'guest_country';

  // Guest data expires after 7 days
  static const int _expiryDays = 7;

  /// Generate a simple unique session ID
  static String _generateSessionId() {
    final random = Random.secure();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomPart = List.generate(8, (_) => random.nextInt(256))
        .map((e) => e.toRadixString(16).padLeft(2, '0'))
        .join();
    return 'guest_${timestamp}_$randomPart';
  }

  /// Check if currently in guest mode
  static Future<bool> isGuestMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isGuestModeKey) ?? false;
  }

  /// Start a new guest session
  static Future<String> startGuestSession() async {
    final prefs = await SharedPreferences.getInstance();
    final sessionId = _generateSessionId();

    await prefs.setString(_guestSessionIdKey, sessionId);
    await prefs.setBool(_isGuestModeKey, true);
    await prefs.setString(
      _guestSessionTimestampKey,
      DateTime.now().toIso8601String(),
    );

    return sessionId;
  }

  /// Get current guest session ID
  static Future<String?> getSessionId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_guestSessionIdKey);
  }

  /// Save survey answers locally
  static Future<void> saveSurveyData(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_guestSurveyDataKey, jsonEncode(data));
    await prefs.setString(
      _guestSessionTimestampKey,
      DateTime.now().toIso8601String(),
    );
  }

  /// Save calculated carbon results locally
  static Future<void> saveResults(Map<String, dynamic> results) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_guestResultsKey, jsonEncode(results));
  }

  /// Save guest's selected country
  static Future<void> saveCountry(String country) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_guestCountryKey, country);
  }

  /// Get guest's selected country
  static Future<String?> getCountry() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_guestCountryKey);
  }

  /// Get saved survey data for migration
  static Future<Map<String, dynamic>?> getSurveyData() async {
    final prefs = await SharedPreferences.getInstance();
    final dataStr = prefs.getString(_guestSurveyDataKey);
    if (dataStr == null) return null;

    try {
      return jsonDecode(dataStr) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  /// Get saved results for display
  static Future<Map<String, dynamic>?> getResults() async {
    final prefs = await SharedPreferences.getInstance();
    final resultsStr = prefs.getString(_guestResultsKey);
    if (resultsStr == null) return null;

    try {
      return jsonDecode(resultsStr) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  /// Check if guest has completed survey
  static Future<bool> hasCompletedSurvey() async {
    // First check if data is expired
    if (await _isDataExpired()) {
      await clearGuestData();
      return false;
    }

    final results = await getResults();
    return results != null && results['totalCarbonFootprint'] != null;
  }

  /// Check if guest data has expired (older than 7 days)
  static Future<bool> _isDataExpired() async {
    final prefs = await SharedPreferences.getInstance();
    final timestampStr = prefs.getString(_guestSessionTimestampKey);
    if (timestampStr == null) return false;

    try {
      final timestamp = DateTime.parse(timestampStr);
      final now = DateTime.now();
      final difference = now.difference(timestamp);
      return difference.inDays > _expiryDays;
    } catch (e) {
      return false;
    }
  }

  /// Clear all guest data (after migration or explicit clear)
  static Future<void> clearGuestData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_guestSessionIdKey);
    await prefs.remove(_guestSurveyDataKey);
    await prefs.remove(_guestResultsKey);
    await prefs.remove(_isGuestModeKey);
    await prefs.remove(_guestSessionTimestampKey);
    await prefs.remove(_guestCountryKey);
  }

  /// Exit guest mode without clearing data
  /// Used when transitioning to authenticated mode
  static Future<void> exitGuestMode() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isGuestModeKey, false);
  }
}
