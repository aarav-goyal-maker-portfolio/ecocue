import 'package:flutter/material.dart';

/// Challenge type enum with visual properties
enum ChallengeType {
  electricity,
  digital,
  transport,
  diet,
  lifestyle;

  String get emoji => switch (this) {
        electricity => '⚡',
        digital => '📱',
        transport => '🚲',
        diet => '🥗',
        lifestyle => '🌱',
      };

  String get displayName => switch (this) {
        electricity => 'Electricity',
        digital => 'Digital',
        transport => 'Transport',
        diet => 'Diet',
        lifestyle => 'Lifestyle',
      };

  Color get gradientStart => switch (this) {
        electricity => const Color(0xFFFFD54F),
        digital => const Color(0xFF64B5F6),
        transport => const Color(0xFF81C784),
        diet => const Color(0xFFFFB74D),
        lifestyle => const Color(0xFF4CAF50),
      };

  Color get gradientEnd => switch (this) {
        electricity => const Color(0xFFFFC107),
        digital => const Color(0xFF2196F3),
        transport => const Color(0xFF4CAF50),
        diet => const Color(0xFFFF9800),
        lifestyle => const Color(0xFF2E7D32),
      };

  static ChallengeType fromString(String? value) {
    return ChallengeType.values.firstWhere(
      (type) => type.name.toLowerCase() == value?.toLowerCase(),
      orElse: () => ChallengeType.lifestyle,
    );
  }
}

/// Difficulty level enum with color mapping
enum ChallengeDifficulty {
  beginner,
  intermediate,
  expert;

  Color get color => switch (this) {
        beginner => const Color(0xFF4CAF50),
        intermediate => const Color(0xFFFF9800),
        expert => const Color(0xFFF44336),
      };

  String get displayName => switch (this) {
        beginner => 'Beginner',
        intermediate => 'Intermediate',
        expert => 'Expert',
      };

  static ChallengeDifficulty fromString(String? value) {
    return ChallengeDifficulty.values.firstWhere(
      (diff) => diff.name.toLowerCase() == value?.toLowerCase(),
      orElse: () => ChallengeDifficulty.beginner,
    );
  }
}

/// Check-in status for activity log
enum CheckInStatus {
  completed,
  missed,
  pending,
  future;
}

/// Record of a daily check-in
class CheckInRecord {
  final String id;
  final DateTime date;
  final int dayNumber;
  final bool isCompleted;
  final String? note;

  CheckInRecord({
    required this.id,
    required this.date,
    required this.dayNumber,
    required this.isCompleted,
    this.note,
  });

  factory CheckInRecord.fromJson(Map<String, dynamic> json) {
    DateTime recordDate;
    if (json['date'] != null) {
      final dateData = json['date'];
      if (dateData is Map && dateData['_seconds'] != null) {
        recordDate = DateTime.fromMillisecondsSinceEpoch(
          (dateData['_seconds'] as int) * 1000,
        );
      } else if (dateData is String) {
        recordDate = DateTime.tryParse(dateData) ?? DateTime.now();
      } else {
        recordDate = DateTime.now();
      }
    } else {
      recordDate = DateTime.now();
    }

    return CheckInRecord(
      id: json['id']?.toString() ?? '',
      date: recordDate,
      dayNumber: json['dayNumber'] as int? ?? 1,
      isCompleted: json['isCompleted'] as bool? ?? false,
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'dayNumber': dayNumber,
        'isCompleted': isCompleted,
        'note': note,
      };
}

/// Entry for activity log timeline display
class ActivityLogEntry {
  final int dayNumber;
  final DateTime date;
  final CheckInStatus status;
  final bool isToday;
  final CheckInRecord? checkInRecord;

  ActivityLogEntry({
    required this.dayNumber,
    required this.date,
    required this.status,
    required this.isToday,
    this.checkInRecord,
  });
}

/// Main Challenge model
class Challenge {
  final String id;
  final String name;
  final String description;
  final ChallengeType type;
  final ChallengeDifficulty difficulty;
  final int duration; // in days
  final int pointsAwarded;
  final double progress;
  final bool isCompleted;
  final int pointsEarned;
  final DateTime? joinedAt;
  final DateTime? endDate;
  final String? badgeAwarded;
  final List<CheckInRecord> checkInHistory;

  Challenge({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.difficulty,
    required this.duration,
    required this.pointsAwarded,
    this.progress = 0,
    this.isCompleted = false,
    this.pointsEarned = 0,
    this.joinedAt,
    this.endDate,
    this.badgeAwarded,
    this.checkInHistory = const [],
  });

  /// Time remaining until challenge ends
  Duration get timeRemaining {
    if (endDate == null) return Duration.zero;
    final remaining = endDate!.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Whether challenge is currently active (joined and not expired)
  bool get isActive => joinedAt != null && endDate != null && endDate!.isAfter(DateTime.now());

  /// Whether challenge has been joined
  bool get isJoined => joinedAt != null;

  /// Number of days completed based on check-in history
  int get daysCompleted => checkInHistory.where((c) => c.isCompleted).length;

  /// Current streak of consecutive check-ins
  int get currentStreak {
    if (checkInHistory.isEmpty) return 0;

    final sortedHistory = List<CheckInRecord>.from(checkInHistory)
      ..sort((a, b) => b.dayNumber.compareTo(a.dayNumber));

    int streak = 0;
    int expectedDay = sortedHistory.first.dayNumber;

    for (final record in sortedHistory) {
      if (record.dayNumber == expectedDay && record.isCompleted) {
        streak++;
        expectedDay--;
      } else {
        break;
      }
    }

    return streak;
  }

  /// Whether user can check in today
  bool get canCheckInToday {
    if (!isActive) return false;

    final today = DateTime.now();
    final startOfToday = DateTime(today.year, today.month, today.day);

    // Check if already checked in today
    final hasCheckedInToday = checkInHistory.any((record) {
      final recordDate = DateTime(record.date.year, record.date.month, record.date.day);
      return recordDate.isAtSameMomentAs(startOfToday) && record.isCompleted;
    });

    return !hasCheckedInToday;
  }

  /// Generate activity log entries for the timeline
  List<ActivityLogEntry> generateActivityLog() {
    if (joinedAt == null) return [];

    final entries = <ActivityLogEntry>[];
    final startDate = DateTime(joinedAt!.year, joinedAt!.month, joinedAt!.day);
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);

    for (int day = 1; day <= duration; day++) {
      final date = startDate.add(Duration(days: day - 1));
      final dateStart = DateTime(date.year, date.month, date.day);
      final isToday = dateStart.isAtSameMomentAs(todayStart);
      final isFuture = dateStart.isAfter(todayStart);

      // Find check-in record for this day
      final checkIn = checkInHistory.cast<CheckInRecord?>().firstWhere(
            (c) => c?.dayNumber == day,
            orElse: () => null,
          );

      CheckInStatus status;
      if (isFuture) {
        status = CheckInStatus.future;
      } else if (checkIn?.isCompleted == true) {
        status = CheckInStatus.completed;
      } else if (isToday) {
        status = CheckInStatus.pending;
      } else {
        status = CheckInStatus.missed;
      }

      entries.add(ActivityLogEntry(
        dayNumber: day,
        date: date,
        status: status,
        isToday: isToday,
        checkInRecord: checkIn,
      ));
    }

    return entries;
  }

  factory Challenge.fromJson(Map<String, dynamic> json) {
    // Parse joinedAt timestamp
    DateTime? joinedAt;
    if (json['joinedAt'] != null) {
      final joinedAtData = json['joinedAt'];
      if (joinedAtData is Map && joinedAtData['_seconds'] != null) {
        joinedAt = DateTime.fromMillisecondsSinceEpoch(
          (joinedAtData['_seconds'] as int) * 1000,
        );
      } else if (joinedAtData is String) {
        joinedAt = DateTime.tryParse(joinedAtData);
      }
    }

    // Parse endDate timestamp
    DateTime? endDate;
    if (json['endDate'] != null) {
      final endDateData = json['endDate'];
      if (endDateData is Map && endDateData['_seconds'] != null) {
        endDate = DateTime.fromMillisecondsSinceEpoch(
          (endDateData['_seconds'] as int) * 1000,
        );
      } else if (endDateData is String) {
        endDate = DateTime.tryParse(endDateData);
      }
    }

    // Parse check-in history
    List<CheckInRecord> checkInHistory = [];
    if (json['checkInHistory'] != null && json['checkInHistory'] is List) {
      checkInHistory = (json['checkInHistory'] as List)
          .map((item) => CheckInRecord.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    // Parse duration first as we need it for progress calculation
    final duration = json['duration'] as int? ?? 7;

    // Parse progress - backend stores raw count (0, 1, 2...) for user challenges
    // but may return percentage for some endpoints. If progress <= duration, treat as raw count.
    double progress = (json['progress'] as num?)?.toDouble() ?? 0;
    if (progress <= duration && duration > 0) {
      // Convert raw progress to percentage
      progress = (progress / duration) * 100;
    }

    return Challenge(
      id: json['id']?.toString() ?? json['challengeId']?.toString() ?? '',
      name: json['name']?.toString() ?? json['challengeName']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      type: ChallengeType.fromString(
        json['type']?.toString() ?? json['challengeType']?.toString(),
      ),
      difficulty: ChallengeDifficulty.fromString(json['difficulty']?.toString()),
      duration: duration,
      pointsAwarded: json['pointsAwarded'] as int? ?? 0,
      progress: progress,
      isCompleted: json['isCompleted'] as bool? ?? false,
      pointsEarned: json['pointsEarned'] as int? ?? 0,
      joinedAt: joinedAt,
      endDate: endDate,
      badgeAwarded: json['badgeAwarded']?.toString(),
      checkInHistory: checkInHistory,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'type': type.name,
        'difficulty': difficulty.name,
        'duration': duration,
        'pointsAwarded': pointsAwarded,
        'progress': progress,
        'isCompleted': isCompleted,
        'pointsEarned': pointsEarned,
        'joinedAt': joinedAt?.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'badgeAwarded': badgeAwarded,
        'checkInHistory': checkInHistory.map((c) => c.toJson()).toList(),
      };

  /// Create a copy with updated fields
  Challenge copyWith({
    String? id,
    String? name,
    String? description,
    ChallengeType? type,
    ChallengeDifficulty? difficulty,
    int? duration,
    int? pointsAwarded,
    double? progress,
    bool? isCompleted,
    int? pointsEarned,
    DateTime? joinedAt,
    DateTime? endDate,
    String? badgeAwarded,
    List<CheckInRecord>? checkInHistory,
  }) {
    return Challenge(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      difficulty: difficulty ?? this.difficulty,
      duration: duration ?? this.duration,
      pointsAwarded: pointsAwarded ?? this.pointsAwarded,
      progress: progress ?? this.progress,
      isCompleted: isCompleted ?? this.isCompleted,
      pointsEarned: pointsEarned ?? this.pointsEarned,
      joinedAt: joinedAt ?? this.joinedAt,
      endDate: endDate ?? this.endDate,
      badgeAwarded: badgeAwarded ?? this.badgeAwarded,
      checkInHistory: checkInHistory ?? this.checkInHistory,
    );
  }
}

/// Result from joining a challenge
class JoinChallengeResult {
  final bool success;
  final Challenge? challenge;
  final String? error;
  final Map<String, dynamic>? gamification;

  JoinChallengeResult({
    required this.success,
    this.challenge,
    this.error,
    this.gamification,
  });
}

/// Result from checking in to a challenge
class CheckInResult {
  final bool success;
  final CheckInRecord? record;
  final double? newProgress;
  final int? pointsAwarded;
  final bool? challengeCompleted;
  final String? error;
  final Map<String, dynamic>? gamification;
  final double? confidence;
  final String? validationStatus;
  final String? message;

  CheckInResult({
    required this.success,
    this.record,
    this.newProgress,
    this.pointsAwarded,
    this.challengeCompleted,
    this.error,
    this.gamification,
    this.confidence,
    this.validationStatus,
    this.message,
  });

  factory CheckInResult.fromJson(Map<String, dynamic> json) {
    CheckInRecord? record;
    if (json['checkIn'] != null) {
      record = CheckInRecord.fromJson(json['checkIn'] as Map<String, dynamic>);
    }

    return CheckInResult(
      success: json['success'] as bool? ?? false,
      record: record,
      newProgress: (json['progress']?['current'] as num?)?.toDouble(),
      pointsAwarded: json['gamification']?['pointsDelta'] as int?,
      challengeCompleted: json['challengeCompleted'] as bool?,
      gamification: json['gamification'] as Map<String, dynamic>?,
      confidence: (json['confidence'] as num?)?.toDouble(),
      validationStatus: json['validationStatus'] as String?,
      message: json['message'] as String?,
    );
  }
}

/// Challenge progress with check-in history
class ChallengeProgress {
  final Challenge challenge;
  final List<CheckInRecord> checkInHistory;
  final int currentStreak;
  final int longestStreak;

  ChallengeProgress({
    required this.challenge,
    required this.checkInHistory,
    required this.currentStreak,
    required this.longestStreak,
  });

  factory ChallengeProgress.fromJson(Map<String, dynamic> json) {
    final challenge = Challenge.fromJson(json['challenge'] as Map<String, dynamic>? ?? json);

    List<CheckInRecord> checkInHistory = [];
    if (json['checkInHistory'] != null && json['checkInHistory'] is List) {
      checkInHistory = (json['checkInHistory'] as List)
          .map((item) => CheckInRecord.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    // Extract pointsEarned from rewards object (backend structure)
    final rewards = json['rewards'] as Map<String, dynamic>?;
    final pointsEarned = rewards?['pointsEarned'] as int? ?? json['pointsEarned'] as int? ?? 0;

    // Extract progress data for raw progress count
    final progress = json['progress'] as Map<String, dynamic>?;
    final rawProgress = progress?['current'] as int? ?? 0;
    final duration = progress?['target'] as int? ?? challenge.duration;
    final progressPercentage = duration > 0 ? (rawProgress / duration) * 100 : 0.0;

    return ChallengeProgress(
      challenge: challenge.copyWith(
        checkInHistory: checkInHistory,
        pointsEarned: pointsEarned,
        progress: progressPercentage,
      ),
      checkInHistory: checkInHistory,
      currentStreak: json['streak']?['current'] as int? ?? 0,
      longestStreak: json['streak']?['longest'] as int? ?? 0,
    );
  }
}

/// Event emitted when a check-in occurs (for animations)
class CheckInEvent {
  final String challengeId;
  final int newProgress;
  final int pointsAwarded;
  final bool challengeCompleted;

  CheckInEvent({
    required this.challengeId,
    required this.newProgress,
    required this.pointsAwarded,
    required this.challengeCompleted,
  });
}
