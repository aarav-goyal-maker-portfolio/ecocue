import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/models/challenge_models.dart';
import 'package:ecohealth/services/challenge_service.dart';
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

class _ChallengeDetailsScreenState extends State<ChallengeDetailsScreen> {
  Challenge? _challenge;
  VerificationStatus? _verificationStatus;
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
      // Fetch progress and verification status in parallel
      final results = await Future.wait([
        context.read<ChallengeProvider>().getChallengeProgress(_challenge!.id),
        ChallengeService.getVerificationStatus(_challenge!.id),
      ]);

      final progress = results[0] as ChallengeProgress?;
      final verificationStatus = results[1] as VerificationStatus?;

      if (mounted) {
        setState(() {
          if (progress != null) {
            _challenge = progress.challenge;
          }
          _verificationStatus = verificationStatus;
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

  /// Determine the verification type for the check-in button
  VerificationType _getVerificationType() {
    // Use verification status from API if available
    if (_verificationStatus != null) {
      if (_verificationStatus!.isPhotoProof) {
        return VerificationType.photoProof;
      } else if (_verificationStatus!.isDailyLog) {
        return VerificationType.dailyLog;
      }
      return VerificationType.selfAttestation;
    }

    // Fallback: determine based on challenge type
    final challengeType = _challenge?.type.name.toLowerCase() ?? 'lifestyle';
    switch (challengeType) {
      case 'diet':
      case 'lifestyle':
        return VerificationType.photoProof;
      case 'electricity':
        return VerificationType.dailyLog;
      case 'transport':
      case 'digital':
      default:
        return VerificationType.selfAttestation;
    }
  }

  /// Build the check-in section with the appropriate verification type
  Widget _buildCheckInSection(Challenge challenge) {
    final verificationType = _getVerificationType();
    final canCheckIn = _verificationStatus?.canCheckIn ?? challenge.canCheckInToday;

    return VerificationCheckInButton(
      challengeId: challenge.id,
      canCheckIn: canCheckIn,
      verificationType: verificationType,
      challengeType: challenge.type.name,
      currentStreak: _verificationStatus?.currentStreak ?? challenge.currentStreak,
      streakMultiplier: _verificationStatus?.streakMultiplier ?? 1.0,
      onSuccess: _onCheckInSuccess,
      onChallengeCompleted: _onChallengeCompleted,
      onNavigateToDailyLog: () {
        // Navigate to daily log screen
        context.push('/daily-log');
      },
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
          // Hero Header with gradient
          SliverToBoxAdapter(
            child: _buildHeroHeader(context, challenge, isDark),
          ),

          // Quick Stats Cards
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: _buildQuickStats(context, challenge, isDark),
            ),
          ),

          // Progress Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: _buildProgressSection(context, challenge, progressPercent, isDark),
            ),
          ),

          // Check-in Button (verification-aware)
          if (challenge.isActive && !challenge.isCompleted)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: _buildCheckInSection(challenge),
              ),
            ),

          // Completed Banner
          if (challenge.isCompleted)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: _buildCompletedBanner(context, challenge, isDark),
              ),
            ),

          // Activity Calendar Grid
          if (activityLog.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: _buildActivityCalendar(context, challenge, activityLog, isDark),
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

  Widget _buildHeroHeader(BuildContext context, Challenge challenge, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            challenge.type.gradientStart.withValues(alpha: isDark ? 0.25 : 0.15),
            challenge.type.gradientEnd.withValues(alpha: isDark ? 0.15 : 0.08),
            context.dashboardBackground,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context.pop();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.1)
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
                  const Spacer(),
                  if (!challenge.isCompleted)
                    GestureDetector(
                      onTap: _handleLeaveChallenge,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.postLikedColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.logout_rounded,
                              size: 16,
                              color: AppColors.postLikedColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Leave',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.postLikedColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),

              // Big emoji with glow effect
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        challenge.type.gradientStart.withValues(alpha: 0.2),
                        challenge.type.gradientEnd.withValues(alpha: 0.1),
                      ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: challenge.type.gradientStart.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      challenge.type.emoji,
                      style: const TextStyle(fontSize: 40),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Challenge name
              Center(
                child: Text(
                  challenge.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: context.signUpTextHeader,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Meta pills
              Center(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _buildPill(
                      context,
                      challenge.type.displayName,
                      challenge.type.gradientStart,
                      isDark,
                    ),
                    _buildPill(
                      context,
                      '${challenge.duration} days',
                      context.dashboardEcoTipText,
                      isDark,
                      icon: Icons.calendar_today_rounded,
                    ),
                    _buildPill(
                      context,
                      challenge.difficulty.displayName,
                      challenge.difficulty.color,
                      isDark,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPill(BuildContext context, String label, Color color, bool isDark, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats(BuildContext context, Challenge challenge, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            context,
            '${challenge.pointsEarned}',
            '/ ${challenge.pointsAwarded} pts',
            Icons.stars_rounded,
            const Color(0xFFFFD700),
            isDark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            context,
            '${challenge.currentStreak}',
            'day streak',
            Icons.local_fire_department_rounded,
            const Color(0xFFFF9800),
            isDark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            context,
            '${challenge.daysCompleted}',
            '/ ${challenge.duration} days',
            Icons.check_circle_rounded,
            const Color(0xFF4CAF50),
            isDark,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String value,
    String label,
    IconData icon,
    Color color,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.05),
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
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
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
              fontSize: 10,
              color: context.dashboardEcoTipText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSection(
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
            challenge.type.gradientStart.withValues(alpha: isDark ? 0.12 : 0.06),
            challenge.type.gradientEnd.withValues(alpha: isDark ? 0.06 : 0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: challenge.type.gradientStart.withValues(alpha: 0.15),
        ),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: challenge.type.gradientStart.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${challenge.progress.toInt()}%',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : challenge.type.gradientStart,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Custom progress bar
          Stack(
            children: [
              // Background
              Container(
                height: 12,
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.black.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              // Progress
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                height: 12,
                width: MediaQuery.of(context).size.width * 0.85 * progressPercent,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      challenge.type.gradientStart,
                      challenge.type.gradientEnd,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: [
                    BoxShadow(
                      color: challenge.type.gradientStart.withValues(alpha: 0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Milestone markers
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [0, 25, 50, 75, 100].map((milestone) {
              final reached = challenge.progress >= milestone;
              final isCurrent = milestone <= challenge.progress &&
                  (milestone + 25 > challenge.progress || milestone == 100);

              return Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: isCurrent ? 28 : 24,
                    height: isCurrent ? 28 : 24,
                    decoration: BoxDecoration(
                      gradient: reached
                          ? LinearGradient(
                              colors: [
                                challenge.type.gradientStart,
                                challenge.type.gradientEnd,
                              ],
                            )
                          : null,
                      color: reached ? null : (isDark
                          ? Colors.white.withValues(alpha: 0.1)
                          : Colors.black.withValues(alpha: 0.06)),
                      shape: BoxShape.circle,
                      boxShadow: isCurrent
                          ? [
                              BoxShadow(
                                color: challenge.type.gradientStart.withValues(alpha: 0.4),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: reached
                          ? Icon(
                              Icons.check_rounded,
                              size: isCurrent ? 16 : 14,
                              color: Colors.white,
                            )
                          : Text(
                              '$milestone',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 8,
                                fontWeight: FontWeight.w600,
                                color: context.dashboardEcoTipText,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$milestone%',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 10,
                      fontWeight: reached ? FontWeight.w600 : FontWeight.normal,
                      color: reached
                          ? (isDark ? Colors.white : challenge.type.gradientStart)
                          : context.dashboardEcoTipText.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedBanner(BuildContext context, Challenge challenge, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF4CAF50).withValues(alpha: isDark ? 0.2 : 0.12),
            const Color(0xFF81C784).withValues(alpha: isDark ? 0.1 : 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF4CAF50).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4CAF50), Color(0xFF81C784)],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.4),
                  blurRadius: 12,
                ),
              ],
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Challenge Complete! 🎉',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: context.signUpTextHeader,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You earned ${challenge.pointsAwarded} points',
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

  Widget _buildActivityCalendar(
    BuildContext context,
    Challenge challenge,
    List<ActivityLogEntry> entries,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: context.startButtonChallengesPage.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.calendar_month_rounded,
                    size: 18,
                    color: context.startButtonChallengesPage,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Your Journey',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: context.signUpTextHeader,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${challenge.daysCompleted}/${challenge.duration} days',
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

        // Legend
        Row(
          children: [
            _buildLegendItem(context, 'Completed', const Color(0xFF4CAF50), isDark),
            const SizedBox(width: 16),
            _buildLegendItem(context, 'Missed', const Color(0xFFF44336), isDark),
            const SizedBox(width: 16),
            _buildLegendItem(context, 'Today', context.startButtonChallengesPage, isDark),
            const SizedBox(width: 16),
            _buildLegendItem(context, 'Upcoming', context.dashboardEcoTipText.withValues(alpha: 0.3), isDark),
          ],
        ),
        const SizedBox(height: 16),

        // Calendar grid with responsive wrapping - always full width
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.04)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.05),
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Calculate box size to fit max 7 per row with spacing
              const spacing = 10.0;
              const minBoxSize = 44.0;
              const maxBoxSize = 56.0;

              // Calculate how many boxes fit per row (max 7)
              final availableWidth = constraints.maxWidth;
              var boxesPerRow = ((availableWidth + spacing) / (minBoxSize + spacing)).floor();
              boxesPerRow = boxesPerRow.clamp(1, 7);

              // Calculate actual box size to fill the row evenly
              final boxSize = ((availableWidth - (spacing * (boxesPerRow - 1))) / boxesPerRow)
                  .clamp(minBoxSize, maxBoxSize);

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                alignment: WrapAlignment.center,
                children: entries.map((entry) {
                  return SizedBox(
                    width: boxSize,
                    height: boxSize,
                    child: _buildDayCell(context, entry, isDark),
                  );
                }).toList(),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(BuildContext context, String label, Color color, bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 10,
            color: context.dashboardEcoTipText,
          ),
        ),
      ],
    );
  }

  Widget _buildDayCell(BuildContext context, ActivityLogEntry entry, bool isDark) {
    final isToday = entry.isToday;
    final isCompleted = entry.status == CheckInStatus.completed;
    final isMissed = entry.status == CheckInStatus.missed;
    final isFuture = entry.status == CheckInStatus.future;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        gradient: isCompleted
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF4CAF50),
                  const Color(0xFF81C784),
                ],
              )
            : null,
        color: isCompleted
            ? null
            : (isMissed
                ? const Color(0xFFF44336).withValues(alpha: 0.15)
                : (isToday
                    ? context.startButtonChallengesPage.withValues(alpha: 0.15)
                    : (isDark
                        ? Colors.white.withValues(alpha: isFuture ? 0.03 : 0.08)
                        : Colors.black.withValues(alpha: isFuture ? 0.02 : 0.04)))),
        borderRadius: BorderRadius.circular(12),
        border: isToday
            ? Border.all(
                color: context.startButtonChallengesPage,
                width: 2.5,
              )
            : null,
        boxShadow: isCompleted
            ? [
                BoxShadow(
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Center(
        child: isCompleted
            ? const Icon(Icons.check_rounded, color: Colors.white, size: 22)
            : (isMissed
                ? Icon(Icons.close_rounded, color: const Color(0xFFF44336), size: 20)
                : Text(
                    '${entry.dayNumber}',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
                      color: isToday
                          ? context.startButtonChallengesPage
                          : (isFuture
                              ? context.dashboardEcoTipText.withValues(alpha: 0.4)
                              : context.signUpTextHeader),
                    ),
                  )),
      ),
    );
  }

  Widget _buildDescriptionSection(
    BuildContext context,
    Challenge challenge,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.05),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.dashboardEcoTipText.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.article_rounded,
                  size: 18,
                  color: context.dashboardEcoTipText,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'About This Challenge',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.signUpTextHeader,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            challenge.description,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.dashboardEcoTipText,
              height: 1.6,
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
              color: AppColors.postLikedColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.warning_rounded,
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
              height: 1.4,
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
                      gradient: LinearGradient(
                        colors: [
                          AppColors.postLikedColor,
                          AppColors.postLikedColor.withValues(alpha: 0.8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.postLikedColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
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
