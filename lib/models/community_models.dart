import 'package:flutter/material.dart';

/// Community type enum with visual properties
enum CommunityType {
  interest,
  location;

  String get displayName => switch (this) {
        interest => 'Interest',
        location => 'Location',
      };

  IconData get icon => switch (this) {
        interest => Icons.interests,
        location => Icons.location_on,
      };

  Color get color => switch (this) {
        interest => const Color(0xFF4CAF50),
        location => const Color(0xFF2196F3),
      };

  static CommunityType fromString(String? value) {
    return CommunityType.values.firstWhere(
      (type) => type.name.toLowerCase() == value?.toLowerCase(),
      orElse: () => CommunityType.interest,
    );
  }
}

/// Community status enum
enum CommunityStatus {
  pending,
  approved,
  rejected,
  archived;

  String get displayName => switch (this) {
        pending => 'Pending',
        approved => 'Approved',
        rejected => 'Rejected',
        archived => 'Archived',
      };

  static CommunityStatus fromString(String? value) {
    return CommunityStatus.values.firstWhere(
      (status) => status.name.toLowerCase() == value?.toLowerCase(),
      orElse: () => CommunityStatus.pending,
    );
  }
}

/// Main Community model
class Community {
  final String id;
  final String name;
  final String description;
  final CommunityType type;
  final CommunityStatus status;
  final String? coverImageUrl;
  final String? iconUrl;
  final String? location;
  final List<String> tags;
  final int memberCount;
  final DateTime createdAt;
  final String createdByUserId;
  final bool isJoined;
  final DateTime? joinedAt;
  final String? memberRole;

  Community({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.status,
    this.coverImageUrl,
    this.iconUrl,
    this.location,
    this.tags = const [],
    required this.memberCount,
    required this.createdAt,
    required this.createdByUserId,
    this.isJoined = false,
    this.joinedAt,
    this.memberRole,
  });

  factory Community.fromJson(Map<String, dynamic> json) {
    // Parse createdAt timestamp
    DateTime createdAt;
    if (json['createdAt'] != null) {
      final dateData = json['createdAt'];
      if (dateData is Map && dateData['_seconds'] != null) {
        createdAt = DateTime.fromMillisecondsSinceEpoch(
          (dateData['_seconds'] as int) * 1000,
        );
      } else if (dateData is String) {
        createdAt = DateTime.tryParse(dateData) ?? DateTime.now();
      } else {
        createdAt = DateTime.now();
      }
    } else {
      createdAt = DateTime.now();
    }

    // Parse joinedAt timestamp
    DateTime? joinedAt;
    if (json['joinedAt'] != null) {
      final joinedData = json['joinedAt'];
      if (joinedData is Map && joinedData['_seconds'] != null) {
        joinedAt = DateTime.fromMillisecondsSinceEpoch(
          (joinedData['_seconds'] as int) * 1000,
        );
      } else if (joinedData is String) {
        joinedAt = DateTime.tryParse(joinedData);
      }
    }

    // Parse tags
    List<String> tags = [];
    if (json['tags'] != null) {
      tags = (json['tags'] as List<dynamic>)
          .map((tag) => tag.toString())
          .toList();
    }

    return Community(
      id: json['id']?.toString() ?? json['communityId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      type: CommunityType.fromString(json['type']?.toString()),
      status: CommunityStatus.fromString(json['status']?.toString()),
      coverImageUrl: json['coverImageUrl']?.toString(),
      iconUrl: json['iconUrl']?.toString(),
      location: json['location']?.toString(),
      tags: tags,
      memberCount: json['memberCount'] as int? ?? 0,
      createdAt: createdAt,
      createdByUserId: json['createdByUserId']?.toString() ?? '',
      isJoined: json['isJoined'] as bool? ?? false,
      joinedAt: joinedAt,
      memberRole: json['memberRole']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'type': type.name,
        'status': status.name,
        'coverImageUrl': coverImageUrl,
        'iconUrl': iconUrl,
        'location': location,
        'tags': tags,
        'memberCount': memberCount,
        'createdAt': createdAt.toIso8601String(),
        'createdByUserId': createdByUserId,
        'isJoined': isJoined,
        'joinedAt': joinedAt?.toIso8601String(),
        'memberRole': memberRole,
      };

  /// Create a copy with modified fields
  Community copyWith({
    String? id,
    String? name,
    String? description,
    CommunityType? type,
    CommunityStatus? status,
    String? coverImageUrl,
    String? iconUrl,
    String? location,
    List<String>? tags,
    int? memberCount,
    DateTime? createdAt,
    String? createdByUserId,
    bool? isJoined,
    DateTime? joinedAt,
    String? memberRole,
  }) {
    return Community(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      status: status ?? this.status,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      iconUrl: iconUrl ?? this.iconUrl,
      location: location ?? this.location,
      tags: tags ?? this.tags,
      memberCount: memberCount ?? this.memberCount,
      createdAt: createdAt ?? this.createdAt,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      isJoined: isJoined ?? this.isJoined,
      joinedAt: joinedAt ?? this.joinedAt,
      memberRole: memberRole ?? this.memberRole,
    );
  }
}

/// Request for creating a new community
class CommunityRequest {
  final String name;
  final String description;
  final CommunityType type;
  final String? location;
  final List<String> tags;

  CommunityRequest({
    required this.name,
    required this.description,
    required this.type,
    this.location,
    this.tags = const [],
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'type': type.name,
        'location': location,
        'tags': tags,
      };
}

/// Response wrapper for community list endpoints
class CommunitiesResponse {
  final List<Community> communities;
  final bool hasMore;
  final String? lastCommunityId;
  final int count;
  final int? totalCount;

  CommunitiesResponse({
    required this.communities,
    required this.hasMore,
    this.lastCommunityId,
    required this.count,
    this.totalCount,
  });

  factory CommunitiesResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;

    List<Community> communities = [];
    if (data['communities'] != null) {
      communities = (data['communities'] as List<dynamic>)
          .map((c) => Community.fromJson(c as Map<String, dynamic>))
          .toList();
    }

    return CommunitiesResponse(
      communities: communities,
      hasMore: data['hasMore'] as bool? ?? false,
      lastCommunityId: data['lastCommunityId']?.toString(),
      count: data['count'] as int? ?? communities.length,
      totalCount: data['totalCount'] as int?,
    );
  }
}
