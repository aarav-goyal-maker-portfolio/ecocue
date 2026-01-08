import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/models/challenge_models.dart';
import 'package:ecohealth/widgets/activity_timeline.dart';
import 'package:ecohealth/widgets/check_in_button.dart';
import 'package:ecohealth/widgets/challenges/celebration_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class ChallengeDetailsScreen extends StatefulWidget {
  final dynamic challengeData;

  const ChallengeDetailsScreen({super.key, required this.challengeData});

  @override
  State<ChallengeDetailsScreen> createState() => _ChallengeDetailsScreenState();
}

class _ChallengeDetailsScreenState extends State<ChallengeDetailsScreen>
    with SingleTickerProviderStateMixin {
  Challenge? _challenge;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeChallenge();
  }

  void _initializeChallenge() {
    if (widget.challengeData is Challenge) {
      _challenge = widget.challengeData as Challenge;
    } else if (widget.challengeData is Map<String, dynamic>) {
      _challenge =
          Challenge.fromJson(widget.challengeData as Map<String, dynamic>);
    }

    if (_challenge != null) {
      _loadChallengeProgress();
    } else {
      setState(() {
        _isLoading = false;
        _error = 'Invalid challenge data';
      });
    }
  }

  Future<void> _loadChallengeProgress() async {
    if (_challenge == null) return;

    try {
      final progress = await context
          .read<ChallengeProvider>()
          .getChallengeProgress(_challenge!.id);

      if (mounted) {
        setState(() {
          if (progress != null) {
            _challenge = progress.challenge;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleLeaveChallenge() async {
    if (_challenge == null) return;

    HapticFeedback.mediumImpact();
    final provider = context.read<ChallengeProvider>();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _LeaveConfirmationSheet(challenge: _challenge!),
    );

    if (confirmed != true) return;

    final success = await provider.leaveChallenge(_challenge!.id);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Left challenge',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: context.dashboardEcoTipText,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
        context.pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Failed to leave challenge',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  void _onCheckInSuccess() {
    HapticFeedback.mediumImpact();
    _loadChallengeProgress();
  }

  void _onChallengeCompleted() {
    CelebrationOverlay.show(
      context,
      type: CelebrationType.challengeComplete,
      challengeName: _challenge?.name,
      pointsEarned: _challenge?.pointsAwarded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: context.dashboardBackground,
        body: Center(
          child: CircularProgressIndicator(color: context.signUpTextHeader),
        ),
      );
    }

    if (_error != null || _challenge == null) {
      return Scaffold(
        backgroundColor: context.dashboardBackground,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: context.signUpTextHeader),
            onPressed: () => context.pop(),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 48,
                color: context.dashboardEcoTipText,
              ),
              const SizedBox(height: 16),
              Text(
                _error ?? 'Error loading challenge',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: context.dashboardEcoTipText,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final challenge = _challenge!;
    final activityLog = challenge.generateActivityLog();
    final progressPercent = challenge.progress / 100;

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Clean App Bar
          SliverAppBar(
            pinned: true,
            backgroundColor: context.dashboardBackground,
            elevation: 0,
            leading: GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                context.pop();
              },
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.arrow_back,
                  color: context.signUpTextHeader,
                  size: 20,
                ),
              ),
            ),
            actions: [
              if (!challenge.isCompleted)
                GestureDetector(
                  onTap: _handleLeaveChallenge,
                  child: Container(
                    margin: const EdgeInsets.all(8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.postLikedColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Leave',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.postLikedColor,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // Header Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: challenge.type.gradientStart.withValues(alpha: isDark ? 0.15 : 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          challenge.type.emoji,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          challenge.type.displayName,
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : challenge.type.gradientStart,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Challenge name
                  Text(
                    challenge.name,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: context.signUpTextHeader,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Meta row
                  Row(
                    children: [
                      _buildMetaChip(
                        context,
                        Icons.calendar_today_outlined,
                        '${challenge.duration} days',
                        isDark,
                      ),
                      const SizedBox(width: 10),
                      _buildMetaChip(
                        context,
                        Icons.stars_rounded,
                        '${challenge.pointsAwarded} pts',
                        isDark,
                        color: context.startButtonChallengesPage,
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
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
                            const SizedBox(width: 6),
                            Text(
                              challenge.difficulty.displayName,
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: challenge.difficulty.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Progress Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: _buildProgressCard(context, challenge, progressPercent, isDark),
            ),
          ),

          // Check-in Button
          if (challenge.isActive && !challenge.isCompleted)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: CheckInButton(
                  challengeId: challenge.id,
                  canCheckIn: challenge.canCheckInToday,
                  onSuccess: _onCheckInSuccess,
                  onChallengeCompleted: _onChallengeCompleted,
                ),
              ),
            ),

          // Completed Banner
          if (challenge.isCompleted)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: _buildCompletedBanner(context, isDark),
              ),
            ),

          // Activity Timeline
          if (activityLog.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Activity',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: context.signUpTextHeader,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : Colors.black.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${challenge.daysCompleted}/${challenge.duration}',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.dashboardEcoTipText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ActivityTimeline(
                      entries: activityLog,
                      onCheckInToday:
                          challenge.canCheckInToday ? _onCheckInSuccess : null,
                    ),
                  ],
                ),
              ),
            ),

          // Description Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: _buildDescriptionSection(context, challenge, isDark),
            ),
          ),

          // Bottom padding
          const SliverToBoxAdapter(
            child: SizedBox(height: 100),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaChip(
    BuildContext context,
    IconData icon,
    String label,
    bool isDark, {
    Color? color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: color ?? context.dashboardEcoTipText,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color ?? context.dashboardEcoTipText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCard(
    BuildContext context,
    Challenge challenge,
    double progressPercent,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            challenge.type.gradientStart.withValues(alpha: isDark ? 0.15 : 0.08),
            challenge.type.gradientEnd.withValues(alpha: isDark ? 0.08 : 0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: challenge.type.gradientStart.withValues(alpha: isDark ? 0.2 : 0.12),
        ),
      ),
      child: Column(
        children: [
          // Stats row
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  context,
                  challenge.daysCompleted.toString(),
                  'Days',
                  Icons.calendar_today_rounded,
                  challenge.type.gradientStart,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: context.dashboardEcoTipText.withValues(alpha: 0.15),
              ),
              Expanded(
                child: _buildStatItem(
                  context,
                  challenge.currentStreak.toString(),
                  'Streak',
                  Icons.local_fire_department_rounded,
                  const Color(0xFFFF9800),
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: context.dashboardEcoTipText.withValues(alpha: 0.15),
              ),
              Expanded(
                child: _buildStatItem(
                  context,
                  challenge.pointsEarned.toString(),
                  'Points',
                  Icons.stars_rounded,
                  const Color(0xFFFFD700),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Progress bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Progress',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: context.dashboardEcoTipText,
                    ),
                  ),
                  Text(
                    '${challenge.progress.toInt()}%',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: context.signUpTextHeader,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progressPercent,
                  minHeight: 10,
                  backgroundColor: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.black.withValues(alpha: 0.06),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    challenge.type.gradientStart,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Milestone markers
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [25, 50, 75, 100].map((milestone) {
                  final reached = challenge.progress >= milestone;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: reached
                          ? challenge.type.gradientStart.withValues(alpha: 0.15)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '$milestone%',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: reached
                            ? (isDark ? Colors.white : challenge.type.gradientStart)
                            : context.dashboardEcoTipText.withValues(alpha: 0.5),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String value,
    String label,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: context.signUpTextHeader,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 11,
            color: context.dashboardEcoTipText,
          ),
        ),
      ],
    );
  }

  Widget _buildCompletedBanner(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF4CAF50).withValues(alpha: isDark ? 0.15 : 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF4CAF50).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Color(0xFF4CAF50),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Challenge Complete!',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.signUpTextHeader,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Great job on completing this challenge',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 12,
                    color: context.dashboardEcoTipText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection(
    BuildContext context,
    Challenge challenge,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.black.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 16,
                color: context.dashboardEcoTipText,
              ),
              const SizedBox(width: 8),
              Text(
                'About',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.signUpTextHeader,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            challenge.description,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.dashboardEcoTipText,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet for leave confirmation
class _LeaveConfirmationSheet extends StatelessWidget {
  final Challenge challenge;

  const _LeaveConfirmationSheet({required this.challenge});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.dashboardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: context.dashboardEcoTipText.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Icon
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.postLikedColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.exit_to_app_rounded,
              color: AppColors.postLikedColor,
              size: 32,
            ),
          ),
          const SizedBox(height: 20),

          // Title
          Text(
            'Leave Challenge?',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: context.signUpTextHeader,
            ),
          ),
          const SizedBox(height: 8),

          // Description
          Text(
            'Your progress will be lost and you\'ll need to start over if you rejoin.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.dashboardEcoTipText,
            ),
          ),
          const SizedBox(height: 24),

          // Buttons
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context, false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.black.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context, true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.postLikedColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text(
                        'Leave',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Bottom safe area
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }
}
