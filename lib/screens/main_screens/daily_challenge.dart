import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/models/challenge_models.dart';
import 'package:ecohealth/widgets/challenge_card.dart';
import 'package:ecohealth/widgets/points_widget.dart';
import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  String? _joiningChallengeId;

  @override
  void initState() {
    super.initState();
    // Ensure provider is initialized
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ChallengeProvider>();
      if (!provider.hasInitialized) {
        provider.initialize();
      }
    });
  }

  Future<void> _handleJoinChallenge(Challenge challenge) async {
    if (_joiningChallengeId != null) return; // Prevent double-tap

    setState(() {
      _joiningChallengeId = challenge.id;
    });

    final provider = context.read<ChallengeProvider>();
    final result = await provider.joinChallenge(challenge.id);

    if (!mounted) return;

    setState(() {
      _joiningChallengeId = null;
    });

    if (result.success) {
      // Update EcoPoints if gamification data present
      if (result.gamification != null) {
        context.read<EcoPointsProvider>().updateFromApiResponse({
          'gamification': result.gamification,
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Successfully joined challenge!'),
          backgroundColor: Colors.green,
        ),
      );

      // Navigate to challenge details
      _navigateToDetails(challenge);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error ?? 'Failed to join challenge'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _navigateToDetails(Challenge challenge) {
    context.push('/challenge-details', extra: challenge);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ChallengeProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading && provider.availableChallenges.isEmpty) {
          return Center(
            child: CircularProgressIndicator(color: context.signUpTextHeader),
          );
        }

        if (provider.error != null && provider.availableChallenges.isEmpty) {
          return _buildErrorState(context, provider);
        }

        return RefreshIndicator(
          onRefresh: () => provider.refresh(forceRefresh: true),
          color: context.startButtonChallengesPage,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Sticky Header
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title row with EcoPoints inline
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'Daily Challenges',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: context.signUpTextHeader,
                            ),
                          ),
                          const AnimatedEcoPointsWidget(showFloatingPoints: false),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),

              // Available Challenges - Horizontal Scroll
              if (provider.availableChallenges.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 20, bottom: 12),
                    child: Text(
                      'Available',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: context.dashboardEcoTipText,
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 220,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(left: 20),
                      itemCount: provider.availableChallenges.length,
                      itemBuilder: (context, index) {
                        final challenge = provider.availableChallenges[index];
                        final isJoined = provider.isJoined(challenge.id);
                        final isJoining = _joiningChallengeId == challenge.id;
                        return ModernChallengeCard(
                          challenge: challenge,
                          isJoined: isJoined,
                          isLoading: isJoining,
                          showCountdown: false,
                          onTap: isJoined
                              ? () => _navigateToDetails(challenge)
                              : null,
                          onActionPressed: isJoined || isJoining
                              ? (isJoined ? () => _navigateToDetails(challenge) : null)
                              : () => _handleJoinChallenge(challenge),
                          actionLabel: isJoined ? 'View' : 'Start',
                        );
                      },
                    ),
                  ),
                ),
              ],

              // My Challenges Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                  child: Text(
                    'My Challenges',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: context.signUpTextHeader,
                    ),
                  ),
                ),
              ),

              // My Challenges List
              if (provider.myChallenges.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildEmptyState(context),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final challenge = provider.myChallenges[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: CompactChallengeItem(
                            challenge: challenge,
                            onTap: () => _navigateToDetails(challenge),
                          ),
                        );
                      },
                      childCount: provider.myChallenges.length,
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
      },
    );
  }

  Widget _buildErrorState(BuildContext context, ChallengeProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: context.dashboardEcoTipText,
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading challenges',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              provider.error ?? 'Unknown error occurred',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.dashboardEcoTipText,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => provider.refresh(forceRefresh: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.startButtonChallengesPage,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Retry',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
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
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.startButtonChallengesPage.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.flag_outlined,
              size: 48,
              color: context.startButtonChallengesPage,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No active challenges',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: context.signUpTextHeader,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Join challenges above to start your eco journey!',
            textAlign: TextAlign.center,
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
