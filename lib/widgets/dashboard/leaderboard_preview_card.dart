import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/leaderboard_models.dart';
import 'package:ecohealth/widgets/cached_profile_image.dart';
import 'package:ecohealth/widgets/common/eco_card.dart';
import 'package:ecohealth/widgets/common/icon_tile.dart';
import 'package:ecohealth/widgets/common/skeleton.dart';

/// The single leaderboard entry point on the dashboard: top 3 + your rank,
/// tap anywhere to open the full leaderboard. Falls back to the simple row
/// card when the preview can't load, so the feature never disappears.
class LeaderboardPreviewCard extends StatelessWidget {
  final LeaderboardResponse? data;
  final bool isLoading;

  const LeaderboardPreviewCard({
    super.key,
    required this.data,
    required this.isLoading,
  });

  static const _medals = ['🥇', '🥈', '🥉'];

  static String _formatPoints(int points) {
    final s = points.toString();
    if (s.length <= 3) return s;
    return '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
  }

  @override
  Widget build(BuildContext context) {
    final entries = data?.entries.take(3).toList() ?? const [];

    if (!isLoading && entries.isEmpty) return _fallbackCard(context);

    final you = data?.currentUserRank;

    return EcoCard(
      onTap: () => context.push('/leaderboard'),
      semanticLabel: you != null
          ? 'Leaderboard. You are ranked ${you.rank} with ${you.ecoPoints} points. Tap to open.'
          : 'Leaderboard. Tap to open.',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Leaderboard',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: context.eco.textPrimary,
                    ),
                  ),
                ),
                Text(
                  'View all',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: context.eco.glow,
                  ),
                ),
                Icon(Icons.chevron_right_rounded,
                    size: 16, color: context.eco.glow),
              ],
            ),
            const SizedBox(height: EcoTokens.s12),
            if (isLoading && entries.isEmpty)
              EcoSkeleton(
                child: Column(
                  children: List.generate(
                    3,
                    (i) => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          SkeletonBox(width: 28, height: 28, radius: 14),
                          SizedBox(width: EcoTokens.s12),
                          Expanded(child: SkeletonLine(width: 120)),
                          SkeletonLine(width: 48),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else ...[
              for (int i = 0; i < entries.length; i++) ...[
                if (i > 0) const SizedBox(height: EcoTokens.s8),
                _entryRow(context, i, entries[i]),
              ],
              if (you != null) ...[
                const SizedBox(height: EcoTokens.s12),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: EcoTokens.s12, vertical: EcoTokens.s8),
                  decoration: BoxDecoration(
                    color: context.eco.glow.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(EcoTokens.rChip),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '#${you.rank}',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: context.eco.glow,
                        ),
                      ),
                      const SizedBox(width: EcoTokens.s8),
                      Expanded(
                        child: Text(
                          'You',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: context.eco.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        _formatPoints(you.ecoPoints),
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: context.eco.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _entryRow(BuildContext context, int index, LeaderboardEntry entry) {
    return Row(
      children: [
        SizedBox(
          width: 24,
          child: Text(
            index < _medals.length ? _medals[index] : '${entry.rank}',
            style: const TextStyle(fontSize: 15),
          ),
        ),
        const SizedBox(width: EcoTokens.s8),
        CachedProfileImage(
          imageUrl: entry.profilePictureUrl,
          size: 28,
          fallbackInitial: entry.displayName,
        ),
        const SizedBox(width: EcoTokens.s8),
        Expanded(
          child: Text(
            entry.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 13,
              fontWeight:
                  entry.isCurrentUser ? FontWeight.w700 : FontWeight.w500,
              color: context.eco.textPrimary,
            ),
          ),
        ),
        Text(
          _formatPoints(entry.ecoPoints),
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.eco.textSecondary,
          ),
        ),
      ],
    );
  }

  /// The pre-redesign simple row card — used when the preview fetch fails
  /// so the leaderboard entry point never disappears.
  Widget _fallbackCard(BuildContext context) {
    return EcoCard(
      onTap: () => context.push('/leaderboard'),
      semanticLabel: 'Leaderboard. See where you rank globally.',
      child: ExcludeSemantics(
        child: Row(
          children: [
            IconTile(
              icon: Icons.emoji_events_rounded,
              color: context.eco.glow,
              size: 48,
              iconSize: 24,
            ),
            const SizedBox(width: EcoTokens.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Leaderboard',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: context.eco.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'See where you rank globally',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 13,
                      color: context.eco.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: context.eco.textSecondary),
          ],
        ),
      ),
    );
  }
}
