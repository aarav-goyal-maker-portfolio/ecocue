import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _themeKey = 'isDarkTheme';
  static const String _useSystemThemeKey = 'useSystemTheme';

  bool _isDarkTheme = true;
  bool _useSystemTheme = true;
  bool _initialized = false;

  bool get isDarkTheme => _isDarkTheme;
  bool get useSystemTheme => _useSystemTheme;
  bool get initialized => _initialized;

  /// What MaterialApp should render. System mode delegates the light/dark
  /// decision to the OS, so it stays correct when the device switches.
  ThemeMode get themeMode => _useSystemTheme
      ? ThemeMode.system
      : (_isDarkTheme ? ThemeMode.dark : ThemeMode.light);

  ThemeProvider() {
    _loadTheme();
  }

  bool _getSystemIsDark() {
    final brightness =
        SchedulerBinding.instance.platformDispatcher.platformBrightness;
    return brightness == Brightness.dark;
  }

  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedUseSystem = prefs.getBool(_useSystemThemeKey);
      final storedIsDark = prefs.getBool(_themeKey);

      if (storedUseSystem != null) {
        _useSystemTheme = storedUseSystem;
        _isDarkTheme =
            _useSystemTheme ? _getSystemIsDark() : (storedIsDark ?? true);
      } else if (storedIsDark != null) {
        // Pre-3.8 user who explicitly picked light or dark: honor it.
        _useSystemTheme = false;
        _isDarkTheme = storedIsDark;
      } else {
        // Fresh install (or never touched the toggle): follow the system.
        _useSystemTheme = true;
        _isDarkTheme = _getSystemIsDark();
      }

      _initialized = true;
      notifyListeners();
    } catch (e) {
      _useSystemTheme = true;
      _isDarkTheme = _getSystemIsDark();
      _initialized = true;
      notifyListeners();
    }
  }

  /// Single entry point for the settings control.
  Future<void> setMode(ThemeMode mode) async {
    _useSystemTheme = mode == ThemeMode.system;
    _isDarkTheme =
        _useSystemTheme ? _getSystemIsDark() : (mode == ThemeMode.dark);
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_useSystemThemeKey, _useSystemTheme);
      if (!_useSystemTheme) {
        await prefs.setBool(_themeKey, _isDarkTheme);
      }
    } catch (e) {
      // Persisting is best-effort; the in-memory state already notified.
    }
  }

  Future<void> toggleTheme() =>
      setMode(_isDarkTheme ? ThemeMode.light : ThemeMode.dark);

  Future<void> setTheme(bool isDark) =>
      setMode(isDark ? ThemeMode.dark : ThemeMode.light);

  Future<void> useSystemThemeMode() => setMode(ThemeMode.system);

  /// Called when system brightness changes (only relevant in system mode).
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
