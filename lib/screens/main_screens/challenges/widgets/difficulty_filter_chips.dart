import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/challenge_models.dart';

/// Horizontal row of difficulty filter chips with multi-select behavior
class DifficultyFilterChips extends StatelessWidget {
  /// Currently selected difficulties (empty = all selected/no filter)
  final Set<ChallengeDifficulty> selectedDifficulties;

  /// Callback when selection changes
  final ValueChanged<ChallengeDifficulty> onDifficultyToggled;

  /// Optional counts per difficulty
  final Map<ChallengeDifficulty, int> difficultyCounts;

  /// Whether to show count badges
  final bool showCounts;

  const DifficultyFilterChips({
    super.key,
    required this.selectedDifficulties,
    required this.onDifficultyToggled,
    this.difficultyCounts = const {},
    this.showCounts = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 40,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: ChallengeDifficulty.values.length,
        itemBuilder: (context, index) {
          final difficulty = ChallengeDifficulty.values[index];
          final isSelected = selectedDifficulties.contains(difficulty);
          final count = difficultyCounts[difficulty] ?? 0;

          return Padding(
            padding: EdgeInsets.only(
              right: index < ChallengeDifficulty.values.length - 1 ? 8 : 0,
            ),
            child: _DifficultyChip(
              difficulty: difficulty,
              isSelected: isSelected,
              count: count,
              showCount: showCounts,
              isDark: isDark,
              onTap: () => onDifficultyToggled(difficulty),
            ),
          );
        },
      ),
    );
  }
}

class _DifficultyChip extends StatelessWidget {
  final ChallengeDifficulty difficulty;
  final bool isSelected;
  final int count;
  final bool showCount;
  final bool isDark;
  final VoidCallback onTap;

  const _DifficultyChip({
    required this.difficulty,
    required this.isSelected,
    required this.count,
    required this.showCount,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = difficulty.color;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(isDark ? 0.25 : 0.15)
              : (isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.black.withOpacity(0.03)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? color.withOpacity(0.6)
                : (isDark
                    ? Colors.white.withOpacity(0.1)
                    : Colors.black.withOpacity(0.08)),
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Difficulty icon
            Icon(
              _getIconForDifficulty(difficulty),
              size: 14,
              color: isSelected
                  ? color
                  : context.dashboardEcoTipText.withOpacity(0.7),
            ),
            const SizedBox(width: 6),
            // Difficulty name
            Text(
              difficulty.displayName,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? color : context.dashboardEcoTipText,
              ),
            ),
            // Count badge
            if (showCount && count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withOpacity(0.2)
                      : Colors.black.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? color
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

  IconData _getIconForDifficulty(ChallengeDifficulty difficulty) {
    switch (difficulty) {
      case ChallengeDifficulty.beginner:
        return Icons.spa_outlined;
      case ChallengeDifficulty.intermediate:
        return Icons.trending_up_rounded;
      case ChallengeDifficulty.expert:
        return Icons.bolt_rounded;
    }
  }
}
