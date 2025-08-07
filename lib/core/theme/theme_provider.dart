// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _themeKey = 'isDarkTheme';
  bool _isDarkTheme = true;
  
  bool get isDarkTheme => _isDarkTheme;
  
  ThemeProvider() {
    _loadTheme();
  }
  
  // Load theme preference from SharedPreferences
  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isDarkTheme = prefs.getBool(_themeKey) ?? true; // Default to true (dark theme)
      notifyListeners();
    } catch (e) {
      // Handle error, default to dark theme
      _isDarkTheme = true;
    }
  }
  
  // Toggle theme and save preference 
  Future<void> toggleTheme() async {
    _isDarkTheme = !_isDarkTheme;
    notifyListeners();
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themeKey, _isDarkTheme);
    } catch (e) {
      // Handle error silently or show a message
      print('Error saving theme preference: $e');
    }
  }
  
  // Set theme directly (useful for initial setup or system theme detection)
  Future<void> setTheme(bool isDark) async {
    if (_isDarkTheme == isDark) return;
    
    _isDarkTheme = isDark;
    notifyListeners();
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themeKey, _isDarkTheme);
    } catch (e) {
      print('Error saving theme preference: $e');
    }
  }
}