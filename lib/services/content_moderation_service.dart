import 'dart:convert';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/services/api_service.dart';

/// Content moderation result
class ModerationResult {
  final bool isAllowed;
  final bool isFlagged;
  final String? reason;
  final List<String> flaggedCategories;
  final double? toxicityScore;

  ModerationResult({
    required this.isAllowed,
    required this.isFlagged,
    this.reason,
    this.flaggedCategories = const [],
    this.toxicityScore,
  });

  factory ModerationResult.allowed() => ModerationResult(
        isAllowed: true,
        isFlagged: false,
      );

  factory ModerationResult.flagged({
    required String reason,
    List<String> categories = const [],
    double? toxicityScore,
  }) =>
      ModerationResult(
        isAllowed: false,
        isFlagged: true,
        reason: reason,
        flaggedCategories: categories,
        toxicityScore: toxicityScore,
      );

  factory ModerationResult.fromJson(Map<String, dynamic> json) {
    return ModerationResult(
      isAllowed: json['isAllowed'] ?? false,
      isFlagged: json['isFlagged'] ?? false,
      reason: json['reason'],
      flaggedCategories: List<String>.from(json['flaggedCategories'] ?? []),
      toxicityScore: json['toxicityScore']?.toDouble(),
    );
  }
}

/// Report reason enum
enum ReportReason {
  spam('Spam or misleading'),
  harassment('Harassment or bullying'),
  hateSpeech('Hate speech'),
  violence('Violence or dangerous content'),
  inappropriate('Inappropriate content'),
  misinformation('Misinformation'),
  other('Other');

  final String displayName;
  const ReportReason(this.displayName);
}

/// Report result
class ReportResult {
  final bool success;
  final String? message;
  final String? reportId;
  final int? reportCount;
  final bool postRemoved;

  ReportResult({
    required this.success,
    this.message,
    this.reportId,
    this.reportCount,
    this.postRemoved = false,
  });
}

class ContentModerationService {
  static const String _baseUrl = '${ApiService.baseUrl}/api';

  /// Profanity word list for local filtering
  /// This catches common profanity - server-side check catches more sophisticated attempts
  static const List<String> _profanityWords = [
    // Common profanity
    'fuck', 'fucking', 'fucked', 'fucker', 'fucks', 'fuckin',
    'shit', 'shitting', 'shitty', 'bullshit',
    'ass', 'asshole', 'asses', 'dumbass', 'jackass', 'badass',
    'bitch', 'bitches', 'bitchy', 'bitching',
    'damn', 'dammit', 'goddamn', 'goddammit',
    'hell', 'hella',
    'crap', 'crappy',
    'dick', 'dicks', 'dickhead',
    'cock', 'cocks',
    'pussy', 'pussies',
    'cunt', 'cunts',
    'bastard', 'bastards',
    'whore', 'whores',
    'slut', 'sluts', 'slutty',
    'piss', 'pissed', 'pissing',
    // Slurs and hate speech
    'nigger', 'nigga', 'niggers', 'niggas',
    'faggot', 'faggots', 'fag', 'fags',
    'retard', 'retarded', 'retards',
    'kike', 'kikes',
    'spic', 'spics',
    'chink', 'chinks',
    'wetback', 'wetbacks',
    'tranny', 'trannies',
    // Other offensive terms
    'stfu', 'gtfo', 'wtf', 'wth',
    'moron', 'idiot', 'stupid',
    'loser', 'losers',
    'suck', 'sucks', 'sucked',
    'screw', 'screwed',
    'jerk', 'jerks',
  ];

  /// Leetspeak character substitutions
  static const Map<String, String> _leetSubstitutions = {
    '@': 'a',
    '4': 'a',
    '8': 'b',
    '3': 'e',
    '1': 'i',
    '!': 'i',
    '0': 'o',
    '5': 's',
    '\$': 's',
    '7': 't',
    '+': 't',
  };

  /// Normalize text for profanity checking (handle leetspeak, spacing tricks)
  static String _normalizeForProfanityCheck(String text) {
    String normalized = text.toLowerCase();

    // Replace leetspeak characters
    _leetSubstitutions.forEach((leet, letter) {
      normalized = normalized.replaceAll(leet, letter);
    });

    // Remove spaces between single characters (catches "f u c k")
    normalized = normalized.replaceAll(RegExp(r'\s+'), '');

    // Remove common separator characters used to evade filters
    normalized = normalized.replaceAll(RegExp(r'[._\-*]+'), '');

    return normalized;
  }

  /// Check if text contains profanity
  static bool _containsProfanity(String text) {
    final normalizedText = _normalizeForProfanityCheck(text);

    // Check for exact words in normalized text
    for (final word in _profanityWords) {
      if (normalizedText.contains(word)) {
        return true;
      }
    }

    // Also check the original text with word boundaries for less aggressive matches
    final lowerText = text.toLowerCase();
    for (final word in _profanityWords) {
      // Word boundary check - the word as a standalone or at start/end
      final pattern = RegExp('\\b$word\\b', caseSensitive: false);
      if (pattern.hasMatch(lowerText)) {
        return true;
      }
    }

    return false;
  }

  /// Moderate content before posting
  /// Returns ModerationResult indicating if content is allowed
  static Future<ModerationResult> moderateContent(String content) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        // If no token, allow but flag for server-side check
        return ModerationResult.allowed();
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/feed/moderation/check'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'content': content,
          'type': 'post',
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return ModerationResult.fromJson(data);
      } else if (response.statusCode == 400) {
        // Content was flagged
        final data = json.decode(response.body);
        return ModerationResult.flagged(
          reason: data['reason'] ?? 'Content violates community guidelines',
          categories: List<String>.from(data['categories'] ?? []),
        );
      } else {
        // On error, allow posting (server will do final check)
        return ModerationResult.allowed();
      }
    } catch (e) {
      // On network error, allow posting (server will do final check)
      print('Moderation check failed: $e');
      return ModerationResult.allowed();
    }
  }

  /// Client-side pre-check for obviously bad content
  /// This runs before sending to server to save API calls
  static ModerationResult quickLocalCheck(String content) {
    final lowerContent = content.toLowerCase();

    // Check for empty or too short content
    if (content.trim().length < 3) {
      return ModerationResult.flagged(
        reason: 'Post is too short. Please write at least a few words.',
        categories: ['too_short'],
      );
    }

    // Check for profanity and offensive language
    if (_containsProfanity(content)) {
      return ModerationResult.flagged(
        reason: 'Your post contains language that violates our community guidelines. Please revise.',
        categories: ['profanity'],
      );
    }

    // Check for excessive caps (shouting)
    final capsRatio = content.replaceAll(RegExp(r'[^A-Z]'), '').length /
        content.replaceAll(RegExp(r'\s'), '').length;
    if (content.length > 10 && capsRatio > 0.7) {
      return ModerationResult.flagged(
        reason: 'Please avoid using excessive capital letters.',
        categories: ['caps'],
      );
    }

    // Check for repeated characters (spam)
    if (RegExp(r'(.)\1{5,}').hasMatch(content)) {
      return ModerationResult.flagged(
        reason: 'Please avoid repeating characters excessively.',
        categories: ['spam'],
      );
    }

    // Check for common spam patterns
    final spamPatterns = [
      RegExp(r'(buy|sell|discount|free money|click here|subscribe)', caseSensitive: false),
      RegExp(r'https?://[^\s]+', caseSensitive: false), // URLs - can be relaxed later
    ];

    for (final pattern in spamPatterns) {
      if (pattern.hasMatch(lowerContent)) {
        return ModerationResult.flagged(
          reason: 'Your post contains content that looks like spam. Please revise.',
          categories: ['spam'],
        );
      }
    }

    // Passes local checks
    return ModerationResult.allowed();
  }

  /// Report threshold - post will be auto-deleted after this many reports
  static const int reportThreshold = 5;

  /// Report a post
  static Future<ReportResult> reportPost({
    required String postId,
    required ReportReason reason,
    String? additionalDetails,
  }) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return ReportResult(
          success: false,
          message: 'Please log in to report content',
        );
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/feed/$postId/report'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'reason': reason.name,
          'reasonDisplay': reason.displayName,
          'details': additionalDetails,
          'threshold': reportThreshold,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        final reportCount = data['reportCount'] as int?;
        final postRemoved = data['postRemoved'] == true;

        String message;
        if (postRemoved) {
          message = 'Thank you for your report. This post has been removed due to multiple reports from the community.';
        } else {
          message = 'Report submitted successfully. Thank you for helping keep our community safe.';
        }

        return ReportResult(
          success: true,
          message: message,
          reportId: data['reportId'],
          reportCount: reportCount,
          postRemoved: postRemoved,
        );
      } else if (response.statusCode == 409) {
        return ReportResult(
          success: false,
          message: 'You have already reported this post',
        );
      } else if (response.statusCode == 404) {
        return ReportResult(
          success: false,
          message: 'This post no longer exists',
        );
      } else {
        return ReportResult(
          success: false,
          message: 'Failed to submit report. Please try again.',
        );
      }
    } catch (e) {
      print('Report failed: $e');
      return ReportResult(
        success: false,
        message: 'Network error. Please check your connection.',
      );
    }
  }

  /// Report a comment
  static Future<ReportResult> reportComment({
    required String postId,
    required String commentId,
    required ReportReason reason,
    String? additionalDetails,
  }) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        return ReportResult(
          success: false,
          message: 'Please log in to report content',
        );
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/feed/$postId/comments/$commentId/report'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'reason': reason.name,
          'reasonDisplay': reason.displayName,
          'details': additionalDetails,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        return ReportResult(
          success: true,
          message: 'Report submitted successfully',
          reportId: data['reportId'],
        );
      } else if (response.statusCode == 409) {
        return ReportResult(
          success: false,
          message: 'You have already reported this comment',
        );
      } else {
        return ReportResult(
          success: false,
          message: 'Failed to submit report',
        );
      }
    } catch (e) {
      print('Report failed: $e');
      return ReportResult(
        success: false,
        message: 'Network error. Please try again.',
      );
    }
  }
}
