import 'package:ecohealth/models/challenge_models.dart';

/// View mode for displaying challenges
enum ChallengeViewMode { grid, list }

/// Sort order for challenges
enum ChallengeSortOrder {
  pointsDesc,
  pointsAsc,
  durationAsc,
  durationDesc,
  nameAsc,
}

/// State model for challenge filtering
class ChallengeFilterState {
  /// Selected category filter (null = All)
  final ChallengeType? selectedCategory;

  /// Selected difficulty filters (empty = all difficulties)
  final Set<ChallengeDifficulty> selectedDifficulties;

  /// Current view mode
  final ChallengeViewMode viewMode;

  /// Current sort order
  final ChallengeSortOrder sortOrder;

  const ChallengeFilterState({
    this.selectedCategory,
    this.selectedDifficulties = const {},
    this.viewMode = ChallengeViewMode.grid,
    this.sortOrder = ChallengeSortOrder.pointsDesc,
  });

  /// Creates a copy with updated values
  ChallengeFilterState copyWith({
    ChallengeType? selectedCategory,
    bool clearCategory = false,
    Set<ChallengeDifficulty>? selectedDifficulties,
    ChallengeViewMode? viewMode,
    ChallengeSortOrder? sortOrder,
  }) {
    return ChallengeFilterState(
      selectedCategory: clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      selectedDifficulties: selectedDifficulties ?? this.selectedDifficulties,
      viewMode: viewMode ?? this.viewMode,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  /// Applies filters to a list of challenges
  List<Challenge> apply(List<Challenge> challenges) {
    var filtered = challenges.where((c) {
      // Category filter
      if (selectedCategory != null && c.type != selectedCategory) {
        return false;
      }

      // Difficulty filter (empty = show all)
      if (selectedDifficulties.isNotEmpty &&
          !selectedDifficulties.contains(c.difficulty)) {
        return false;
      }

      return true;
    }).toList();

    // Apply sorting
    filtered.sort(_getSortComparator());

    return filtered;
  }

  /// Returns the appropriate comparator for the current sort order
  int Function(Challenge, Challenge) _getSortComparator() {
    switch (sortOrder) {
      case ChallengeSortOrder.pointsDesc:
        return (a, b) => b.pointsAwarded.compareTo(a.pointsAwarded);
      case ChallengeSortOrder.pointsAsc:
        return (a, b) => a.pointsAwarded.compareTo(b.pointsAwarded);
      case ChallengeSortOrder.durationAsc:
        return (a, b) => a.duration.compareTo(b.duration);
      case ChallengeSortOrder.durationDesc:
        return (a, b) => b.duration.compareTo(a.duration);
      case ChallengeSortOrder.nameAsc:
        return (a, b) => a.name.compareTo(b.name);
    }
  }

  /// Whether any filters are active
  bool get hasActiveFilters =>
      selectedCategory != null || selectedDifficulties.isNotEmpty;

  /// Clears all filters
  ChallengeFilterState clearFilters() {
    return const ChallengeFilterState();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChallengeFilterState &&
        other.selectedCategory == selectedCategory &&
        other.selectedDifficulties.length == selectedDifficulties.length &&
        other.selectedDifficulties.containsAll(selectedDifficulties) &&
        other.viewMode == viewMode &&
        other.sortOrder == sortOrder;
  }

  @override
  int get hashCode => Object.hash(
        selectedCategory,
        Object.hashAll(selectedDifficulties),
        viewMode,
        sortOrder,
      );
}
