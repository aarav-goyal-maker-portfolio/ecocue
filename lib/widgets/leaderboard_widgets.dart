import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/leaderboard_models.dart';
import 'package:ecohealth/widgets/user_info_widget.dart';

// Medal colors
const Color _goldColor = Color(0xFFFFD700);
const Color _silverColor = Color(0xFFC0C0C0);
const Color _bronzeColor = Color(0xFFCD7F32);

/// Podium widget displaying top 3 users with medals
class PodiumWidget extends StatelessWidget {
  final LeaderboardEntry? first;
  final LeaderboardEntry? second;
  final LeaderboardEntry? third;

  const PodiumWidget({
    super.key,
    this.first,
    this.second,
    this.third,
  });

  @override
  Widget build(BuildContext context) {
    // If no entries, show empty state
    if (first == null && second == null && third == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Second place (left)
          if (second != null)
            Expanded(child: _buildPodiumColumn(context, second!, 2, 90))
          else
            const Expanded(child: SizedBox()),
          const SizedBox(width: 8),
          // First place (center) - tallest
          if (first != null)
            Expanded(child: _buildPodiumColumn(context, first!, 1, 120))
          else
            const Expanded(child: SizedBox()),
          const SizedBox(width: 8),
          // Third place (right)
          if (third != null)
            Expanded(child: _buildPodiumColumn(context, third!, 3, 70))
          else
            const Expanded(child: SizedBox()),
        ],
      ),
    );
  }

  Widget _buildPodiumColumn(
    BuildContext context,
    LeaderboardEntry entry,
    int rank,
    double podiumHeight,
  ) {
    final colors = _getRankColors(rank);
    final isFirst = rank == 1;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Crown/Medal icon
        Icon(
          isFirst ? Icons.emoji_events : Icons.workspace_premium,
          color: colors['medal'],
          size: isFirst ? 36 : 28,
        ),
        const SizedBox(height: 8),
        // Avatar with colored border
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: colors['border']!,
              width: isFirst ? 3.5 : 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: colors['glow']!.withOpacity(0.4),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
          child: UserAvatar(
            profilePicture: entry.profilePictureUrl,
            displayName: entry.displayName,
            size: isFirst ? 72 : 56,
          ),
        ),
        const SizedBox(height: 10),
        // Name
        SizedBox(
          width: 90,
          child: Text(
            entry.displayName,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: isFirst ? 14 : 12,
              fontWeight: FontWeight.w600,
              color: context.signUpTextHeader,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 4),
        // Points
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.eco,
              size: 14,
              color: context.ecoPointsGlow,
            ),
            const SizedBox(width: 4),
            Text(
              _formatPoints(entry.ecoPoints),
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: context.signUpTextHeader,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Podium stand
        Container(
          width: double.infinity,
          height: podiumHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                colors['podium']!,
                colors['podium']!.withOpacity(0.7),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            boxShadow: [
              BoxShadow(
                color: colors['podium']!.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              '$rank',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: isFirst ? 32 : 26,
                fontWeight: FontWeight.bold,
                color: Colors.white.withOpacity(0.95),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Map<String, Color> _getRankColors(int rank) {
    switch (rank) {
      case 1:
        return {
          'medal': _goldColor,
          'border': _goldColor,
          'glow': _goldColor,
          'podium': const Color(0xFFDAA520),
        };
      case 2:
        return {
          'medal': _silverColor,
          'border': _silverColor,
          'glow': _silverColor,
          'podium': const Color(0xFF808080),
        };
      case 3:
        return {
          'medal': _bronzeColor,
          'border': _bronzeColor,
          'glow': _bronzeColor,
          'podium': const Color(0xFF8D5524),
        };
      default:
        return {
          'medal': Colors.grey,
          'border': Colors.grey,
          'glow': Colors.grey,
          'podium': Colors.grey,
        };
    }
  }

  String _formatPoints(int points) {
    if (points >= 1000000) {
      return '${(points / 1000000).toStringAsFixed(1)}M';
    } else if (points >= 1000) {
      return '${(points / 1000).toStringAsFixed(1)}K';
    }
    return points.toString();
  }
}

/// Individual leaderboard entry tile for the list
class LeaderboardEntryTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final VoidCallback? onTap;

  const LeaderboardEntryTile({
    super.key,
    required this.entry,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCurrentUser = entry.isCurrentUser;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isCurrentUser
              ? context.ecoPointsGradientStart.withOpacity(0.4)
              : context.trackCardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isCurrentUser
                ? context.ecoPointsGlow.withOpacity(0.6)
                : context.trackCardBorder,
            width: isCurrentUser ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Rank number with badge styling for top ranks
            _buildRankBadge(context, entry.rank),
            const SizedBox(width: 14),
            // Avatar
            UserAvatar(
              profilePicture: entry.profilePictureUrl,
              displayName: entry.displayName,
              size: 44,
            ),
            const SizedBox(width: 12),
            // Name and streak
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.displayName,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.signUpTextHeader,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (entry.dailyLogStreak > 0) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(
                          Icons.local_fire_department,
                          size: 14,
                          color: context.postLikedColor,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${entry.dailyLogStreak} day streak',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 11,
                            color: context.dashboardEcoTipText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            // Points
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.eco,
                      size: 16,
                      color: context.ecoPointsGlow,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatPoints(entry.ecoPoints),
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: context.signUpTextHeader,
                      ),
                    ),
                  ],
                ),
                Text(
                  'pts',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 11,
                    color: context.dashboardEcoTipText,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRankBadge(BuildContext context, int rank) {
    Color? badgeColor;
    if (rank == 1) badgeColor = _goldColor;
    else if (rank == 2) badgeColor = _silverColor;
    else if (rank == 3) badgeColor = _bronzeColor;

    if (badgeColor != null) {
      return Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: badgeColor.withOpacity(0.2),
          shape: BoxShape.circle,
          border: Border.all(color: badgeColor, width: 2),
        ),
        child: Center(
          child: Text(
            '$rank',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: badgeColor,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: 32,
      child: Text(
        '#$rank',
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: context.dashboardEcoTipText,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  String _formatPoints(int points) {
    if (points >= 1000000) {
      return '${(points / 1000000).toStringAsFixed(1)}M';
    } else if (points >= 1000) {
      return '${(points / 1000).toStringAsFixed(1)}K';
    }
    return points.toString();
  }
}

/// Banner showing current user's rank when they're not visible in the list
class CurrentUserBanner extends StatelessWidget {
  final LeaderboardEntry entry;
  final VoidCallback? onTap;

  const CurrentUserBanner({
    super.key,
    required this.entry,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              context.ecoPointsGradientStart,
              context.ecoPointsGradientEnd,
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: context.ecoPointsGlow.withOpacity(0.5),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: context.ecoPointsGlow.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Your Rank label
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: context.ecoPointsGlow.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'YOUR RANK',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: context.ecoPointsGlow,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Rank number
            Text(
              '#${entry.rank}',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            const Spacer(),
            // Avatar
            UserAvatar(
              profilePicture: entry.profilePictureUrl,
              displayName: entry.displayName,
              size: 36,
            ),
            const SizedBox(width: 10),
            // Points
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.eco,
                  size: 18,
                  color: context.ecoPointsGlow,
                ),
                const SizedBox(width: 4),
                Text(
                  '${entry.ecoPoints}',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.signUpTextHeader,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty state widget for leaderboard
class LeaderboardEmptyState extends StatelessWidget {
  final String message;

  const LeaderboardEmptyState({
    super.key,
    this.message = 'No rankings available yet',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.leaderboard_outlined,
              size: 64,
              color: context.dashboardEcoTipText.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 16,
                color: context.dashboardEcoTipText,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Start logging your daily activities to earn EcoPoints!',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 13,
                color: context.dashboardEcoTipText.withOpacity(0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
