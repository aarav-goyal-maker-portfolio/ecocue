import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/models/challenge_models.dart';
import 'package:ecohealth/widgets/activity_timeline.dart';
import 'package:ecohealth/widgets/check_in_button.dart';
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

class _ChallengeDetailsScreenState extends State<ChallengeDetailsScreen> {
  Challenge? _challenge;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeChallenge();
  }

  void _initializeChallenge() {
    // Handle both Challenge object and Map<String, dynamic>
    if (widget.challengeData is Challenge) {
      _challenge = widget.challengeData as Challenge;
    } else if (widget.challengeData is Map<String, dynamic>) {
      _challenge = Challenge.fromJson(widget.challengeData as Map<String, dynamic>);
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
          // Keep using the initial challenge data on error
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
    // Refresh challenge progress after check-in
    _loadChallengeProgress();
  }

  void _onChallengeCompleted() {
    // Show celebration dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.challengeCardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text(
              'Challenge Completed!',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Congratulations! You\'ve earned ${_challenge?.pointsAwarded ?? 0} points!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 16,
                color: context.dashboardEcoTipText,
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.startButtonChallengesPage,
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'Awesome!',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: _buildAppBar(context),
      body: RefreshIndicator(
        onRefresh: _loadChallengeProgress,
        color: context.startButtonChallengesPage,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Challenge Header with Type Badge
              Row(
                children: [
                  Expanded(
                    child: Text(
                      challenge.name,
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: context.signUpTextHeader,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  DifficultyBadge(difficulty: challenge.difficulty),
                ],
              ),
              const SizedBox(height: 12),

              // Challenge Description
              Text(
                challenge.description,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  color: context.dashboardEcoTipText,
                ),
              ),
              const SizedBox(height: 20),

              // Countdown Timer
              if (challenge.isActive && challenge.endDate != null)
                FullCountdownTimer(endDate: challenge.endDate!),

              if (challenge.isCompleted)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF4CAF50).withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle, color: Color(0xFF4CAF50)),
                      const SizedBox(width: 12),
                      Text(
                        'Challenge Completed!',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: context.signUpTextHeader,
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 24),

              // Progress Section
              _buildProgressSection(context, challenge),

              const SizedBox(height: 24),

              // Activity Log Section
              if (activityLog.isNotEmpty) ...[
                Text(
                  'Activity Log',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: context.signUpTextHeader,
                  ),
                ),
                const SizedBox(height: 12),
                ActivityTimeline(
                  entries: activityLog,
                  onCheckInToday: challenge.canCheckInToday
                      ? _onCheckInSuccess
                      : null,
                ),
                const SizedBox(height: 24),
              ],

              // Check-in Button
              if (challenge.isActive && !challenge.isCompleted)
                CheckInButton(
                  challengeId: challenge.id,
                  canCheckIn: challenge.canCheckInToday,
                  onSuccess: _onCheckInSuccess,
                  onChallengeCompleted: _onChallengeCompleted,
                ),

              const SizedBox(height: 32),

              // Wellness Score Section
              _buildWellnessScoreSection(context, challenge),

              const SizedBox(height: 32),

              // Leave Challenge Button
              if (!challenge.isCompleted)
                Center(
                  child: SizedBox(
                    width: MediaQuery.of(context).size.width * 0.6,
                    child: OutlinedButton(
                      onPressed: _handleLeaveChallenge,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.postLikedColor,
                        side: const BorderSide(color: AppColors.postLikedColor),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Leave Challenge',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 40),
            ],
          ),
        ),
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
        // EcoPoints widget - shows animation when check-in awards points
        Padding(
          padding: EdgeInsets.only(right: 16),
          child: AnimatedEcoPointsWidget(showFloatingPoints: true),
        ),
      ],
    );
  }

  Widget _buildProgressSection(BuildContext context, Challenge challenge) {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progress',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.signUpTextHeader,
                ),
              ),
              Text(
                '${challenge.progress.toInt()}%',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: context.startButtonChallengesPage,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: challenge.progress / 100,
              minHeight: 12,
              backgroundColor: context.startButtonChallengesPage.withOpacity(0.15),
              valueColor: AlwaysStoppedAnimation<Color>(
                context.startButtonChallengesPage,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                context,
                Icons.calendar_today,
                '${challenge.daysCompleted}/${challenge.duration}',
                'Days',
              ),
              _buildStatItem(
                context,
                Icons.local_fire_department,
                '${challenge.currentStreak}',
                'Streak',
                color: const Color(0xFFFF9800),
              ),
              _buildStatItem(
                context,
                Icons.emoji_events,
                '${challenge.pointsEarned}',
                'Points',
                color: const Color(0xFFFFD700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    IconData icon,
    String value,
    String label, {
    Color? color,
  }) {
    final statColor = color ?? context.startButtonChallengesPage;
    return Column(
      children: [
        Icon(icon, size: 24, color: statColor),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: context.signUpTextHeader,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 12,
            color: context.dashboardEcoTipText,
          ),
        ),
      ],
    );
  }

  Widget _buildWellnessScoreSection(BuildContext context, Challenge challenge) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            challenge.type.gradientStart.withOpacity(0.15),
            challenge.type.gradientEnd.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: challenge.type.gradientStart.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Text(
            'Wellness Score',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: context.dashboardEcoTipText,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${challenge.pointsEarned}',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: context.signUpTextHeader,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  ' / ${challenge.pointsAwarded}',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: context.dashboardEcoTipText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Points from this challenge',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.dashboardEcoTipText,
            ),
          ),
        ],
      ),
    );
  }

}
