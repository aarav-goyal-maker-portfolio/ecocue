// models/ai_tip_models.dart

DateTime? parseDate(dynamic dateValue) {
  if (dateValue == null) return null;
  
  // Handle Firestore timestamp format
  if (dateValue is Map && dateValue.containsKey('_seconds')) {
    final seconds = dateValue['_seconds'] as int;
    final nanoseconds = (dateValue['_nanoseconds'] as int?) ?? 0;
    return DateTime.fromMillisecondsSinceEpoch(
      seconds * 1000 + (nanoseconds / 1000000).round()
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

class AiTipResponse {
  final bool success;
  final String message;
  final DateTime timestamp;
  final String tipId;
  final Map<String, String> tips; // Category to tip mapping
  final String date;
  final DateTime generatedAt;
  final bool isRead;
  final String source;

  /// Optional server hint: the category that matters most for this user
  /// (their biggest emitter). Older backends omit it.
  final String? priorityCategory;

  AiTipResponse({
    required this.success,
    required this.message,
    required this.timestamp,
    required this.tipId,
    required this.tips,
    required this.date,
    required this.generatedAt,
    required this.isRead,
    required this.source,
    this.priorityCategory,
  });

  /// Tips with [priorityCategory] first, otherwise in received order.
  /// (Firestore alphabetizes map keys, so without the hint the order is
  /// arbitrary but stable.)
  List<MapEntry<String, String>> get orderedTips {
    final entries = tips.entries.toList();
    final priority = priorityCategory;
    if (priority == null || !tips.containsKey(priority)) return entries;
    entries.sort((a, b) {
      if (a.key == priority) return -1;
      if (b.key == priority) return 1;
      return 0;
    });
    return entries;
  }

  factory AiTipResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    final tipsMap = data['tip'] as Map<String, dynamic>;

    // Only include actual tip categories, exclude metadata like 'regions'
    final validCategories = ['transport', 'diet', 'electricity', 'lifestyle'];
    final tips = Map<String, String>.fromEntries(
      tipsMap.entries
          .where((entry) => validCategories.contains(entry.key))
          .map((entry) => MapEntry(entry.key, entry.value.toString())),
    );

    return AiTipResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      timestamp: DateTime.parse(json['timestamp']),
      tipId: data['tipId'] ?? '',
      tips: tips,
      date: data['date'] ?? '',
      generatedAt: parseDate(data['generatedAt'])!,
      isRead: data['isRead'] ?? false,
      source: data['source'] ?? '',
      priorityCategory: data['priorityCategory'] as String?,
    );
  }
}