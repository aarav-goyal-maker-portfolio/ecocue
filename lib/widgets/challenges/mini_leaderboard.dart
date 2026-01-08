import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/widgets/challenges/participant_avatars.dart';

/// Mini leaderboard widget for challenge detail screens
class MiniLeaderboard extends StatelessWidget {
  /// List of leaderboard entries (top participants)
  final List<Participant> leaderboard;

  /// Current user's entry (may not be in top)
  final Participant? currentUser;

  /// Current user's rank
  final int? currentUserRank;

  /// Total number of participants
  final int totalParticipants;

  /// Whether data is loading
  final bool isLoading;

  /// Callback to view full leaderboard
  final VoidCallback? onViewAll;

  const MiniLeaderboard({
    super.key,
    required this.leaderboard,
    this.currentUser,
    this.currentUserRank,
    required this.totalParticipants,
    this.isLoading = false,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.black.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.leaderboard_rounded,
                    size: 20,
                    color: Color(0xFFFFD700),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Leaderboard',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: context.signUpTextHeader,
                        ),
                      ),
                      Text(
                        '$totalParticipants participants',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onViewAll != null)
                  TextButton(
                    onPressed: onViewAll,
                    child: Text(
                      'View All',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: context.startButtonChallengesPage,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Loading state
          if (isLoading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          // Empty state
          else if (leaderboard.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.people_outline_rounded,
                      size: 40,
                      color: context.dashboardEcoTipText,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No participants yet',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 14,
                        color: context.dashboardEcoTipText,
                      ),
                    ),
                  ],
                ),
              ),
            )
          // Leaderboard entries
          else ...[
            // Top 3 podium (if enough participants)
            if (leaderboard.length >= 3)
              _TopThreePodium(
                first: leaderboard[0],
                second: leaderboard[1],
                third: leaderboard[2],
              ),

            // Other entries
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  // If less than 3, show all as list
                  if (leaderboard.length < 3)
                    ...leaderboard.asMap().entries.map((entry) {
                      return _LeaderboardEntry(
                        participant: entry.value,
                        rank: entry.key + 1,
                        isCurrentUser: currentUser?.id == entry.value.id,
                      );
                    }),
                  // Show entries after top 3
                  if (leaderboard.length >= 3)
                    ...leaderboard.skip(3).take(2).toList().asMap().entries.map((entry) {
                      return _LeaderboardEntry(
                        participant: entry.value,
                        rank: entry.key + 4,
                        isCurrentUser: currentUser?.id == entry.value.id,
                      );
                    }),
                ],
              ),
            ),

            // Current user (if not in top 5)
            if (currentUser != null &&
                currentUserRank != null &&
                currentUserRank! > 5)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Expanded(child: Divider()),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              '•••',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                          Expanded(child: Divider()),
                        ],
                      ),
                    ),
                    _LeaderboardEntry(
                      participant: currentUser!,
                      rank: currentUserRank!,
                      isCurrentUser: true,
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

/// Top 3 podium display
class _TopThreePodium extends StatelessWidget {
  final Participant first;
  final Participant second;
  final Participant third;

  const _TopThreePodium({
    required this.first,
    required this.second,
    required this.third,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Second place
          Expanded(
            child: _PodiumPosition(
              participant: second,
              rank: 2,
              height: 70,
              color: const Color(0xFFC0C0C0),
            ),
          ),
          const SizedBox(width: 8),
          // First place
          Expanded(
            child: _PodiumPosition(
              participant: first,
              rank: 1,
              height: 90,
              color: const Color(0xFFFFD700),
            ),
          ),
          const SizedBox(width: 8),
          // Third place
          Expanded(
            child: _PodiumPosition(
              participant: third,
              rank: 3,
              height: 55,
              color: const Color(0xFFCD7F32),
            ),
          ),
        ],
      ),
    );
  }
}

/// Single podium position
class _PodiumPosition extends StatelessWidget {
  final Participant participant;
  final int rank;
  final double height;
  final Color color;

  const _PodiumPosition({
    required this.participant,
    required this.rank,
    required this.height,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Avatar with crown for #1
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              width: rank == 1 ? 56 : 48,
              height: rank == 1 ? 56 : 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.3),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: ClipOval(
                child: participant.profilePicture != null
                    ? Image.network(
                        participant.profilePicture!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            _buildPlaceholder(context, rank == 1 ? 56 : 48),
                      )
                    : _buildPlaceholder(context, rank == 1 ? 56 : 48),
              ),
            ),
            if (rank == 1)
              const Positioned(
                top: -12,
                child: Text('👑', style: TextStyle(fontSize: 20)),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Name
        Text(
          participant.displayName.split(' ').first,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: context.signUpTextHeader,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),

        // Progress
        Text(
          '${participant.progressPercentage}%',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 11,
            color: context.dashboardEcoTipText,
          ),
        ),
        const SizedBox(height: 8),

        // Podium bar
        Container(
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color,
                color.withOpacity(0.7),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
          child: Center(
            child: Text(
              '#$rank',
              style: const TextStyle(
                fontFamily: 'Lexend',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceholder(BuildContext context, double size) {
    final colorIndex = participant.displayName.hashCode % _avatarColors.length;
    final avatarColor = _avatarColors[colorIndex.abs()];
    final initial = participant.displayName.isNotEmpty
        ? participant.displayName[0].toUpperCase()
        : '?';

    return Container(
      width: size,
      height: size,
      color: avatarColor,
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

/// Leaderboard entry row
class _LeaderboardEntry extends StatelessWidget {
  final Participant participant;
  final int rank;
  final bool isCurrentUser;

  const _LeaderboardEntry({
    required this.participant,
    required this.rank,
    this.isCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? context.startButtonChallengesPage.withOpacity(0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: isCurrentUser
            ? Border.all(
                color: context.startButtonChallengesPage.withOpacity(0.3),
              )
            : null,
      ),
      child: Row(
        children: [
          // Rank
          SizedBox(
            width: 28,
            child: Text(
              '#$rank',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: context.dashboardEcoTipText,
              ),
            ),
          ),

          // Avatar
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isDark ? Colors.white24 : Colors.black12,
              ),
            ),
            child: ClipOval(
              child: participant.profilePicture != null
                  ? Image.network(
                      participant.profilePicture!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _buildPlaceholder(),
                    )
                  : _buildPlaceholder(),
            ),
          ),
          const SizedBox(width: 10),

          // Name
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    participant.displayName,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 13,
                      fontWeight: isCurrentUser ? FontWeight.w600 : FontWeight.w500,
                      color: context.signUpTextHeader,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isCurrentUser) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: context.startButtonChallengesPage,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'You',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Progress
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: participant.isCompleted
                  ? const Color(0xFF4CAF50).withOpacity(0.15)
                  : (isDark
                      ? Colors.white.withOpacity(0.1)
                      : Colors.black.withOpacity(0.05)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${participant.progressPercentage}%',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: participant.isCompleted
                    ? const Color(0xFF4CAF50)
                    : context.signUpTextHeader,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    final colorIndex = participant.displayName.hashCode % _avatarColors.length;
    final color = _avatarColors[colorIndex.abs()];
    final initial = participant.displayName.isNotEmpty
        ? participant.displayName[0].toUpperCase()
        : '?';

    return Container(
      color: color,
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            fontFamily: 'Lexend',
            fontSize: 14,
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
