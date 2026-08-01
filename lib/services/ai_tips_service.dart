// services/ai_tips_service.dart

// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:ecohealth/services/timed_http.dart' as http;
import '../models/ai_tip_models.dart';
import 'token_manager.dart';
import 'package:ecohealth/services/api_service.dart';

class AiTipsService {
  static const String _baseUrl = ApiService.baseUrl;
  
  // Get today's tip from the new API endpoint
  static Future<AiTipResponse?> getTodaysTip() async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/api/ai-tips/today'),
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

  // Main method to call when user opens the app
  static Future<AiTipResponse?> getOrGenerateTip() async {
    return await getTodaysTip();
  }

  /// Mark today's tip set as read/done. Fire-and-forget engagement signal;
  /// returns false on any failure so callers can revert optimistic UI.
  static Future<bool> markTipRead(String tipId) async {
    if (tipId.isEmpty) return false;
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) return false;

      final response = await http.patch(
        Uri.parse('$_baseUrl/api/ai-tips/$tipId/read'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Error marking tip read: $e');
      return false;
    }
  }
}