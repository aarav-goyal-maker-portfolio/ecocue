import 'package:flutter/material.dart';
import 'package:ecohealth/models/challenge_models.dart';

/// A badge widget displaying challenge difficulty level
class DifficultyBadge extends StatelessWidget {
  final ChallengeDifficulty difficulty;
  final bool compact;

  const DifficultyBadge({
    super.key,
    required this.difficulty,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: difficulty.color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(compact ? 6 : 8),
        border: Border.all(
          color: difficulty.color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Text(
        difficulty.displayName,
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: compact ? 10 : 12,
          fontWeight: FontWeight.w600,
          color: difficulty.color,
        ),
      ),
    );
  }
}
