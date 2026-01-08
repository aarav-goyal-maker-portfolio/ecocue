import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/models/challenge_models.dart';
import 'package:ecohealth/models/challenge_filter_state.dart';
import 'package:ecohealth/screens/main_screens/challenges/widgets/category_tabs.dart';
import 'package:ecohealth/screens/main_screens/challenges/widgets/difficulty_filter_chips.dart';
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
        const SnackBar(
          content: Text('Successfully joined challenge!'),
          backgroundColor: Colors.green,
        ),
      );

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

        final filterState = provider.filterState;
        final filteredChallenges = provider.filteredAvailableChallenges;

        return RefreshIndicator(
          onRefresh: () => provider.refresh(forceRefresh: true),
          color: context.startButtonChallengesPage,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Header with title and EcoPoints
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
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
                      const AnimatedEcoPointsWidget(showFloatingPoints: false),
                    ],
                  ),
                ),
              ),

              // Category Tabs
              SliverToBoxAdapter(
                child: CategoryTabBar(
                  selectedCategory: filterState.selectedCategory,
                  onCategoryChanged: (category) {
                    provider.setCategory(category);
                  },
                  challengeCounts: provider.challengeCountsByCategory,
                  showCounts: true,
                ),
              ),

              // Difficulty Filter Chips
              SliverToBoxAdapter(
                child: DifficultyFilterChips(
                  selectedDifficulties: filterState.selectedDifficulties,
                  onDifficultyToggled: (difficulty) {
                    provider.toggleDifficulty(difficulty);
                  },
                  difficultyCounts: provider.challengeCountsByDifficulty,
                  showCounts: false,
                ),
              ),

              // View mode toggle and results count
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${filteredChallenges.length} challenge${filteredChallenges.length != 1 ? 's' : ''} available',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 14,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                      // View mode toggle
                      Row(
                        children: [
                          _ViewModeButton(
                            icon: Icons.grid_view_rounded,
                            isSelected:
                                filterState.viewMode == ChallengeViewMode.grid,
                            onTap: () =>
                                provider.setViewMode(ChallengeViewMode.grid),
                          ),
                          const SizedBox(width: 4),
                          _ViewModeButton(
                            icon: Icons.view_list_rounded,
                            isSelected:
                                filterState.viewMode == ChallengeViewMode.list,
                            onTap: () =>
                                provider.setViewMode(ChallengeViewMode.list),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Available Challenges (Grid or List based on view mode)
              if (filteredChallenges.isEmpty)
                SliverToBoxAdapter(
                  child: _buildEmptyFilterState(context, provider),
                )
              else if (filterState.viewMode == ChallengeViewMode.grid)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.78,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final challenge = filteredChallenges[index];
                        final isJoined = provider.isJoined(challenge.id);
                        final isJoining = _joiningChallengeId == challenge.id;

                        return GridChallengeCard(
                          challenge: challenge,
                          isJoined: isJoined,
                          isLoading: isJoining,
                          onTap: isJoined
                              ? () => _navigateToDetails(challenge)
                              : null,
                          onActionPressed: isJoined || isJoining
                              ? (isJoined
                                  ? () => _navigateToDetails(challenge)
                                  : null)
                              : () => _handleJoinChallenge(challenge),
                        );
                      },
                      childCount: filteredChallenges.length,
                    ),
                  ),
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
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ModernChallengeCard(
                            challenge: challenge,
                            isJoined: isJoined,
                            isLoading: isJoining,
                            width: double.infinity,
                            onTap: isJoined
                                ? () => _navigateToDetails(challenge)
                                : null,
                            onActionPressed: isJoined || isJoining
                                ? (isJoined
                                    ? () => _navigateToDetails(challenge)
                                    : null)
                                : () => _handleJoinChallenge(challenge),
                            actionLabel: isJoined ? 'View' : 'Start',
                          ),
                        );
                      },
                      childCount: filteredChallenges.length,
                    ),
                  ),
                ),

              // My Challenges Section
              if (provider.myChallenges.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'My Challenges',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: context.signUpTextHeader,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: context.startButtonChallengesPage
                                .withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${provider.myChallenges.length} active',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.startButtonChallengesPage,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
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
              ],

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
              color: context.startButtonChallengesPage.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasFilters ? Icons.filter_list_off : Icons.flag_outlined,
              size: 48,
              color: context.startButtonChallengesPage,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            hasFilters ? 'No matching challenges' : 'No challenges available',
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
                ? 'Try adjusting your filters to find more challenges'
                : 'Check back later for new challenges!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.dashboardEcoTipText,
            ),
          ),
          if (hasFilters) ...[
            const SizedBox(height: 20),
            TextButton.icon(
              onPressed: () => provider.clearFilters(),
              icon: Icon(
                Icons.clear_all,
                color: context.startButtonChallengesPage,
              ),
              label: Text(
                'Clear filters',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.w600,
                  color: context.startButtonChallengesPage,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Small button for toggling view mode
class _ViewModeButton extends StatelessWidget {
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ViewModeButton({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected
              ? context.startButtonChallengesPage.withOpacity(0.15)
              : (isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.black.withOpacity(0.03)),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? context.startButtonChallengesPage.withOpacity(0.3)
                : Colors.transparent,
          ),
        ),
        child: Icon(
          icon,
          size: 20,
          color: isSelected
              ? context.startButtonChallengesPage
              : context.dashboardEcoTipText,
        ),
      ),
    );
  }
}
