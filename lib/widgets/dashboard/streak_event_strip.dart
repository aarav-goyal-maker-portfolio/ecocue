import 'package:flutter/material.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/widgets/common/eco_card.dart';

/// Streak-transparency strip (U8): surfaces the most recent streak event
/// from the last 7 days, kindly worded. Renders nothing (including
/// spacing) when there's nothing recent to say.
class StreakEventStrip extends StatelessWidget {
  final List<Map<String, dynamic>> events;

  const StreakEventStrip({super.key, required this.events});

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic>? recent;
    for (final event in events) {
      final type = event['type'];
      if (type != 'streak_lost' && type != 'streak_freeze_used') continue;
      final createdAt = DateTime.tryParse(event['createdAt'] as String? ?? '');
      if (createdAt == null ||
          DateTime.now().difference(createdAt).inDays > 7) {
        continue;
      }
      recent = event;
      break;
    }
    if (recent == null) return const SizedBox.shrink();

    final previousStreak = (recent['previousStreak'] as num?)?.toInt() ?? 0;
    if (previousStreak < 1) return const SizedBox.shrink();

    final isFreeze = recent['type'] == 'streak_freeze_used';
    final message = isFreeze
        ? 'Streak freeze used ❄️ Your $previousStreak-day streak survived a missed day.'
        : 'Your $previousStreak-day streak ended. No points lost. Log today to restart!';

    return Padding(
      padding: const EdgeInsets.only(bottom: EcoTokens.s16),
      child: EcoCard(
        radius: 14,
        padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: EcoTokens.s12),
        child: Row(
          children: [
            Icon(
              isFreeze
                  ? Icons.ac_unit_rounded
                  : Icons.local_fire_department_outlined,
              size: 20,
              color: isFreeze ? const Color(0xFF4FC3F7) : context.eco.warning,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 13,
                  color: context.eco.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
