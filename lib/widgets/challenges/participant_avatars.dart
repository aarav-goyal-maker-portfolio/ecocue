import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';

/// Model for a challenge participant
class Participant {
  final String id;
  final String displayName;
  final String? profilePicture;
  final int progressPercentage;
  final bool isCompleted;
  final int streak;

  Participant({
    required this.id,
    required this.displayName,
    this.profilePicture,
    required this.progressPercentage,
    this.isCompleted = false,
    this.streak = 0,
  });

  factory Participant.fromJson(Map<String, dynamic> json) {
    return Participant(
      id: json['uid'] ?? json['id'] ?? '',
      displayName: json['displayName'] ?? 'Anonymous',
      profilePicture: json['profilePicture'],
      progressPercentage: json['progressPercentage'] ?? 0,
      isCompleted: json['isCompleted'] ?? false,
      streak: json['streak'] ?? 0,
    );
  }
}

/// Stacked participant avatars display
class ParticipantAvatars extends StatelessWidget {
  /// List of participants to display
  final List<Participant> participants;

  /// Total count of participants (for "X others" text)
  final int totalCount;

  /// Max avatars to show before "+X others"
  final int maxVisible;

  /// Size of each avatar
  final double avatarSize;

  /// Overlap amount between avatars
  final double overlap;

  /// Callback when tapped (to show full list)
  final VoidCallback? onTap;

  const ParticipantAvatars({
    super.key,
    required this.participants,
    required this.totalCount,
    this.maxVisible = 5,
    this.avatarSize = 36,
    this.overlap = 12,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visibleParticipants = participants.take(maxVisible).toList();
    final remainingCount = totalCount - visibleParticipants.length;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Stacked avatars
            SizedBox(
              width: visibleParticipants.isEmpty
                  ? 0
                  : avatarSize +
                      (visibleParticipants.length - 1) * (avatarSize - overlap),
              height: avatarSize,
              child: Stack(
                children: List.generate(visibleParticipants.length, (index) {
                  final participant = visibleParticipants[index];
                  return Positioned(
                    left: index * (avatarSize - overlap),
                    child: _ParticipantAvatar(
                      participant: participant,
                      size: avatarSize,
                      showBorder: true,
                    ),
                  );
                }),
              ),
            ),

            // "+X others" text
            if (remainingCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.1)
                      : Colors.black.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '+$remainingCount',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.signUpTextHeader,
                  ),
                ),
              ),
            ],

            // Total count label
            if (totalCount > 0) ...[
              const SizedBox(width: 8),
              Text(
                totalCount == 1 ? 'participant' : 'participants',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  color: context.dashboardEcoTipText,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Single participant avatar with optional completion indicator
class _ParticipantAvatar extends StatelessWidget {
  final Participant participant;
  final double size;
  final bool showBorder;

  const _ParticipantAvatar({
    required this.participant,
    required this.size,
    this.showBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: showBorder
            ? Border.all(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                width: 2,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Avatar
          ClipOval(
            child: participant.profilePicture != null
                ? Image.network(
                    participant.profilePicture!,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _buildPlaceholder(context),
                  )
                : _buildPlaceholder(context),
          ),

          // Completion badge
          if (participant.isCompleted)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: size * 0.35,
                height: size * 0.35,
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.check,
                  size: size * 0.2,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(BuildContext context) {
    // Generate color from name
    final colorIndex = participant.displayName.hashCode % _avatarColors.length;
    final color = _avatarColors[colorIndex.abs()];
    final initial = participant.displayName.isNotEmpty
        ? participant.displayName[0].toUpperCase()
        : '?';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: size * 0.4,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  static const _avatarColors = [
    Color(0xFF4CAF50),
    Color(0xFF2196F3),
    Color(0xFFFF9800),
    Color(0xFF9C27B0),
    Color(0xFFE91E63),
    Color(0xFF00BCD4),
    Color(0xFFFF5722),
    Color(0xFF795548),
  ];
}

/// Expanded participant list view
class ParticipantListTile extends StatelessWidget {
  final Participant participant;
  final int? rank;
  final bool isCurrentUser;

  const ParticipantListTile({
    super.key,
    required this.participant,
    this.rank,
    this.isCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? context.startButtonChallengesPage.withOpacity(0.1)
            : (isDark
                ? Colors.white.withOpacity(0.05)
                : Colors.black.withOpacity(0.03)),
        borderRadius: BorderRadius.circular(12),
        border: isCurrentUser
            ? Border.all(
                color: context.startButtonChallengesPage.withOpacity(0.3),
              )
            : null,
      ),
      child: Row(
        children: [
          // Rank
          if (rank != null)
            SizedBox(
              width: 32,
              child: Text(
                '#$rank',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: rank! <= 3
                      ? _getRankColor(rank!)
                      : context.dashboardEcoTipText,
                ),
              ),
            ),

          // Avatar
          _ParticipantAvatar(
            participant: participant,
            size: 40,
          ),
          const SizedBox(width: 12),

          // Name and progress
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        participant.displayName,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: context.signUpTextHeader,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: context.startButtonChallengesPage,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'You',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    // Progress bar
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: participant.progressPercentage / 100,
                          backgroundColor: isDark
                              ? Colors.white.withOpacity(0.1)
                              : Colors.black.withOpacity(0.1),
                          valueColor: AlwaysStoppedAnimation(
                            participant.isCompleted
                                ? const Color(0xFF4CAF50)
                                : context.startButtonChallengesPage,
                          ),
                          minHeight: 6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${participant.progressPercentage}%',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.dashboardEcoTipText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Streak indicator
          if (participant.streak > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFF5722).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    size: 14,
                    color: Color(0xFFFF5722),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '${participant.streak}',
                    style: const TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFF5722),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:
        return const Color(0xFFFFD700); // Gold
      case 2:
        return const Color(0xFFC0C0C0); // Silver
      case 3:
        return const Color(0xFFCD7F32); // Bronze
      default:
        return Colors.grey;
    }
  }
}
