// // services/post_service.dart
// import 'dart:convert';
// import 'dart:io';
// import 'package:http/http.dart' as http;
// import 'package:ecohealth/services/token_manager.dart'; // Adjust path as needed

// class PostService {
//   static const String baseUrl = 'https://bckn.bytespheredigital.com'; // Replace with your actual base URL
  
//   static Future<Map<String, dynamic>> createPost({
//     required String textContent,
//     File? image,
//   }) async {
//     try {
//       // Get valid access token
//       final accessToken = await TokenManager.getValidAccessToken();
//       if (accessToken == null) {
//         return {
//           'success': false,
//           'error': 'Authentication failed. Please login again.',
//         };
//       }

//       final uri = Uri.parse('$baseUrl/api/feed/create');
//       final request = http.MultipartRequest('POST', uri);
      
//       // Add headers
//       request.headers['Authorization'] = 'Bearer $accessToken';
      
//       // Add text content
//       request.fields['textContent'] = textContent;
      
//       // Add image if provided
//       if (image != null) {
//         final imageFile = await http.MultipartFile.fromPath(
//           'image',
//           image.path,
//         );
//         request.files.add(imageFile);
//       }
      
//       // Send request
//       final streamedResponse = await request.send();
//       final response = await http.Response.fromStream(streamedResponse);
      
//       if (response.statusCode == 201) {
//         return {
//           'success': true,
//           'data': json.decode(response.body),
//         };
//       } else {
//         return {
//           'success': false,
//           'error': 'Failed to create post: ${response.body}',
//           'statusCode': response.statusCode,
//         };
//       }
//     } catch (e) {
//       return {
//         'success': false,
//         'error': 'Network error: $e',
//       };
//     }
//   }
// }

// services/post_service.dart
// services/post_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'package:ecohealth/services/token_manager.dart';
import 'package:path/path.dart' as path;

class PostService {
  static const String baseUrl = 'https://bckn.bytespheredigital.com';
  
  static Future<Map<String, dynamic>> createPost({
    required String textContent,
    File? media, // Changed from 'image' to 'media' to handle both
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
      
      // Add media if provided
      if (media != null) {
        // Determine if it's an image or video based on file extension
        final extension = path.extension(media.path).toLowerCase();
        final isVideo = ['.mp4', '.mov', '.avi', '.mkv', '.webm', '.3gp'].contains(extension);
        final isImage = ['.jpg', '.jpeg', '.png', '.gif', '.bmp', '.webp'].contains(extension);
        
        if (isVideo) {
          // Get the correct MIME type for video
          String contentType;
          switch (extension) {
            case '.mp4':
              contentType = 'video/mp4';
              break;
            case '.mov':
              contentType = 'video/quicktime';
              break;
            case '.avi':
              contentType = 'video/x-msvideo';
              break;
            case '.mkv':
              contentType = 'video/x-matroska';
              break;
            case '.webm':
              contentType = 'video/webm';
              break;
            case '.3gp':
              contentType = 'video/3gpp';
              break;
            default:
              contentType = 'video/mp4';
          }
          
          final videoFile = await http.MultipartFile.fromPath(
            'media',
            media.path,
            contentType: http_parser.MediaType.parse(contentType),
          );
          request.files.add(videoFile);
        } else if (isImage) {
          // Get the correct MIME type for image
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
            case '.bmp':
              contentType = 'image/bmp';
              break;
            case '.webp':
              contentType = 'image/webp';
              break;
            default:
              contentType = 'image/jpeg';
          }
          
          final imageFile = await http.MultipartFile.fromPath(
            'media',
            media.path,
            contentType: http_parser.MediaType.parse(contentType),
          );
          request.files.add(imageFile);
        } else {
          return {
            'success': false,
            'error': 'Unsupported file format. Please select an image or video file.',
          };
        }
      }
      
      // Send request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      // Updated to handle 201 status code
      if (response.statusCode == 201) {
        return {
          'success': true,
          'data': json.decode(response.body),
        };
      } else {
        // Parse error response for better error handling
        try {
          final errorData = json.decode(response.body);
          return {
            'success': false,
            'error': errorData['message'] ?? 'Failed to create post',
            'statusCode': response.statusCode,
            'details': errorData,
          };
        } catch (e) {
          return {
            'success': false,
            'error': 'Failed to create post: ${response.body}',
            'statusCode': response.statusCode,
          };
        }
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }
  
  // Helper method to check if file is a video
  static bool isVideoFile(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    return ['.mp4', '.mov', '.avi', '.mkv', '.webm', '.3gp'].contains(extension);
  }
  
  // Helper method to check if file is an image
  static bool isImageFile(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    return ['.jpg', '.jpeg', '.png', '.gif', '.bmp', '.webp'].contains(extension);
  }
}