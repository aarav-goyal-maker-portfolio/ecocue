import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Today's submitted footprint, cached locally so the dashboard can show it
/// without a network round-trip. Moved unchanged from the old monolithic
/// daily_log_page.dart during the 3.7.0 split.
class CarbonFootprintData {
  static const String _carbonFootprintKey = 'daily_carbon_footprint';
  static const String _breakdownKey = 'daily_breakdown';
  static const String _lastStoredDateKey = 'last_stored_date';

  static double? _carbonFootprint;
  static Map<String, double>? _breakdown;

  static String _getCurrentDateLocal() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  static Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final currentDate = _getCurrentDateLocal();
    final lastStoredDate = prefs.getString(_lastStoredDateKey) ?? '';

    if (lastStoredDate != currentDate) {
      _carbonFootprint = 0.0;
      _breakdown = <String, double>{};
      await prefs.remove(_carbonFootprintKey);
      await prefs.remove(_breakdownKey);
      await prefs.setString(_lastStoredDateKey, currentDate);
      return;
    }

    _carbonFootprint = prefs.getDouble(_carbonFootprintKey) ?? 0.0;
    final breakdownJson = prefs.getString(_breakdownKey);
    if (breakdownJson != null && breakdownJson.isNotEmpty) {
      try {
        final decodedMap = json.decode(breakdownJson) as Map;
        _breakdown = decodedMap.map(
          (key, value) => MapEntry(key.toString(), (value as num).toDouble()),
        );
      } catch (e) {
        _breakdown = <String, double>{};
      }
    } else {
      _breakdown = <String, double>{};
    }
  }

  static Future<void> clearDataOnSignOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_carbonFootprintKey);
    await prefs.remove(_breakdownKey);
    await prefs.remove(_lastStoredDateKey);
    _carbonFootprint = null;
    _breakdown = null;
  }

  static Future<void> updateData(
    double footprint,
    Map<String, double> breakdownData,
  ) async {
    _carbonFootprint = footprint;
    _breakdown = breakdownData;

    final prefs = await SharedPreferences.getInstance();
    final currentDate = _getCurrentDateLocal();

    await prefs.setDouble(_carbonFootprintKey, footprint);
    await prefs.setString(_breakdownKey, json.encode(breakdownData));
    await prefs.setString(_lastStoredDateKey, currentDate);
  }

  static Future<double> getCurrentCarbonFootprint() async {
    await _loadData();
    return _carbonFootprint ?? 0.0;
  }

  static Future<Map<String, double>> getCurrentBreakdown() async {
    await _loadData();
    return _breakdown ?? <String, double>{};
  }

  static double? get carbonFootprint => _carbonFootprint;
  static Map<String, double>? get breakdown => _breakdown;
}
