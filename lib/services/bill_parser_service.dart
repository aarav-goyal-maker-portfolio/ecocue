import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'package:ecohealth/services/token_manager.dart';
import 'package:path/path.dart' as path;
import 'package:ecohealth/services/api_service.dart';

/// Represents the result of parsing a utility bill
class BillParseResult {
  final bool success;
  final num? extractedValue; // kWh for electricity, raw value for water
  final String? unit; // For water bills (m3, litres, gallons, etc.)
  final num? valueInM3; // For water bills - converted to cubic meters
  final String confidence; // high, medium, low
  final String? billingPeriod;
  final String? notes;
  final String? errorMessage;

  BillParseResult({
    required this.success,
    this.extractedValue,
    this.unit,
    this.valueInM3,
    required this.confidence,
    this.billingPeriod,
    this.notes,
    this.errorMessage,
  });

  factory BillParseResult.fromJson(Map<String, dynamic> json, String billType) {
    if (billType == 'electricity') {
      return BillParseResult(
        success: json['success'] ?? false,
        extractedValue: json['kWh'],
        confidence: json['confidence'] ?? 'low',
        billingPeriod: json['billingPeriod'],
        notes: json['notes'],
      );
    } else {
      // Water bill
      return BillParseResult(
        success: json['success'] ?? false,
        extractedValue: json['value'],
        unit: json['unit'],
        valueInM3: json['valueInM3'],
        confidence: json['confidence'] ?? 'low',
        billingPeriod: json['billingPeriod'],
        notes: json['notes'],
      );
    }
  }

  factory BillParseResult.error(String message) {
    return BillParseResult(
      success: false,
      confidence: 'low',
      errorMessage: message,
    );
  }
}

/// Service for parsing utility bills using AI
class BillParserService {
  static const String baseUrl = ApiService.baseUrl;

  /// Parse a utility bill and extract consumption data
  ///
  /// [billFile] - The bill image or PDF file
  /// [billType] - Either 'electricity' or 'water'
  ///
  /// Returns a [BillParseResult] with extracted values or error info
  static Future<BillParseResult> parseBill(File billFile, String billType) async {
    try {
      // Prepare the request
      final uri = Uri.parse('$baseUrl/api/onboarding/parse-bill');
      final request = http.MultipartRequest('POST', uri);

      // Add auth token if available (optional - works for both guests and logged-in users)
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken != null) {
        request.headers['Authorization'] = 'Bearer $accessToken';
      }

      request.fields['billType'] = billType;

      // Determine content type based on file extension
      final extension = path.extension(billFile.path).toLowerCase();
      String contentType;
      switch (extension) {
        case '.pdf':
          contentType = 'application/pdf';
          break;
        case '.jpg':
        case '.jpeg':
          contentType = 'image/jpeg';
          break;
        case '.png':
          contentType = 'image/png';
          break;
        default:
          contentType = 'application/octet-stream';
      }

      // Add the file to the request
      final file = await http.MultipartFile.fromPath(
        'bill',
        billFile.path,
        contentType: http_parser.MediaType.parse(contentType),
      );
      request.files.add(file);

      // Send the request
      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 60), // Longer timeout for AI processing
      );
      final response = await http.Response.fromStream(streamedResponse);

      // Parse response
      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true && data['extracted'] != null) {
          return BillParseResult.fromJson(
            data['extracted'] as Map<String, dynamic>,
            billType,
          );
        } else {
          return BillParseResult.error(
            data['message'] ?? 'Could not extract values from bill.',
          );
        }
      } else if (response.statusCode == 413) {
        return BillParseResult.error('File is too large. Maximum size is 15MB.');
      } else if (response.statusCode == 400) {
        try {
          final errorData = json.decode(response.body);
          return BillParseResult.error(
            errorData['message'] ?? 'Invalid request.',
          );
        } catch (e) {
          return BillParseResult.error('Invalid file or request.');
        }
      } else if (response.statusCode == 401) {
        return BillParseResult.error('Session expired. Please login again.');
      } else {
        return BillParseResult.error(
          'Server error. Please try again or enter values manually.',
        );
      }
    } catch (e) {
      debugPrint('Bill parsing error: $e');
      if (e.toString().contains('TimeoutException')) {
        return BillParseResult.error(
          'Request timed out. Please try again with a smaller file.',
        );
      }
      return BillParseResult.error(
        'Network error. Please check your connection.',
      );
    }
  }
}
