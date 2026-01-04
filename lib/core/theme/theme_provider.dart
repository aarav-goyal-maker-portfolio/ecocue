import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _themeKey = 'isDarkTheme';
  static const String _useSystemThemeKey = 'useSystemTheme';

  bool _isDarkTheme = true;
  bool _useSystemTheme = false; // Default to dark mode
  bool _initialized = false;

  bool get isDarkTheme => _isDarkTheme;
  bool get useSystemTheme => _useSystemTheme;
  bool get initialized => _initialized;

  ThemeProvider() {
    _loadTheme();
  }

  // Get the current system brightness
  bool _getSystemIsDark() {
    final brightness =
        SchedulerBinding.instance.platformDispatcher.platformBrightness;
    return brightness == Brightness.dark;
  }

  // Load theme preference from SharedPreferences
  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Check if user has set a preference for following system theme
      _useSystemTheme = prefs.getBool(_useSystemThemeKey) ?? false;

      if (_useSystemTheme) {
        // Follow system theme
        _isDarkTheme = _getSystemIsDark();
      } else {
        // Use saved preference, default to dark mode if not set
        _isDarkTheme = prefs.getBool(_themeKey) ?? true;
      }

      _initialized = true;
      notifyListeners();
    } catch (e) {
      // Handle error, default to dark theme
      _isDarkTheme = true;
      _initialized = true;
      notifyListeners();
    }
  }

  // Toggle theme and save preference
  Future<void> toggleTheme() async {
    _isDarkTheme = !_isDarkTheme;
    _useSystemTheme = false; // User manually toggled, stop following system
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themeKey, _isDarkTheme);
      await prefs.setBool(_useSystemThemeKey, false);
    } catch (e) {
      // Handle error silently
    }
  }

  // Set theme directly (useful for initial setup or system theme detection)
  Future<void> setTheme(bool isDark) async {
    if (_isDarkTheme == isDark) return;

    _isDarkTheme = isDark;
    _useSystemTheme = false; // User manually set, stop following system
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themeKey, _isDarkTheme);
      await prefs.setBool(_useSystemThemeKey, false);
    } catch (e) {
      // Handle error silently
    }
  }

  // Enable following system theme
  Future<void> useSystemThemeMode() async {
    _useSystemTheme = true;
    _isDarkTheme = _getSystemIsDark();
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_useSystemThemeKey, true);
    } catch (e) {
      // Handle error silently
    }
  }

  // Called when system brightness changes
  void onSystemBrightnessChanged() {
    if (_useSystemTheme) {
      final systemIsDark = _getSystemIsDark();
      if (_isDarkTheme != systemIsDark) {
        _isDarkTheme = systemIsDark;
        notifyListeners();
      }
    }
  }
}
