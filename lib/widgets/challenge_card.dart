import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
              challenge.type.gradientStart.withValues(alpha: isDark ? 0.3 : 0.2),
              challenge.type.gradientEnd.withValues(alpha: isDark ? 0.15 : 0.08),
            ],
          ),
          border: Border.all(
            color: challenge.isCompleted
                ? const Color(0xFF4CAF50)
                : challenge.type.gradientStart.withValues(alpha: 0.3),
            width: challenge.isCompleted ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: challenge.type.gradientStart.withValues(alpha: 0.2),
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
                          color: challenge.type.gradientStart.withValues(alpha: 0.2),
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

                  const SizedBox(height: 8),

                  // Challenge Name
                  Text(
                    challenge.name,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.signUpTextHeader,
                      height: 1.3,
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
        color: color.withValues(alpha: 0.15),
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
        color: context.startButtonChallengesPage.withValues(alpha: 0.15),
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
                    context.startButtonChallengesPage.withValues(alpha: 0.3),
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
        color: challenge.difficulty.color.withValues(alpha: 0.15),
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

/// Grid card variant with enhanced glassmorphic + neumorphic styling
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap ?? onActionPressed,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              challenge.type.gradientStart.withValues(alpha: isDark ? 0.25 : 0.15),
              challenge.type.gradientEnd.withValues(alpha: isDark ? 0.10 : 0.05),
            ],
          ),
          border: Border.all(
            color: challenge.isCompleted
                ? const Color(0xFF4CAF50)
                : challenge.type.gradientStart.withValues(alpha: isDark ? 0.4 : 0.3),
            width: challenge.isCompleted ? 2 : 1.5,
          ),
          boxShadow: [
            // Neumorphic outer shadow
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.12),
              blurRadius: 16,
              offset: const Offset(6, 6),
            ),
            // Neumorphic inner highlight
            BoxShadow(
              color: Colors.white.withValues(alpha: isDark ? 0.03 : 0.7),
              blurRadius: 16,
              offset: const Offset(-4, -4),
            ),
            // Category-colored glow
            BoxShadow(
              color: challenge.type.gradientStart.withValues(alpha: 0.15),
              blurRadius: 20,
              spreadRadius: -2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Stack(
              children: [
                // Background emoji (large, subtle)
                Positioned(
                  right: -20,
                  bottom: -10,
                  child: Text(
                    challenge.type.emoji,
                    style: TextStyle(
                      fontSize: 80,
                      color: Colors.white.withValues(alpha: isDark ? 0.03 : 0.08),
                    ),
                  ),
                ),
                // Content
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row: Category + Difficulty
                      Row(
                        children: [
                          // Category pill
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: challenge.type.gradientStart
                                  .withValues(alpha: isDark ? 0.3 : 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              challenge.type.emoji,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          const Spacer(),
                          // Difficulty dot
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: challenge.difficulty.color,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      challenge.difficulty.color.withValues(alpha: 0.4),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Points display (hero element)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            isJoined
                                ? '${challenge.pointsEarned}'
                                : '${challenge.pointsAwarded}',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              color: context.signUpTextHeader,
                              height: 1,
                            ),
                          ),
                          if (isJoined)
                            Padding(
                              padding: const EdgeInsets.only(left: 2, bottom: 4),
                              child: Text(
                                '/${challenge.pointsAwarded}',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: context.dashboardEcoTipText,
                                ),
                              ),
                            ),
                          const SizedBox(width: 4),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Text(
                              'pts',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 12,
                                color: context.dashboardEcoTipText,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Challenge name
                      Text(
                        challenge.name,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.signUpTextHeader,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),

                      const Spacer(),

                      // Bottom row: Duration/Status + Action
                      Row(
                        children: [
                          // Duration or status
                          if (challenge.isCompleted)
                            _buildStatusBadge(
                              context,
                              Icons.check_circle_rounded,
                              'Done',
                              const Color(0xFF4CAF50),
                              isDark,
                            )
                          else if (isJoined)
                            _buildProgressBadge(context, isDark)
                          else
                            Text(
                              '${challenge.duration}d',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: context.dashboardEcoTipText,
                              ),
                            ),
                          const Spacer(),
                          // Action button
                          _buildActionButton(context, isDark),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(
    BuildContext context,
    IconData icon,
    String label,
    Color color,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBadge(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: context.startButtonChallengesPage.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '${challenge.progress.toInt()}%',
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: context.startButtonChallengesPage,
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, bool isDark) {
    final isStartButton = !isJoined && !challenge.isCompleted;

    return Container(
      decoration: BoxDecoration(
        color: isStartButton
            ? context.startButtonChallengesPage
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: isStartButton
            ? null
            : Border.all(
                color: context.startButtonChallengesPage.withValues(alpha: 0.5),
              ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : (onActionPressed ?? onTap),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: isLoading
                ? SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isStartButton
                            ? Colors.white
                            : context.startButtonChallengesPage,
                      ),
                    ),
                  )
                : Text(
                    isJoined
                        ? 'View'
                        : challenge.isCompleted
                            ? 'Done'
                            : 'Start',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isStartButton
                          ? Colors.white
                          : context.startButtonChallengesPage,
                    ),
                  ),
          ),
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
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: challenge.isCompleted
                ? const Color(0xFF4CAF50).withValues(alpha: 0.5)
                : isActive
                    ? challenge.type.gradientStart.withValues(alpha: 0.4)
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.black.withValues(alpha: 0.05)),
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
                    color: challenge.type.gradientStart.withValues(alpha: 0.15),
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
                            color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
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
                          context.startButtonChallengesPage.withValues(alpha: 0.15),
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

/// Horizontal scrolling card for active challenges (used in new layout)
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

/// Clean, professional challenge card with solid gradients
/// Used for the redesigned challenges page
class CleanChallengeCard extends StatelessWidget {
  final Challenge challenge;
  final bool isJoined;
  final bool isLoading;
  final VoidCallback? onTap;
  final VoidCallback? onActionPressed;
  final double? width;
  final double? height;

  const CleanChallengeCard({
    super.key,
    required this.challenge,
    this.isJoined = false,
    this.isLoading = false,
    this.onTap,
    this.onActionPressed,
    this.width,
    this.height,
  });

  IconData _getCategoryIcon(ChallengeType type) {
    return switch (type) {
      ChallengeType.electricity => Icons.bolt_rounded,
      ChallengeType.digital => Icons.phone_iphone_rounded,
      ChallengeType.transport => Icons.directions_bike_rounded,
      ChallengeType.diet => Icons.restaurant_rounded,
      ChallengeType.lifestyle => Icons.eco_rounded,
    };
  }

  // Darken a color by blending with black
  Color _darkenColor(Color color, [double amount = 0.15]) {
    return Color.lerp(color, Colors.black, amount) ?? color;
  }

  @override
  Widget build(BuildContext context) {
    // Darken the gradient colors for a more muted, professional look
    final startColor = _darkenColor(challenge.type.gradientStart, 0.1);
    final endColor = _darkenColor(challenge.type.gradientEnd, 0.2);

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        (onTap ?? onActionPressed)?.call();
      },
      child: Container(
        width: width,
        height: height ?? 200,
        margin: width != null ? const EdgeInsets.only(right: 16) : null,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [startColor, endColor],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.15),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: endColor.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
            child: Stack(
              children: [
                // Decorative category icon (right side, subtle)
                Positioned(
                  right: -15,
                  bottom: -10,
                  child: Icon(
                    _getCategoryIcon(challenge.type),
                    size: 120,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                // Content
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        challenge.name,
                        style: const TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      // Duration
                      Text(
                        '${challenge.duration} days',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const Spacer(),
                      // Points OR Progress
                      if (isJoined)
                        _buildProgress(context)
                      else
                        _buildPoints(),
                      const SizedBox(height: 14),
                      // Details button
                      _buildDetailsButton(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPoints() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          '${challenge.pointsAwarded}',
          style: const TextStyle(
            fontFamily: 'Lexend',
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          'pts',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildProgress(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${challenge.progress.toInt()}%',
              style: const TextStyle(
                fontFamily: 'Lexend',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              '${challenge.daysCompleted}/${challenge.duration} days',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: challenge.progress / 100,
            minHeight: 6,
            backgroundColor: Colors.white.withValues(alpha: 0.3),
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsButton(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : (onActionPressed ?? onTap),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: isLoading
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    context.startButtonChallengesPage,
                  ),
                ),
              )
            : Text(
                'DETAILS',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.startButtonChallengesPage,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }
}
