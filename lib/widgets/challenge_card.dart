import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/challenge_models.dart';
import 'package:ecohealth/widgets/countdown_timer.dart';

/// Compact horizontal scroll card with big bold points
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardWidth = width ?? MediaQuery.of(context).size.width * 0.75;

    return GestureDetector(
      onTap: onTap ?? onActionPressed,
      child: Container(
        width: cardWidth,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              challenge.type.gradientStart.withOpacity(isDark ? 0.3 : 0.2),
              challenge.type.gradientEnd.withOpacity(isDark ? 0.15 : 0.08),
            ],
          ),
          border: Border.all(
            color: challenge.isCompleted
                ? const Color(0xFF4CAF50)
                : challenge.type.gradientStart.withOpacity(0.3),
            width: challenge.isCompleted ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: challenge.type.gradientStart.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top: Category + Duration
                  Row(
                    children: [
                      // Category pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: challenge.type.gradientStart.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              challenge.type.emoji,
                              style: const TextStyle(fontSize: 14),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              challenge.type.displayName,
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: context.signUpTextHeader,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // Duration
                      Text(
                        '${challenge.duration} days',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // BIG POINTS - The Hero
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        isJoined
                            ? '${challenge.pointsEarned}'
                            : '${challenge.pointsAwarded}',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 52,
                          fontWeight: FontWeight.w800,
                          color: context.signUpTextHeader,
                          height: 1,
                        ),
                      ),
                      if (isJoined) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8, left: 4),
                          child: Text(
                            '/ ${challenge.pointsAwarded}',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 20,
                              fontWeight: FontWeight.w500,
                              color: context.dashboardEcoTipText,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          'pts',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: context.dashboardEcoTipText,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Challenge Name
                  Text(
                    challenge.name,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: context.signUpTextHeader,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const Spacer(),

                  // Bottom: Status/Countdown + Action
                  Row(
                    children: [
                      // Status
                      if (challenge.isCompleted)
                        _buildStatusChip(
                          context,
                          Icons.check_circle_rounded,
                          'Done',
                          const Color(0xFF4CAF50),
                        )
                      else if (showCountdown &&
                          challenge.isActive &&
                          challenge.endDate != null)
                        LiveCountdownBadge(endDate: challenge.endDate!)
                      else if (isJoined)
                        _buildProgressChip(context)
                      else
                        _buildDifficultyChip(context),

                      const Spacer(),

                      // Action Button
                      Container(
                        decoration: BoxDecoration(
                          color: isJoined
                              ? Colors.transparent
                              : context.startButtonChallengesPage,
                          borderRadius: BorderRadius.circular(12),
                          border: isJoined
                              ? Border.all(
                                  color: context.startButtonChallengesPage,
                                )
                              : null,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: isLoading ? null : (onActionPressed ?? onTap),
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              child: isLoading
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                      ),
                                    )
                                  : Text(
                                      actionLabel ??
                                          (isJoined
                                              ? 'View'
                                              : challenge.isCompleted
                                                  ? 'Results'
                                                  : 'Start'),
                                      style: TextStyle(
                                        fontFamily: 'Lexend',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: isJoined
                                            ? context.startButtonChallengesPage
                                            : Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(
    BuildContext context,
    IconData icon,
    String label,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressChip(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.startButtonChallengesPage.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 40,
            height: 4,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: challenge.progress / 100,
                backgroundColor:
                    context.startButtonChallengesPage.withOpacity(0.3),
                valueColor: AlwaysStoppedAnimation<Color>(
                  context.startButtonChallengesPage,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${challenge.progress.toInt()}%',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.startButtonChallengesPage,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDifficultyChip(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: challenge.difficulty.color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        challenge.difficulty.displayName,
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: challenge.difficulty.color,
        ),
      ),
    );
  }
}

/// Compact list item for "My Challenges" section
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isActive = challenge.isActive && !challenge.isCompleted;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withOpacity(0.05)
              : Colors.white.withOpacity(0.8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: challenge.isCompleted
                ? const Color(0xFF4CAF50).withOpacity(0.5)
                : isActive
                    ? challenge.type.gradientStart.withOpacity(0.4)
                    : (isDark
                        ? Colors.white.withOpacity(0.1)
                        : Colors.black.withOpacity(0.05)),
            width: challenge.isCompleted || isActive ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Type emoji
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: challenge.type.gradientStart.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    challenge.type.emoji,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
                const SizedBox(width: 14),

                // Name + Status
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        challenge.name,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: context.signUpTextHeader,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      // Active badge with timer or completed badge
                      if (challenge.isCompleted)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF4CAF50).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle,
                                size: 12,
                                color: Color(0xFF4CAF50),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Completed',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF4CAF50),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (isActive && challenge.endDate != null)
                        LiveCountdownBadge(endDate: challenge.endDate!),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                // Points
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${challenge.pointsEarned}',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: context.signUpTextHeader,
                      ),
                    ),
                    Text(
                      '/ ${challenge.pointsAwarded} pts',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 11,
                        color: context.dashboardEcoTipText,
                      ),
                    ),
                  ],
                ),

                const SizedBox(width: 8),

                // Arrow
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.dashboardEcoTipText,
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Progress bar
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: challenge.progress / 100,
                      minHeight: 6,
                      backgroundColor:
                          context.startButtonChallengesPage.withOpacity(0.15),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        challenge.isCompleted
                            ? const Color(0xFF4CAF50)
                            : context.startButtonChallengesPage,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${challenge.progress.toInt()}%',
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
    );
  }
}
