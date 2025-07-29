// services/post_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:ecohealth/services/token_manager.dart'; // Adjust path as needed

class PostService {
  static const String baseUrl = 'https://bckn.bytespheredigital.com'; // Replace with your actual base URL
  
  static Future<Map<String, dynamic>> createPost({
    required String textContent,
    File? image,
  }) async {
    try {
      // Get valid access token
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return {
          'success': false,
          'error': 'Authentication failed. Please login again.',
        };
      }

      final uri = Uri.parse('$baseUrl/api/feed/create');
      final request = http.MultipartRequest('POST', uri);
      
      // Add headers
      request.headers['Authorization'] = 'Bearer $accessToken';
      
      // Add text content
      request.fields['textContent'] = textContent;
      
      // Add image if provided
      if (image != null) {
        final imageFile = await http.MultipartFile.fromPath(
          'image',
          image.path,
        );
        request.files.add(imageFile);
      }
      
      // Send request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode == 201) {
        return {
          'success': true,
          'data': json.decode(response.body),
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to create post: ${response.body}',
          'statusCode': response.statusCode,
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }
}