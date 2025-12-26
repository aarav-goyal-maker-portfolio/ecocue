/// Helper function to parse dates from various formats
DateTime? parseDateValue(dynamic dateValue) {
  if (dateValue == null) return null;

  // Handle Firestore timestamp format
  if (dateValue is Map && dateValue.containsKey('_seconds')) {
    final seconds = dateValue['_seconds'] as int;
    final nanoseconds = (dateValue['_nanoseconds'] as int?) ?? 0;
    return DateTime.fromMillisecondsSinceEpoch(
      seconds * 1000 + (nanoseconds / 1000000).round(),
    );
  }

  // Handle ISO string format
  if (dateValue is String) {
    try {
      return DateTime.parse(dateValue);
    } catch (e) {
      return null;
    }
  }

  return null;
}

/// Individual climate news article
class ClimateNewsArticle {
  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final String source;
  final DateTime publishedAt;
  final String url;

  ClimateNewsArticle({
    required this.id,
    required this.title,
    required this.description,
    this.imageUrl,
    required this.source,
    required this.publishedAt,
    required this.url,
  });

  factory ClimateNewsArticle.fromJson(Map<String, dynamic> json) {
    return ClimateNewsArticle(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      imageUrl: json['imageUrl'] as String?,
      source: json['source']?.toString() ?? 'Unknown',
      publishedAt: parseDateValue(json['publishedAt']) ?? DateTime.now(),
      url: json['url']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'imageUrl': imageUrl,
    'source': source,
    'publishedAt': publishedAt.toIso8601String(),
    'url': url,
  };

  /// Get relative time string (e.g., "2 hours ago")
  String get timeAgo {
    final difference = DateTime.now().difference(publishedAt);
    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

/// API response wrapper for climate news
class ClimateNewsResponse {
  final bool success;
  final String message;
  final DateTime timestamp;
  final List<ClimateNewsArticle> articles;
  final DateTime? cachedAt;
  final DateTime? cacheExpiresAt;

  ClimateNewsResponse({
    required this.success,
    required this.message,
    required this.timestamp,
    required this.articles,
    this.cachedAt,
    this.cacheExpiresAt,
  });

  factory ClimateNewsResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};
    final articlesList = data['articles'] as List? ?? [];

    return ClimateNewsResponse(
      success: json['success'] as bool? ?? false,
      message: json['message']?.toString() ?? '',
      timestamp: parseDateValue(json['timestamp']) ?? DateTime.now(),
      articles: articlesList
          .map((item) => ClimateNewsArticle.fromJson(item as Map<String, dynamic>))
          .toList(),
      cachedAt: parseDateValue(data['cachedAt']),
      cacheExpiresAt: parseDateValue(data['cacheExpiresAt']),
    );
  }
}
