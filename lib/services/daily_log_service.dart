import 'dart:convert';

import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:ecohealth/services/token_manager.dart';

/// HTTP layer for the daily log. The page keeps all orchestration
/// (local caches, gamification, home-widget push) — this only moves the
/// wire calls out of the widget tree.
class DailyLogService {
  static int _previewSeq = 0;

  /// POST /api/daily-logs/submit. Throws on any failure; returns the
  /// decoded response body on 200.
  static Future<Map<String, dynamic>> submit(Map<String, dynamic> body) async {
    final accessToken = await TokenManager.getValidAccessToken();
    if (accessToken == null) {
      throw Exception('No valid access token available');
    }

    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/api/daily-logs/submit'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
      body: json.encode(body),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to submit log: ${response.statusCode}');
    }
    return json.decode(response.body) as Map<String, dynamic>;
  }

  /// POST /api/daily-logs/preview — the same carbon engine as submit, no
  /// persistence. Swallows every failure into null (the live counter must
  /// never block the form), and drops stale out-of-order responses so the
  /// counter can't flicker backwards (last request wins).
  static Future<({double total, Map<String, double> breakdown})?> preview(
      Map<String, dynamic> body) async {
    final seq = ++_previewSeq;
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) return null;

      final response = await http.post(
        Uri.parse('${ApiService.baseUrl}/api/daily-logs/preview'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode(body),
      );

      if (seq != _previewSeq) return null; // superseded by a newer request
      if (response.statusCode != 200) return null;

      final data = json.decode(response.body);
      final total = (data['total'] as num?)?.toDouble();
      if (total == null) return null;

      final breakdown = <String, double>{};
      if (data['breakdown'] is Map) {
        (data['breakdown'] as Map).forEach((key, value) {
          if (value is num) breakdown[key.toString()] = value.toDouble();
        });
      }
      return (total: total, breakdown: breakdown);
    } catch (_) {
      return null;
    }
  }
}
