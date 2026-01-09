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
  bool _showFilters = false;
  bool? _isGridView;

  bool get isGridView {
    if (_isGridView != null) return _isGridView!;
    // Default based on screen width - list view for smaller devices
    final width = MediaQuery.of(context).size.width;
    return width >= 380;
  }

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

              // My Challenges Section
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
                          'My Challenges',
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
                    height: 240,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: provider.myChallenges.length,
                      itemBuilder: (context, index) {
                        final challenge = provider.myChallenges[index];
                        return ModernChallengeCard(
                          challenge: challenge,
                          isJoined: true,
                          showCountdown: true,
                          width: 290,
                          onTap: () => _navigateToDetails(challenge),
                        );
                      },
                    ),
                  ),
                ),
              ],

              // Explore Section Header with Filter & View Controls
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
                          // View toggle
                          Container(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : Colors.black.withValues(alpha: 0.03),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildViewToggle(
                                  icon: Icons.grid_view_rounded,
                                  isSelected: isGridView,
                                  onTap: () => setState(() => _isGridView = true),
                                ),
                                _buildViewToggle(
                                  icon: Icons.view_list_rounded,
                                  isSelected: !isGridView,
                                  onTap: () => setState(() => _isGridView = false),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Filter row
                      Row(
                        children: [
                          // Filter button
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              setState(() => _showFilters = !_showFilters);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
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
                                    size: 18,
                                    color: hasActiveFilters
                                        ? context.startButtonChallengesPage
                                        : context.dashboardEcoTipText,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Filter',
                                    style: TextStyle(
                                      fontFamily: 'Lexend',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: hasActiveFilters
                                          ? context.startButtonChallengesPage
                                          : context.dashboardEcoTipText,
                                    ),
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
                      // Collapsible Filters
                      if (_showFilters)
                        _buildFilterSection(context, provider, isDark),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 12)),

              // Challenge Grid or List
              if (filteredChallenges.isEmpty)
                SliverToBoxAdapter(
                  child: _buildEmptyFilterState(context, provider),
                )
              else if (isGridView)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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

  Widget _buildViewToggle({
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected
              ? context.startButtonChallengesPage.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 18,
          color: isSelected
              ? context.startButtonChallengesPage
              : context.dashboardEcoTipText,
        ),
      ),
    );
  }

  Widget _buildFilterSection(
    BuildContext context,
    ChallengeProvider provider,
    bool isDark,
  ) {
    final filterState = provider.filterState;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, -20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.white.withValues(alpha: 0.9),
              isDark
                  ? Colors.white.withValues(alpha: 0.02)
                  : Colors.white.withValues(alpha: 0.7),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.black.withValues(alpha: 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category Filter Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: context.startButtonChallengesPage.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.category_rounded,
                    size: 14,
                    color: context.startButtonChallengesPage,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Category',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.signUpTextHeader,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Category chips with staggered animation
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _buildAnimatedCategoryChip(
                  context,
                  null,
                  'All',
                  null,
                  filterState.selectedCategory == null,
                  () => provider.setCategory(null),
                  isDark,
                  0,
                ),
                ...ChallengeType.values.asMap().entries.map((entry) {
                  final type = entry.value;
                  return _buildAnimatedCategoryChip(
                    context,
                    type.emoji,
                    type.displayName,
                    type.gradientStart,
                    filterState.selectedCategory == type,
                    () => provider.setCategory(type),
                    isDark,
                    entry.key + 1,
                  );
                }),
              ],
            ),

            const SizedBox(height: 24),

            // Divider
            Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.black.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Difficulty Filter Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF9800).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.speed_rounded,
                    size: 14,
                    color: Color(0xFFFF9800),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Difficulty',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.signUpTextHeader,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '(multi-select)',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 11,
                    color: context.dashboardEcoTipText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Difficulty chips
            Row(
              children: ChallengeDifficulty.values.asMap().entries.map((entry) {
                final difficulty = entry.value;
                final isSelected =
                    filterState.selectedDifficulties.contains(difficulty);
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: entry.key < ChallengeDifficulty.values.length - 1 ? 10 : 0,
                    ),
                    child: _buildAnimatedDifficultyChip(
                      context,
                      difficulty,
                      isSelected,
                      () => provider.toggleDifficulty(difficulty),
                      isDark,
                      entry.key,
                    ),
                  ),
                );
              }).toList(),
            ),

            // Clear filters button with animation
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: filterState.hasActiveFilters
                  ? Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          provider.clearFilters();
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.red.withValues(alpha: 0.2),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.refresh_rounded,
                                size: 16,
                                color: Colors.red,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Reset filters',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedCategoryChip(
    BuildContext context,
    String? emoji,
    String label,
    Color? color,
    bool isSelected,
    VoidCallback onTap,
    bool isDark,
    int index,
  ) {
    final accentColor = color ?? context.startButtonChallengesPage;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 200 + (index * 50)),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: child,
        );
      },
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    colors: [
                      accentColor.withValues(alpha: isDark ? 0.3 : 0.2),
                      accentColor.withValues(alpha: isDark ? 0.15 : 0.08),
                    ],
                  )
                : null,
            color: isSelected
                ? null
                : (isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.03)),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? accentColor.withValues(alpha: 0.5)
                  : (isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.black.withValues(alpha: 0.06)),
              width: isSelected ? 1.5 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (emoji != null) ...[
                Text(emoji, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
              ] else ...[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? accentColor
                        : context.dashboardEcoTipText.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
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
      ),
    );
  }

  Widget _buildAnimatedDifficultyChip(
    BuildContext context,
    ChallengeDifficulty difficulty,
    bool isSelected,
    VoidCallback onTap,
    bool isDark,
    int index,
  ) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 250 + (index * 80)),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: child,
        );
      },
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      difficulty.color.withValues(alpha: isDark ? 0.35 : 0.25),
                      difficulty.color.withValues(alpha: isDark ? 0.15 : 0.08),
                    ],
                  )
                : null,
            color: isSelected
                ? null
                : (isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.03)),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? difficulty.color.withValues(alpha: 0.6)
                  : (isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.black.withValues(alpha: 0.06)),
              width: isSelected ? 1.5 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: difficulty.color.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              // Animated indicator dot
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isSelected ? 12 : 8,
                height: isSelected ? 12 : 8,
                decoration: BoxDecoration(
                  color: difficulty.color,
                  shape: BoxShape.circle,
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: difficulty.color.withValues(alpha: 0.5),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                difficulty.displayName,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected
                      ? difficulty.color
                      : context.dashboardEcoTipText,
                ),
              ),
            ],
          ),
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
