import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/challenge_models.dart';

/// Horizontal scrolling category tab bar for filtering challenges
class CategoryTabBar extends StatelessWidget {
  /// Currently selected category (null = All)
  final ChallengeType? selectedCategory;

  /// Callback when category changes
  final ValueChanged<ChallengeType?> onCategoryChanged;

  /// Challenge counts per category for badges
  final Map<ChallengeType?, int> challengeCounts;

  /// Whether to show count badges
  final bool showCounts;

  const CategoryTabBar({
    super.key,
    required this.selectedCategory,
    required this.onCategoryChanged,
    this.challengeCounts = const {},
    this.showCounts = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Build list of categories with "All" first
    final categories = <ChallengeType?>[null, ...ChallengeType.values];

    return Container(
      height: 48,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selectedCategory == category;
          final count = challengeCounts[category] ?? 0;

          return Padding(
            padding: EdgeInsets.only(right: index < categories.length - 1 ? 8 : 0),
            child: _CategoryTab(
              category: category,
              isSelected: isSelected,
              count: count,
              showCount: showCounts,
              isDark: isDark,
              onTap: () => onCategoryChanged(category),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryTab extends StatelessWidget {
  final ChallengeType? category;
  final bool isSelected;
  final int count;
  final bool showCount;
  final bool isDark;
  final VoidCallback onTap;

  const _CategoryTab({
    required this.category,
    required this.isSelected,
    required this.count,
    required this.showCount,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Get category-specific styling
    final emoji = category?.emoji ?? '';
    final name = category?.displayName ?? 'All';
    final gradientStart = category?.gradientStart ?? context.startButtonChallengesPage;
    final gradientEnd = category?.gradientEnd ?? context.startButtonChallengesPage;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    gradientStart.withOpacity(isDark ? 0.4 : 0.25),
                    gradientEnd.withOpacity(isDark ? 0.2 : 0.1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected
              ? null
              : (isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.black.withOpacity(0.03)),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected
                ? gradientStart.withOpacity(0.5)
                : (isDark
                    ? Colors.white.withOpacity(0.1)
                    : Colors.black.withOpacity(0.05)),
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: gradientStart.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Emoji (for category tabs, not "All")
            if (category != null) ...[
              Text(
                emoji,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(width: 6),
            ],
            // Category name
            Text(
              name,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? (isDark ? Colors.white : gradientStart)
                    : context.dashboardEcoTipText,
              ),
            ),
            // Count badge
            if (showCount && count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isDark ? Colors.white.withOpacity(0.15) : gradientStart.withOpacity(0.15))
                      : (isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.05)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? (isDark ? Colors.white : gradientStart)
                        : context.dashboardEcoTipText.withOpacity(0.7),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
