// Leaderboard data models for EcoCue gamification system

/// Represents a single entry in the leaderboard
class LeaderboardEntry {
  final int rank;
  final String userId;
  final String displayName;
  final String? profilePictureUrl;
  final int ecoPoints;
  final int dailyLogStreak;
  final int challengesCompleted;
  final bool isCurrentUser;

  LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.displayName,
    this.profilePictureUrl,
    required this.ecoPoints,
    this.dailyLogStreak = 0,
    this.challengesCompleted = 0,
    this.isCurrentUser = false,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json,
      {String? currentUserId}) {
    final oderId = json['userId'] ?? '';
    return LeaderboardEntry(
      rank: json['rank'] ?? 0,
      userId: oderId,
      displayName: json['displayName'] ?? 'Anonymous',
      profilePictureUrl: json['profilePictureUrl'],
      ecoPoints: json['ecoPoints'] ?? 0,
      dailyLogStreak: json['dailyLogStreak'] ?? 0,
      challengesCompleted: json['challengesCompleted'] ?? 0,
      isCurrentUser: currentUserId != null && oderId == currentUserId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'rank': rank,
      'userId': userId,
      'displayName': displayName,
      'profilePictureUrl': profilePictureUrl,
      'ecoPoints': ecoPoints,
      'dailyLogStreak': dailyLogStreak,
      'challengesCompleted': challengesCompleted,
    };
  }
}

/// Represents the full leaderboard response from the API
class LeaderboardResponse {
  final LeaderboardPeriod period;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final List<LeaderboardEntry> entries;
  final int totalParticipants;
  final bool hasMore;
  final int offset;
  final LeaderboardEntry? currentUserRank;

  LeaderboardResponse({
    required this.period,
    this.periodStart,
    this.periodEnd,
    required this.entries,
    required this.totalParticipants,
    this.hasMore = false,
    this.offset = 0,
    this.currentUserRank,
  });

  factory LeaderboardResponse.fromJson(Map<String, dynamic> json,
      {String? currentUserId}) {
    final data = json['data'] ?? json;
    return LeaderboardResponse(
      period: LeaderboardPeriod.fromString(data['period'] ?? 'all-time'),
      periodStart: data['periodStart'] != null
          ? DateTime.tryParse(data['periodStart'])
          : null,
      periodEnd: data['periodEnd'] != null
          ? DateTime.tryParse(data['periodEnd'])
          : null,
      entries: (data['entries'] as List<dynamic>?)
              ?.map((e) =>
                  LeaderboardEntry.fromJson(e, currentUserId: currentUserId))
              .toList() ??
          [],
      totalParticipants: data['totalParticipants'] ?? 0,
      hasMore: data['pagination']?['hasMore'] ?? false,
      offset: data['pagination']?['offset'] ?? 0,
      currentUserRank: data['currentUserRank'] != null
          ? LeaderboardEntry.fromJson(data['currentUserRank'],
              currentUserId: currentUserId)
          : null,
    );
  }
}

/// Enum for leaderboard time periods
enum LeaderboardPeriod {
  allTime('all-time', 'All Time'),
  weekly('weekly', 'Weekly'),
  monthly('monthly', 'Monthly');

  final String value;
  final String displayName;

  const LeaderboardPeriod(this.value, this.displayName);

  static LeaderboardPeriod fromString(String value) {
    return LeaderboardPeriod.values.firstWhere(
      (e) => e.value == value,
      orElse: () => LeaderboardPeriod.allTime,
    );
  }
}
