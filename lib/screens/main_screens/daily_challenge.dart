import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/models/challenge_models.dart';
import 'package:ecohealth/widgets/challenge_card.dart';
import 'package:ecohealth/widgets/points_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen>
    with SingleTickerProviderStateMixin {
  String? _joiningChallengeId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ChallengeProvider>();
      if (!provider.hasInitialized) {
        provider.initialize();
      }
    });
  }

  Future<void> _handleJoinChallenge(Challenge challenge) async {
    if (_joiningChallengeId != null) return;

    HapticFeedback.lightImpact();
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
      if (result.gamification != null) {
        context.read<EcoPointsProvider>().updateFromApiResponse({
          'gamification': result.gamification,
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Challenge joined!',
            style: TextStyle(fontFamily: 'Lexend'),
          ),
          backgroundColor: context.startButtonChallengesPage,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );

      _navigateToDetails(challenge);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.error ?? 'Failed to join challenge',
            style: const TextStyle(fontFamily: 'Lexend'),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  void _navigateToDetails(Challenge challenge) {
    HapticFeedback.lightImpact();
    context.push('/challenge-details', extra: challenge);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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

        final filteredChallenges = provider.filteredAvailableChallenges;

        return RefreshIndicator(
          onRefresh: () => provider.refresh(forceRefresh: true),
          color: context.startButtonChallengesPage,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Header with title and EcoPoints
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    children: [
                      Text(
                        'Challenges',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: context.signUpTextHeader,
                        ),
                      ),
                      const Spacer(),
                      const AnimatedEcoPointsWidget(showFloatingPoints: false),
                    ],
                  ),
                ),
              ),

              // My Challenges Section (ONGOING)
              if (provider.myChallenges.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: context.startButtonChallengesPage.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.access_time_rounded,
                            size: 18,
                            color: context.startButtonChallengesPage,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'ONGOING',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                            color: context.startButtonChallengesPage,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 220,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: provider.myChallenges.length,
                      itemBuilder: (context, index) {
                        final challenge = provider.myChallenges[index];
                        return CleanChallengeCard(
                          challenge: challenge,
                          isJoined: true,
                          width: 280,
                          height: 200,
                          onTap: () => _navigateToDetails(challenge),
                        );
                      },
                    ),
                  ),
                ),
              ],

              // Explore Section Header with Filter
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    provider.myChallenges.isNotEmpty ? 28 : 24,
                    20,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title row
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.explore_outlined,
                              size: 18,
                              color: context.dashboardEcoTipText,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Explore',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: context.signUpTextHeader,
                            ),
                          ),
                          const Spacer(),
                          // Results count
                          Text(
                            '${filteredChallenges.length} available',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 13,
                              color: context.dashboardEcoTipText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Category filter chips (simplified inline)
                      _buildSimpleCategoryFilter(context, provider, isDark),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // Challenge List
              if (filteredChallenges.isEmpty)
                SliverToBoxAdapter(
                  child: _buildEmptyFilterState(context, provider),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final challenge = filteredChallenges[index];
                        final isJoined = provider.isJoined(challenge.id);
                        final isJoining = _joiningChallengeId == challenge.id;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: CleanChallengeCard(
                            challenge: challenge,
                            isJoined: isJoined,
                            isLoading: isJoining,
                            onTap: isJoined
                                ? () => _navigateToDetails(challenge)
                                : () => _handleJoinChallenge(challenge),
                          ),
                        );
                      },
                      childCount: filteredChallenges.length,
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

  Widget _buildSimpleCategoryFilter(
    BuildContext context,
    ChallengeProvider provider,
    bool isDark,
  ) {
    final selectedCategory = provider.filterState.selectedCategory;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildCategoryChip(
            context: context,
            label: 'All',
            emoji: null,
            isSelected: selectedCategory == null,
            color: context.startButtonChallengesPage,
            onTap: () {
              HapticFeedback.selectionClick();
              provider.setCategory(null);
            },
            isDark: isDark,
          ),
          const SizedBox(width: 8),
          ...ChallengeType.values.map((type) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _buildCategoryChip(
                  context: context,
                  label: type.displayName,
                  emoji: type.emoji,
                  isSelected: selectedCategory == type,
                  color: type.gradientStart,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    provider.setCategory(type);
                  },
                  isDark: isDark,
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildCategoryChip({
    required BuildContext context,
    required String label,
    required String? emoji,
    required bool isSelected,
    required Color color,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? color
                : (isDark
                    ? Colors.white.withValues(alpha: 0.2)
                    : Colors.black.withValues(alpha: 0.1)),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (emoji != null) ...[
              Text(emoji, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white70 : Colors.black87),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, ChallengeProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Something went wrong',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              provider.error ?? 'Unable to load challenges',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.dashboardEcoTipText,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => provider.refresh(forceRefresh: true),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: context.startButtonChallengesPage,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Try again',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyFilterState(
      BuildContext context, ChallengeProvider provider) {
    final hasFilters = provider.filterState.hasActiveFilters;

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.startButtonChallengesPage.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasFilters ? Icons.search_off : Icons.flag_outlined,
              size: 48,
              color: context.startButtonChallengesPage,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            hasFilters ? 'No matches found' : 'No challenges yet',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: context.signUpTextHeader,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasFilters
                ? 'Try adjusting your filters'
                : 'Check back later for new challenges',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.dashboardEcoTipText,
            ),
          ),
          if (hasFilters) ...[
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                provider.clearFilters();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: context.startButtonChallengesPage.withValues(alpha: 0.3),
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Clear filters',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontWeight: FontWeight.w600,
                    color: context.startButtonChallengesPage,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
