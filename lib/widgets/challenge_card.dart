import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/challenge_models.dart';

/// Clean, minimal challenge card for the explore grid
class CleanChallengeCard extends StatelessWidget {
  final Challenge challenge;
  final bool isJoined;
  final bool isLoading;
  final VoidCallback? onTap;

  const CleanChallengeCard({
    super.key,
    required this.challenge,
    this.isJoined = false,
    this.isLoading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.04)
              : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.06),
          ),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Stack(
          children: [
            // Subtle background accent
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: challenge.type.gradientStart.withValues(alpha: isDark ? 0.08 : 0.06),
                ),
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top row: Emoji + Difficulty indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: challenge.type.gradientStart.withValues(alpha: isDark ? 0.15 : 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          challenge.type.emoji,
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                      // Difficulty dot
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: challenge.difficulty.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: challenge.difficulty.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              challenge.difficulty.displayName,
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: challenge.difficulty.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Challenge name
                  Expanded(
                    child: Text(
                      challenge.name,
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.signUpTextHeader,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Bottom row: Points + Duration
                  Row(
                    children: [
                      // Points
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: context.startButtonChallengesPage.withValues(alpha: isDark ? 0.15 : 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.stars_rounded,
                              size: 14,
                              color: context.startButtonChallengesPage,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${challenge.pointsAwarded}',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: context.startButtonChallengesPage,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // Duration
                      Text(
                        '${challenge.duration}d',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Action button
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isJoined
                          ? Colors.transparent
                          : context.startButtonChallengesPage,
                      borderRadius: BorderRadius.circular(10),
                      border: isJoined
                          ? Border.all(
                              color: context.startButtonChallengesPage.withValues(alpha: 0.4),
                            )
                          : null,
                    ),
                    child: Center(
                      child: isLoading
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isJoined
                                      ? context.startButtonChallengesPage
                                      : Colors.white,
                                ),
                              ),
                            )
                          : Text(
                              isJoined ? 'Continue' : 'Join',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isJoined
                                    ? context.startButtonChallengesPage
                                    : Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal scrolling card for active challenges
class ActiveChallengeCard extends StatelessWidget {
  final Challenge challenge;
  final VoidCallback? onTap;

  const ActiveChallengeCard({
    super.key,
    required this.challenge,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = challenge.progress / 100;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap?.call();
      },
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              challenge.type.gradientStart.withValues(alpha: isDark ? 0.2 : 0.12),
              challenge.type.gradientEnd.withValues(alpha: isDark ? 0.08 : 0.04),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: challenge.type.gradientStart.withValues(alpha: isDark ? 0.3 : 0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: challenge.type.gradientStart.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    challenge.type.emoji,
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    challenge.name,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.signUpTextHeader,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: context.dashboardEcoTipText,
                ),
              ],
            ),

            const Spacer(),

            // Progress section
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${challenge.daysCompleted}',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: context.signUpTextHeader,
                            ),
                          ),
                          Text(
                            ' / ${challenge.duration} days',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 13,
                              color: context.dashboardEcoTipText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Progress bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : Colors.black.withValues(alpha: 0.06),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            challenge.type.gradientStart,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // Percentage circle
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: challenge.type.gradientStart.withValues(alpha: 0.15),
                  ),
                  child: Center(
                    child: Text(
                      '${challenge.progress.toInt()}%',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : challenge.type.gradientStart,
                      ),
                    ),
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

/// Legacy cards kept for backward compatibility
/// These can be removed once all usages are migrated

class ModernChallengeCard extends StatelessWidget {
  final Challenge challenge;
  final bool isJoined;
  final bool isLoading;
  final bool showCountdown;
  final VoidCallback? onTap;
  final VoidCallback? onActionPressed;
  final String? actionLabel;
  final double? width;

  const ModernChallengeCard({
    super.key,
    required this.challenge,
    this.isJoined = false,
    this.isLoading = false,
    this.showCountdown = false,
    this.onTap,
    this.onActionPressed,
    this.actionLabel,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    // Redirect to clean card
    return CleanChallengeCard(
      challenge: challenge,
      isJoined: isJoined,
      isLoading: isLoading,
      onTap: onTap ?? onActionPressed,
    );
  }
}

class GridChallengeCard extends StatelessWidget {
  final Challenge challenge;
  final bool isJoined;
  final bool isLoading;
  final VoidCallback? onTap;
  final VoidCallback? onActionPressed;

  const GridChallengeCard({
    super.key,
    required this.challenge,
    this.isJoined = false,
    this.isLoading = false,
    this.onTap,
    this.onActionPressed,
  });

  @override
  Widget build(BuildContext context) {
    // Redirect to clean card
    return CleanChallengeCard(
      challenge: challenge,
      isJoined: isJoined,
      isLoading: isLoading,
      onTap: onTap ?? onActionPressed,
    );
  }
}

class CompactChallengeItem extends StatelessWidget {
  final Challenge challenge;
  final VoidCallback? onTap;

  const CompactChallengeItem({
    super.key,
    required this.challenge,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Redirect to active card style
    return ActiveChallengeCard(
      challenge: challenge,
      onTap: onTap,
    );
  }
}
