// services/ai_tips_service.dart

// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ai_tip_models.dart';
import 'token_manager.dart'; // Assuming you have this import

class AiTipsService {
  static const String _baseUrl = 'https://bckn.bytespheredigital.com';
  static const String _lastGeneratedKey = 'last_tip_generated_date';
  
  // Generate a new personalized tip (called once per day)
  static Future<AiTipResponse?> generateTip() async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/api/ai-tip/generate'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 201) {
        final jsonData = json.decode(response.body);
        
        // Save the generation date
        await _saveLastGeneratedDate();
        
        return AiTipResponse.fromJson(jsonData);
      } else {
        print('Failed to generate tip: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error generating tip: $e');
      return null;
    }
  }

  // Get today's tip (called every time user opens the app)
  static Future<AiTipResponse?> getTodaysTip() async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/api/ai-tip/today'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        return AiTipResponse.fromJson(jsonData);
      } else {
        print('Failed to get today\'s tip: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error getting today\'s tip: $e');
      return null;
    }
  }

  // Check if we should generate a new tip (once per day logic)
  static Future<bool> shouldGenerateNewTip() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastGeneratedString = prefs.getString(_lastGeneratedKey);
      
      if (lastGeneratedString == null) {
        return true; // Never generated before
      }

      final lastGenerated = DateTime.parse(lastGeneratedString);
      final now = DateTime.now();
      
      // Check if it's a new day
      return now.year != lastGenerated.year ||
             now.month != lastGenerated.month ||
             now.day != lastGenerated.day;
    } catch (e) {
      print('Error checking if should generate new tip: $e');
      return true; // Default to generating if we can't determine
    }
  }

  // Save the last generated date
  static Future<void> _saveLastGeneratedDate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastGeneratedKey, DateTime.now().toIso8601String());
    } catch (e) {
      print('Error saving last generated date: $e');
    }
  }

  // Main method to call when user opens the app
  static Future<AiTipResponse?> getOrGenerateTip() async {
    try {
      // Check if we need to generate a new tip for today
      final shouldGenerate = await shouldGenerateNewTip();
      
      if (shouldGenerate) {
        print('Generating new tip for today...');
        // Generate new tip first, but don't wait for the response
        // This runs in background
        generateTip().then((result) {
          if (result != null) {
            print('New tip generated successfully');
          } else {
            print('Failed to generate new tip');
          }
        }).catchError((error) {
          print('Error generating tip: $error');
        });
      }

      // Always get today's tip to display (this will be the existing tip or newly generated one)
      return await getTodaysTip();
    } catch (e) {
      print('Error in getOrGenerateTip: $e');
      return null;
    }
  }

  // Simple method to just get today's tip (most common use case)
  static Future<AiTipResponse?> getTodaysTipOnly() async {
    return await getTodaysTip();
  }

  // Reset the last generated date (useful for testing)
  static Future<void> resetLastGeneratedDate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_lastGeneratedKey);
    } catch (e) {
      print('Error resetting last generated date: $e');
    }
  }
}