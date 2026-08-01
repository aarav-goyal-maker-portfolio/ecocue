import 'package:flutter/material.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/widgets/common/eco_card.dart';
import 'package:ecohealth/widgets/common/icon_tile.dart';

/// Prominent one-tap prefill card: copy yesterday's routine into today's
/// form (habits only — flights/hotels are events and are never copied).
class SameAsYesterdayCard extends StatelessWidget {
  final double yesterdayKg;
  final VoidCallback onApply;

  const SameAsYesterdayCard({
    super.key,
    required this.yesterdayKg,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    return EcoCard(
      onTap: onApply,
      semanticLabel:
          'Same as yesterday, ${yesterdayKg.toStringAsFixed(1)} kilograms. '
          'Fills the form with yesterday\'s routine.',
      child: ExcludeSemantics(
        child: Row(
          children: [
            IconTile(icon: Icons.replay_rounded, color: context.eco.glow),
            const SizedBox(width: EcoTokens.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Same as yesterday',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.eco.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Copy your routine · ${yesterdayKg.toStringAsFixed(1)} kg yesterday',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 12.5,
                      color: context.eco.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: context.eco.textSecondary),
          ],
        ),
      ),
    );
  }
}
