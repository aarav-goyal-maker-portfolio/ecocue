import 'dart:convert';
import 'dart:io';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'package:ecohealth/services/token_manager.dart';
import 'package:path/path.dart' as path;
import 'package:ecohealth/services/api_service.dart';

class FeedbackService {
  static const String baseUrl = ApiService.baseUrl;

  /// Submit user feedback with optional screenshot
  static Future<Map<String, dynamic>> submitFeedback({
    required String feedback,
    File? screenshot,
    String? platform,
    String? appVersion,
  }) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return {
          'success': false,
          'error': 'Authentication failed. Please login again.',
        };
      }

      final uri = Uri.parse('$baseUrl/api/feedback/submit');
      final request = http.MultipartRequest('POST', uri);

      request.headers['Authorization'] = 'Bearer $accessToken';

      request.fields['feedback'] = feedback;
      if (platform != null) request.fields['platform'] = platform;
      if (appVersion != null) request.fields['appVersion'] = appVersion;

      if (screenshot != null) {
        final extension = path.extension(screenshot.path).toLowerCase();
        String contentType;
        switch (extension) {
          case '.jpg':
          case '.jpeg':
            contentType = 'image/jpeg';
            break;
          case '.png':
            contentType = 'image/png';
            break;
          case '.gif':
            contentType = 'image/gif';
            break;
          case '.webp':
            contentType = 'image/webp';
            break;
          default:
            contentType = 'image/jpeg';
        }

        final imageFile = await http.MultipartFile.fromPath(
          'screenshot',
          screenshot.path,
          contentType: http_parser.MediaType.parse(contentType),
        );
        request.files.add(imageFile);
      }

      final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Feedback submitted successfully',
          'data': data['data'],
        };
      } else {
        try {
          final errorData = json.decode(response.body);
          return {
            'success': false,
            'error': errorData['message'] ?? 'Failed to submit feedback',
          };
        } catch (e) {
          return {
            'success': false,
            'error': 'Failed to submit feedback',
          };
        }
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error. Please check your connection.',
      };
    }
  }

  /// Get FAQs from the server
  static Future<Map<String, dynamic>> getFAQs() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/feedback/faqs'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'faqs': data['data']['faqs'] ?? [],
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to load FAQs',
          'faqs': [],
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error',
        'faqs': [],
      };
    }
  }
}
