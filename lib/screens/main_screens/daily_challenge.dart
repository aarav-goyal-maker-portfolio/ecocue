import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/models/challenge_models.dart';
import 'package:ecohealth/widgets/challenge_card.dart';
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
  bool _showFilters = false;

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

        final filterState = provider.filterState;
        final filteredChallenges = provider.filteredAvailableChallenges;
        final hasActiveFilters = filterState.hasActiveFilters;

        return RefreshIndicator(
          onRefresh: () => provider.refresh(forceRefresh: true),
          color: context.startButtonChallengesPage,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Clean Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                            const SizedBox(height: 4),
                            Text(
                              '${filteredChallenges.length} available',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 14,
                                color: context.dashboardEcoTipText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Filter button
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          setState(() => _showFilters = !_showFilters);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: hasActiveFilters
                                ? context.startButtonChallengesPage.withValues(alpha: 0.15)
                                : (isDark
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : Colors.black.withValues(alpha: 0.03)),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: hasActiveFilters
                                  ? context.startButtonChallengesPage.withValues(alpha: 0.3)
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.1)
                                      : Colors.black.withValues(alpha: 0.05)),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _showFilters
                                    ? Icons.filter_list_off
                                    : Icons.filter_list,
                                size: 20,
                                color: hasActiveFilters
                                    ? context.startButtonChallengesPage
                                    : context.dashboardEcoTipText,
                              ),
                              if (hasActiveFilters) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.startButtonChallengesPage,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${filterState.selectedDifficulties.length + (filterState.selectedCategory != null ? 1 : 0)}',
                                    style: const TextStyle(
                                      fontFamily: 'Lexend',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Collapsible Filters
              if (_showFilters)
                SliverToBoxAdapter(
                  child: _buildFilterSection(context, provider, isDark),
                ),

              // My Challenges Section (Priority - show at top if user has active challenges)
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
                            Icons.flag_rounded,
                            size: 18,
                            color: context.startButtonChallengesPage,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Active',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: context.signUpTextHeader,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: context.startButtonChallengesPage.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${provider.myChallenges.length}',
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
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 140,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: provider.myChallenges.length,
                      itemBuilder: (context, index) {
                        final challenge = provider.myChallenges[index];
                        return Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: ActiveChallengeCard(
                            challenge: challenge,
                            onTap: () => _navigateToDetails(challenge),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],

              // Explore Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    provider.myChallenges.isNotEmpty ? 28 : 24,
                    20,
                    12,
                  ),
                  child: Row(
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
                    ],
                  ),
                ),
              ),

              // Challenge Grid
              if (filteredChallenges.isEmpty)
                SliverToBoxAdapter(
                  child: _buildEmptyFilterState(context, provider),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final challenge = filteredChallenges[index];
                        final isJoined = provider.isJoined(challenge.id);
                        final isJoining = _joiningChallengeId == challenge.id;

                        return CleanChallengeCard(
                          challenge: challenge,
                          isJoined: isJoined,
                          isLoading: isJoining,
                          onTap: isJoined
                              ? () => _navigateToDetails(challenge)
                              : () => _handleJoinChallenge(challenge),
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

  Widget _buildFilterSection(
    BuildContext context,
    ChallengeProvider provider,
    bool isDark,
  ) {
    final filterState = provider.filterState;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.03)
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
          // Category Filter
          Text(
            'Category',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.dashboardEcoTipText,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildCategoryChip(
                context,
                null,
                'All',
                null,
                filterState.selectedCategory == null,
                () => provider.setCategory(null),
                isDark,
              ),
              ...ChallengeType.values.map((type) => _buildCategoryChip(
                    context,
                    type.emoji,
                    type.displayName,
                    type.gradientStart,
                    filterState.selectedCategory == type,
                    () => provider.setCategory(type),
                    isDark,
                  )),
            ],
          ),

          const SizedBox(height: 20),

          // Difficulty Filter
          Text(
            'Difficulty',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.dashboardEcoTipText,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ChallengeDifficulty.values.map((difficulty) {
              final isSelected =
                  filterState.selectedDifficulties.contains(difficulty);
              return _buildDifficultyChip(
                context,
                difficulty,
                isSelected,
                () => provider.toggleDifficulty(difficulty),
                isDark,
              );
            }).toList(),
          ),

          // Clear filters button
          if (filterState.hasActiveFilters) ...[
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                provider.clearFilters();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.black.withValues(alpha: 0.05),
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.clear_all,
                      size: 16,
                      color: context.dashboardEcoTipText,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Clear filters',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: context.dashboardEcoTipText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryChip(
    BuildContext context,
    String? emoji,
    String label,
    Color? color,
    bool isSelected,
    VoidCallback onTap,
    bool isDark,
  ) {
    final accentColor = color ?? context.startButtonChallengesPage;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? accentColor.withValues(alpha: isDark ? 0.2 : 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? accentColor.withValues(alpha: 0.5)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.08)),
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
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? (isDark ? Colors.white : accentColor)
                    : context.dashboardEcoTipText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDifficultyChip(
    BuildContext context,
    ChallengeDifficulty difficulty,
    bool isSelected,
    VoidCallback onTap,
    bool isDark,
  ) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? difficulty.color.withValues(alpha: isDark ? 0.2 : 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? difficulty.color.withValues(alpha: 0.5)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.08)),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: difficulty.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              difficulty.displayName,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? difficulty.color
                    : context.dashboardEcoTipText,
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
