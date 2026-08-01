import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/models/challenge_models.dart';
import 'package:ecohealth/services/api_service.dart';

class ChallengeService {
  static const String _baseUrl = '${ApiService.baseUrl}/api';

  // Cache storage
  static List<Challenge>? _cachedAvailableChallenges;
  static List<Challenge>? _cachedMyChallenges;
  static DateTime? _lastAvailableFetchTime;
  static DateTime? _lastMyFetchTime;
  static const Duration _cacheValidDuration = Duration(minutes: 5);

  /// Fetch available challenges
  static Future<List<Challenge>> getAvailableChallenges({
    bool forceRefresh = false,
  }) async {
    // Return cached if valid and not forcing refresh
    if (!forceRefresh && _isAvailableCacheValid()) {
      return _cachedAvailableChallenges ?? [];
    }

    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return _cachedAvailableChallenges ?? [];
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/challenges'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List<dynamic> challengesList;

        if (data is List) {
          challengesList = data;
        } else if (data is Map && data['challenges'] != null) {
          challengesList = data['challenges'] as List;
        } else if (data is Map && data['data'] != null) {
          challengesList = data['data'] as List;
        } else {
          challengesList = [];
        }

        _cachedAvailableChallenges = challengesList
            .map((item) => Challenge.fromJson(item as Map<String, dynamic>))
            .toList();
        _lastAvailableFetchTime = DateTime.now();
        return _cachedAvailableChallenges!;
      }

      return _cachedAvailableChallenges ?? [];
    } catch (e) {
      debugPrint('Error fetching available challenges: $e');
      return _cachedAvailableChallenges ?? [];
    }
  }

  /// Fetch user's joined challenges
  static Future<List<Challenge>> getMyChallenges({
    bool forceRefresh = false,
  }) async {
    // Return cached if valid and not forcing refresh
    if (!forceRefresh && _isMyCacheValid()) {
      return _cachedMyChallenges ?? [];
    }

    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return _cachedMyChallenges ?? [];
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/challenges/my-challenges'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List<dynamic> challengesList = [];

        if (data is List) {
          challengesList = data;
        } else if (data is Map) {
          // Backend returns { activeChallenges: [...], completedChallenges: [...] }
          if (data['activeChallenges'] != null) {
            challengesList.addAll(data['activeChallenges'] as List);
          }
          if (data['completedChallenges'] != null) {
            challengesList.addAll(data['completedChallenges'] as List);
          }
          // Fallback for other response formats
          if (challengesList.isEmpty) {
            if (data['challenges'] != null) {
              challengesList = data['challenges'] as List;
            } else if (data['data'] != null) {
              challengesList = data['data'] as List;
            }
          }
        }

        _cachedMyChallenges = challengesList
            .map((item) => Challenge.fromJson(item as Map<String, dynamic>))
            .toList();
        _lastMyFetchTime = DateTime.now();
        return _cachedMyChallenges!;
      }

      return _cachedMyChallenges ?? [];
    } catch (e) {
      debugPrint('Error fetching my challenges: $e');
      return _cachedMyChallenges ?? [];
    }
  }

  /// Fetch challenge progress with check-in history
  static Future<ChallengeProgress?> getChallengeProgress(String challengeId) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) return null;

      final response = await http.get(
        Uri.parse('$_baseUrl/challenges/$challengeId/progress'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return ChallengeProgress.fromJson(data as Map<String, dynamic>);
      }

      return null;
    } catch (e) {
      debugPrint('Error fetching challenge progress: $e');
      return null;
    }
  }

  /// Join a challenge
  static Future<JoinChallengeResult> joinChallenge(String challengeId) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return JoinChallengeResult(
          success: false,
          error: 'Not authenticated',
        );
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/challenges/$challengeId/join'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);

        // Parse joined challenge
        Challenge? challenge;
        if (data['challenge'] != null) {
          challenge = Challenge.fromJson(data['challenge'] as Map<String, dynamic>);
        }

        // Invalidate caches
        _invalidateCaches();

        return JoinChallengeResult(
          success: true,
          challenge: challenge,
          gamification: data['gamification'] as Map<String, dynamic>?,
        );
      }

      final errorData = json.decode(response.body);
      return JoinChallengeResult(
        success: false,
        error: errorData['message']?.toString() ?? 'Failed to join challenge',
      );
    } catch (e) {
      debugPrint('Error joining challenge: $e');
      return JoinChallengeResult(
        success: false,
        error: e.toString(),
      );
    }
  }

  /// Leave a challenge
  static Future<bool> leaveChallenge(String challengeId) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) return false;

      final response = await http.delete(
        Uri.parse('$_baseUrl/challenges/$challengeId/leave'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Invalidate caches
        _invalidateCaches();
        return true;
      }

      return false;
    } catch (e) {
      debugPrint('Error leaving challenge: $e');
      return false;
    }
  }

  /// Daily check-in for a challenge
  static Future<CheckInResult> checkIn(String challengeId, {String? note}) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return CheckInResult(
          success: false,
          error: 'Not authenticated',
        );
      }

      final body = <String, dynamic>{};
      if (note != null && note.isNotEmpty) {
        body['note'] = note;
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/challenges/$challengeId/check-in'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);

        // Invalidate my challenges cache to refresh progress
        _cachedMyChallenges = null;
        _lastMyFetchTime = null;

        return CheckInResult.fromJson(data as Map<String, dynamic>);
      }

      final errorData = json.decode(response.body);
      return CheckInResult(
        success: false,
        error: errorData['message']?.toString() ?? 'Failed to check in',
      );
    } catch (e) {
      debugPrint('Error checking in: $e');
      return CheckInResult(
        success: false,
        error: e.toString(),
      );
    }
  }

  /// Check-in with photo verification
  static Future<CheckInResult> checkInWithPhoto(
    String challengeId,
    File photo, {
    String? note,
  }) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return CheckInResult(
          success: false,
          error: 'Not authenticated',
        );
      }

      // Create multipart request
      final uri = Uri.parse('$_baseUrl/challenges/$challengeId/verify/photo');
      final request = http.MultipartRequest('POST', uri);

      // Add authorization header
      request.headers['Authorization'] = 'Bearer $accessToken';

      // Add photo file with proper content type
      final photoStream = http.ByteStream(photo.openRead());
      final photoLength = await photo.length();

      // Determine MIME type from file extension
      final extension = photo.path.split('.').last.toLowerCase();
      final mimeType = switch (extension) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'gif' => 'image/gif',
        'webp' => 'image/webp',
        'heic' || 'heif' => 'image/heic',
        _ => 'image/jpeg', // Default to JPEG
      };

      final photoMultipart = http.MultipartFile(
        'photo',
        photoStream,
        photoLength,
        filename: 'proof_${DateTime.now().millisecondsSinceEpoch}.$extension',
        contentType: MediaType.parse(mimeType),
      );
      request.files.add(photoMultipart);

      // Add note if provided
      if (note != null && note.isNotEmpty) {
        request.fields['note'] = note;
      }

      // Send request
      final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);

        // Invalidate my challenges cache to refresh progress
        _cachedMyChallenges = null;
        _lastMyFetchTime = null;

        return CheckInResult.fromJson(data as Map<String, dynamic>);
      }

      final errorData = json.decode(response.body);
      return CheckInResult(
        success: false,
        error: errorData['error']?.toString() ?? errorData['message']?.toString() ?? 'Photo verification failed',
      );
    } catch (e) {
      debugPrint('Error checking in with photo: $e');
      return CheckInResult(
        success: false,
        error: e.toString(),
      );
    }
  }

  /// Get verification status for a challenge
  static Future<VerificationStatus?> getVerificationStatus(String challengeId) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) return null;

      final response = await http.get(
        Uri.parse('$_baseUrl/challenges/$challengeId/verification-status'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return VerificationStatus.fromJson(data as Map<String, dynamic>);
      }

      return null;
    } catch (e) {
      debugPrint('Error fetching verification status: $e');
      return null;
    }
  }

  /// Get earned badges
  static Future<List<EarnedBadge>> getEarnedBadges() async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) return [];

      final response = await http.get(
        Uri.parse('$_baseUrl/challenges/badges'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final badgesList = data['earnedBadges'] as List? ?? [];

        return badgesList
            .map((item) => EarnedBadge.fromJson(item as Map<String, dynamic>))
            .toList();
      }

      return [];
    } catch (e) {
      debugPrint('Error fetching earned badges: $e');
      return [];
    }
  }

  /// Clear all caches (call on sign-out)
  static void clearCache() {
    _cachedAvailableChallenges = null;
    _cachedMyChallenges = null;
    _lastAvailableFetchTime = null;
    _lastMyFetchTime = null;
  }

  /// Invalidate caches (call after join/leave)
  static void _invalidateCaches() {
    _cachedAvailableChallenges = null;
    _cachedMyChallenges = null;
    _lastAvailableFetchTime = null;
    _lastMyFetchTime = null;
  }

  /// Check if we have cached available challenges
  static bool get hasAvailableCachedData => _cachedAvailableChallenges != null;

  /// Check if we have cached my challenges
  static bool get hasMyCachedData => _cachedMyChallenges != null;

  /// Get cached available challenges
  static List<Challenge> get cachedAvailableChallenges =>
      _cachedAvailableChallenges ?? [];

  /// Get cached my challenges
  static List<Challenge> get cachedMyChallenges => _cachedMyChallenges ?? [];

  static bool _isAvailableCacheValid() {
    return _cachedAvailableChallenges != null &&
        _lastAvailableFetchTime != null &&
        DateTime.now().difference(_lastAvailableFetchTime!) < _cacheValidDuration;
  }

  static bool _isMyCacheValid() {
    return _cachedMyChallenges != null &&
        _lastMyFetchTime != null &&
        DateTime.now().difference(_lastMyFetchTime!) < _cacheValidDuration;
  }
}

/// Earned badge model (used by badges endpoint)
class EarnedBadge {
  final String name;
  final String challengeName;
  final String challengeType;
  final int pointsEarned;
  final DateTime earnedAt;

  EarnedBadge({
    required this.name,
    required this.challengeName,
    required this.challengeType,
    required this.pointsEarned,
    required this.earnedAt,
  });

  factory EarnedBadge.fromJson(Map<String, dynamic> json) {
    DateTime earnedDateTime;
    if (json['earnedAt'] != null) {
      final earnedAtData = json['earnedAt'];
      if (earnedAtData is Map && earnedAtData['_seconds'] != null) {
        earnedDateTime = DateTime.fromMillisecondsSinceEpoch(
          (earnedAtData['_seconds'] as int) * 1000,
        );
      } else if (earnedAtData is String) {
        earnedDateTime = DateTime.tryParse(earnedAtData) ?? DateTime.now();
      } else {
        earnedDateTime = DateTime.now();
      }
    } else {
      earnedDateTime = DateTime.now();
    }

    return EarnedBadge(
      name: json['name']?.toString() ?? '',
      challengeName: json['challengeName']?.toString() ?? '',
      challengeType: json['challengeType']?.toString() ?? '',
      pointsEarned: json['pointsEarned'] as int? ?? 0,
      earnedAt: earnedDateTime,
    );
  }
}

/// Verification status model
class VerificationStatus {
  final String verificationType;
  final bool requiresProof;
  final bool aiValidation;
  final bool canCheckIn;
  final bool alreadyCheckedIn;
  final int currentStreak;
  final int longestStreak;
  final double streakMultiplier;
  final int streakBonusPoints;
  final String challengeType;

  VerificationStatus({
    required this.verificationType,
    required this.requiresProof,
    required this.aiValidation,
    required this.canCheckIn,
    required this.alreadyCheckedIn,
    required this.currentStreak,
    required this.longestStreak,
    required this.streakMultiplier,
    required this.streakBonusPoints,
    required this.challengeType,
  });

  factory VerificationStatus.fromJson(Map<String, dynamic> json) {
    final verification = json['verification'] as Map<String, dynamic>? ?? {};
    final streak = json['streak'] as Map<String, dynamic>? ?? {};

    return VerificationStatus(
      verificationType: verification['type']?.toString() ?? 'self_attestation',
      requiresProof: verification['requiresProof'] as bool? ?? false,
      aiValidation: verification['aiValidation'] as bool? ?? false,
      canCheckIn: json['canCheckIn'] as bool? ?? true,
      alreadyCheckedIn: json['alreadyCheckedIn'] as bool? ?? false,
      currentStreak: streak['current'] as int? ?? 0,
      longestStreak: streak['longest'] as int? ?? 0,
      streakMultiplier: (streak['multiplier'] as num?)?.toDouble() ?? 1.0,
      streakBonusPoints: streak['bonusPoints'] as int? ?? 0,
      challengeType: json['challengeType']?.toString() ?? 'lifestyle',
    );
  }

  /// Check if this verification type requires photo proof
  bool get isPhotoProof => verificationType == 'photo_proof';

  /// Check if this verification type is self-attestation
  bool get isSelfAttestation => verificationType == 'self_attestation';

  /// Check if this verification type requires daily log
  bool get isDailyLog => verificationType == 'daily_log';
}
