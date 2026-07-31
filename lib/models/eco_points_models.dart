/// Event types that can trigger point changes
enum PointsEventType {
  dailyLogSubmitted,
  dailyLogStreakBonus,
  dailyLogStreakBroken,
  communityPostCreated,
  communityPostStreakBonus,
  communityPostStreakBroken,
  challengeCompleted,
  challengeJoined,
  manualAdjustment,
}

/// Represents a single points transaction
class PointsTransaction {
  final String id;
  final int pointsDelta;
  final String reason;
  final String category;
  final DateTime timestamp;
  final String? relatedEntityId;

  PointsTransaction({
    required this.id,
    required this.pointsDelta,
    required this.reason,
    required this.category,
    required this.timestamp,
    this.relatedEntityId,
  });

  factory PointsTransaction.fromJson(Map<String, dynamic> json) {
    return PointsTransaction(
      id: json['id'] ?? '',
      pointsDelta: json['pointsDelta'] ?? json['amount'] ?? 0,
      reason: json['reason'] ?? '',
      category: json['category'] ?? 'unknown',
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      relatedEntityId: json['relatedEntityId'] ?? json['referenceId'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'pointsDelta': pointsDelta,
    'reason': reason,
    'category': category,
    'timestamp': timestamp.toIso8601String(),
    'relatedEntityId': relatedEntityId,
  };

  bool get isPositive => pointsDelta > 0;
  bool get isNegative => pointsDelta < 0;
}

/// Streak information for a specific activity type
class StreakInfo {
  final int current;
  final int longest;
  final DateTime? lastActivity;

  StreakInfo({
    required this.current,
    this.longest = 0,
    this.lastActivity,
  });

  factory StreakInfo.fromJson(Map<String, dynamic> json) {
    return StreakInfo(
      current: json['current'] ?? json['dailyLog'] ?? json['communityPosting'] ?? 0,
      longest: json['longest'] ?? 0,
      lastActivity: json['lastActivity'] != null
          ? DateTime.parse(json['lastActivity'])
          : null,
    );
  }

  factory StreakInfo.empty() => StreakInfo(current: 0, longest: 0);

  Map<String, dynamic> toJson() => {
    'current': current,
    'longest': longest,
    'lastActivity': lastActivity?.toIso8601String(),
  };
}

/// Represents the user's complete EcoPoints profile
class EcoPointsProfile {
  final int currentPoints;
  final int dailyLogStreak;
  final int communityPostStreak;
  final int streakFreezes;
  final DateTime? lastDailyLogDate;
  final DateTime? lastPostDate;
  final List<PointsTransaction> recentTransactions;

  EcoPointsProfile({
    required this.currentPoints,
    required this.dailyLogStreak,
    required this.communityPostStreak,
    this.streakFreezes = 1,
    this.lastDailyLogDate,
    this.lastPostDate,
    this.recentTransactions = const [],
  });

  factory EcoPointsProfile.fromJson(Map<String, dynamic> json) {
    // Handle nested gamification object or direct object
    final data = json['gamification'] ?? json;

    return EcoPointsProfile(
      currentPoints: data['ecoPoints'] ?? data['currentPoints'] ?? 0,
      dailyLogStreak: data['dailyLogStreak'] ?? 0,
      communityPostStreak: data['communityPostStreak'] ?? 0,
      streakFreezes: data['streakFreezes'] ?? 1,
      lastDailyLogDate: _parseDate(data['lastDailyLogDate']),
      lastPostDate: _parseDate(data['lastPostDate']),
      recentTransactions: (data['recentTransactions'] as List<dynamic>?)
          ?.map((t) => PointsTransaction.fromJson(t))
          .toList() ?? [],
    );
  }

  factory EcoPointsProfile.empty() {
    return EcoPointsProfile(
      currentPoints: 0,
      dailyLogStreak: 0,
      communityPostStreak: 0,
      recentTransactions: [],
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is String) return DateTime.tryParse(value);
    if (value is Map && value['_seconds'] != null) {
      return DateTime.fromMillisecondsSinceEpoch(
        (value['_seconds'] as int) * 1000,
      );
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'currentPoints': currentPoints,
    'dailyLogStreak': dailyLogStreak,
    'communityPostStreak': communityPostStreak,
    'lastDailyLogDate': lastDailyLogDate?.toIso8601String(),
    'lastPostDate': lastPostDate?.toIso8601String(),
    'recentTransactions': recentTransactions.map((t) => t.toJson()).toList(),
  };

  EcoPointsProfile copyWith({
    int? currentPoints,
    int? dailyLogStreak,
    int? communityPostStreak,
    DateTime? lastDailyLogDate,
    DateTime? lastPostDate,
    List<PointsTransaction>? recentTransactions,
  }) {
    return EcoPointsProfile(
      currentPoints: currentPoints ?? this.currentPoints,
      dailyLogStreak: dailyLogStreak ?? this.dailyLogStreak,
      communityPostStreak: communityPostStreak ?? this.communityPostStreak,
      lastDailyLogDate: lastDailyLogDate ?? this.lastDailyLogDate,
      lastPostDate: lastPostDate ?? this.lastPostDate,
      recentTransactions: recentTransactions ?? this.recentTransactions,
    );
  }
}

/// Event object emitted when points change (for triggering animations)
class PointsChangeEvent {
  final int previousPoints;
  final int newPoints;
  final int delta;
  final PointsEventType eventType;
  final String? message;
  final DateTime timestamp;

  PointsChangeEvent({
    required this.previousPoints,
    required this.newPoints,
    required this.delta,
    required this.eventType,
    this.message,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  factory PointsChangeEvent.fromApiResponse({
    required int previousPoints,
    required Map<String, dynamic> gamificationData,
  }) {
    final newPoints = gamificationData['ecoPoints'] ?? previousPoints;
    final delta = gamificationData['pointsDelta'] ?? (newPoints - previousPoints);
    final reason = gamificationData['reason'] as String?;

    return PointsChangeEvent(
      previousPoints: previousPoints,
      newPoints: newPoints,
      delta: delta,
      eventType: _inferEventType(reason),
      message: reason,
    );
  }

  static PointsEventType _inferEventType(String? reason) {
    if (reason == null) return PointsEventType.manualAdjustment;

    final lowerReason = reason.toLowerCase();
    if (lowerReason.contains('daily log')) {
      if (lowerReason.contains('bonus') || lowerReason.contains('streak')) {
        return PointsEventType.dailyLogStreakBonus;
      }
      return PointsEventType.dailyLogSubmitted;
    }
    if (lowerReason.contains('post') || lowerReason.contains('community')) {
      if (lowerReason.contains('bonus') || lowerReason.contains('streak')) {
        return PointsEventType.communityPostStreakBonus;
      }
      return PointsEventType.communityPostCreated;
    }
    if (lowerReason.contains('challenge')) {
      if (lowerReason.contains('complete')) {
        return PointsEventType.challengeCompleted;
      }
      return PointsEventType.challengeJoined;
    }
    if (lowerReason.contains('penalty') || lowerReason.contains('broken')) {
      if (lowerReason.contains('post')) {
        return PointsEventType.communityPostStreakBroken;
      }
      return PointsEventType.dailyLogStreakBroken;
    }

    return PointsEventType.manualAdjustment;
  }

  bool get isPositive => delta > 0;
  bool get isNegative => delta < 0;
  bool get isNeutral => delta == 0;

  String get displayDelta => isPositive ? '+$delta' : '$delta';
}
