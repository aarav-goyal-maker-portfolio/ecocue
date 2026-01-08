import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/models/challenge_models.dart';
import 'package:ecohealth/widgets/activity_timeline.dart';
import 'package:ecohealth/widgets/check_in_button.dart';
import 'package:ecohealth/widgets/challenges/circular_progress_ring.dart';
import 'package:ecohealth/widgets/challenges/animated_stat_counter.dart';
import 'package:ecohealth/widgets/challenges/milestone_markers.dart';
import 'package:ecohealth/widgets/challenges/celebration_overlay.dart';
import 'package:ecohealth/widgets/countdown_timer.dart';
import 'package:ecohealth/widgets/difficulty_badge.dart';
import 'package:ecohealth/widgets/points_widget.dart';
import 'package:flutter/material.dart';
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

    final provider = context.read<ChallengeProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.challengeCardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Leave Challenge?',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontWeight: FontWeight.bold,
            color: context.signUpTextHeader,
          ),
        ),
        content: Text(
          'Are you sure you want to leave this challenge? Your progress will be lost.',
          style: TextStyle(
            fontFamily: 'Lexend',
            color: context.dashboardEcoTipText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.dashboardEcoTipText,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.postLikedColor,
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'Leave',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final success = await provider.leaveChallenge(_challenge!.id);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Successfully left challenge'),
            backgroundColor: Colors.green,
          ),
        );
        context.pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to leave challenge'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _onCheckInSuccess() {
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
        appBar: _buildAppBar(context),
        body: Center(
          child: CircularProgressIndicator(color: context.signUpTextHeader),
        ),
      );
    }

    if (_error != null || _challenge == null) {
      return Scaffold(
        backgroundColor: context.dashboardBackground,
        appBar: _buildAppBar(context),
        body: Center(
          child: Text(
            _error ?? 'Error loading challenge',
            style: TextStyle(
              fontFamily: 'Lexend',
              color: context.dashboardEcoTipText,
            ),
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
          // Hero Header with gradient
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: context.dashboardBackground,
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_back,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              onPressed: () => context.pop(),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const AnimatedEcoPointsWidget(showFloatingPoints: true),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _buildHeroSection(context, challenge, isDark),
            ),
          ),

          // Stats Row
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: _buildStatsRow(context, challenge),
            ),
          ),

          // Milestone Progress
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Progress',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: context.signUpTextHeader,
                    ),
                  ),
                  const SizedBox(height: 16),
                  MilestoneMarkers(
                    progress: progressPercent,
                    milestones: const [0.25, 0.5, 0.75, 1.0],
                    labels: const ['25%', '50%', '75%', '100%'],
                    activeColor: challenge.type.gradientStart,
                  ),
                ],
              ),
            ),
          ),

          // Countdown Timer (if active)
          if (challenge.isActive && challenge.endDate != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: _buildCountdownSection(context, challenge),
              ),
            ),

          // Completed Banner (if completed)
          if (challenge.isCompleted)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: _buildCompletedBanner(context),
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
                          'Your Journey',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: context.signUpTextHeader,
                          ),
                        ),
                        Text(
                          '${challenge.daysCompleted}/${challenge.duration} days',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 14,
                            color: context.dashboardEcoTipText,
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

          // Check-in Button
          if (challenge.isActive && !challenge.isCompleted)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: CheckInButton(
                  challengeId: challenge.id,
                  canCheckIn: challenge.canCheckInToday,
                  onSuccess: _onCheckInSuccess,
                  onChallengeCompleted: _onChallengeCompleted,
                ),
              ),
            ),

          // Challenge Description
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: _buildDescriptionSection(context, challenge),
            ),
          ),

          // Points Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: _buildPointsSection(context, challenge, isDark),
            ),
          ),

          // Leave Challenge Button
          if (!challenge.isCompleted)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
                child: Center(
                  child: TextButton.icon(
                    onPressed: _handleLeaveChallenge,
                    icon: const Icon(
                      Icons.exit_to_app,
                      size: 18,
                      color: AppColors.postLikedColor,
                    ),
                    label: const Text(
                      'Leave Challenge',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.postLikedColor,
                      ),
                    ),
                  ),
                ),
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

  Widget _buildHeroSection(
      BuildContext context, Challenge challenge, bool isDark) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Gradient background
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                challenge.type.gradientStart,
                challenge.type.gradientEnd,
              ],
            ),
          ),
        ),

        // Pattern overlay
        Positioned.fill(
          child: Opacity(
            opacity: 0.1,
            child: CustomPaint(
              painter: _PatternPainter(),
            ),
          ),
        ),

        // Content
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Left side - Challenge info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Category badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              challenge.type.emoji,
                              style: const TextStyle(fontSize: 16),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              challenge.type.displayName,
                              style: const TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Challenge name
                      Text(
                        challenge.name,
                        style: const TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          height: 1.2,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),

                      // Badges row
                      Row(
                        children: [
                          DifficultyBadge(
                            difficulty: challenge.difficulty,
                            compact: true,
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.calendar_today,
                                  size: 12,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${challenge.duration} days',
                                  style: const TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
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

                // Right side - Progress ring
                const SizedBox(width: 16),
                CircularProgressRing(
                  progress: challenge.progress / 100,
                  size: 100,
                  color: Colors.white,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  strokeWidth: 8,
                  showGlow: false,
                  center: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${challenge.progress.toInt()}',
                        style: const TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Text(
                        '%',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow(BuildContext context, Challenge challenge) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.challengeCardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          AnimatedStatCounter(
            value: challenge.daysCompleted,
            label: 'Days',
            icon: Icons.calendar_today,
            color: context.startButtonChallengesPage,
            suffix: '/${challenge.duration}',
            size: StatCounterSize.medium,
          ),
          Container(
            width: 1,
            height: 50,
            color: context.dashboardEcoTipText.withOpacity(0.2),
          ),
          AnimatedStatCounter(
            value: challenge.currentStreak,
            label: 'Streak',
            icon: Icons.local_fire_department,
            color: const Color(0xFFFF9800),
            size: StatCounterSize.medium,
          ),
          Container(
            width: 1,
            height: 50,
            color: context.dashboardEcoTipText.withOpacity(0.2),
          ),
          AnimatedStatCounter(
            value: challenge.pointsEarned,
            label: 'Points',
            icon: Icons.stars_rounded,
            color: const Color(0xFFFFD700),
            size: StatCounterSize.medium,
          ),
        ],
      ),
    );
  }

  Widget _buildCountdownSection(BuildContext context, Challenge challenge) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.challengeCardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: challenge.type.gradientStart.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.timer_outlined,
                color: challenge.type.gradientStart,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Time Remaining',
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
          FullCountdownTimer(endDate: challenge.endDate!),
        ],
      ),
    );
  }

  Widget _buildCompletedBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF4CAF50).withOpacity(0.15),
            const Color(0xFF8BC34A).withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF4CAF50).withOpacity(0.3),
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
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Challenge Completed!',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.signUpTextHeader,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Congratulations on your achievement!',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 13,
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

  Widget _buildDescriptionSection(BuildContext context, Challenge challenge) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.challengeCardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: context.dashboardEcoTipText,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'About This Challenge',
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

  Widget _buildPointsSection(
      BuildContext context, Challenge challenge, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            challenge.type.gradientStart.withOpacity(isDark ? 0.2 : 0.1),
            challenge.type.gradientEnd.withOpacity(isDark ? 0.1 : 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: challenge.type.gradientStart.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD700).withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.emoji_events,
              color: Color(0xFFFFD700),
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Points Earned',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 12,
                    color: context.dashboardEcoTipText,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${challenge.pointsEarned}',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: context.signUpTextHeader,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5, left: 4),
                      child: Text(
                        '/ ${challenge.pointsAwarded} pts',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 16,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: context.dashboardBackground,
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: context.signUpTextHeader),
        onPressed: () => context.pop(),
      ),
      title: _challenge != null
          ? Text(
              _challenge!.type.emoji,
              style: const TextStyle(fontSize: 24),
            )
          : null,
      centerTitle: true,
      actions: const [
        Padding(
          padding: EdgeInsets.only(right: 16),
          child: AnimatedEcoPointsWidget(showFloatingPoints: true),
        ),
      ],
    );
  }
}

/// Custom painter for background pattern
class _PatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    const spacing = 30.0;
    for (var i = 0.0; i < size.width + size.height; i += spacing) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(0, i),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
