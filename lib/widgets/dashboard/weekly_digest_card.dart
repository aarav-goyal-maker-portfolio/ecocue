import 'package:flutter/material.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/widgets/common/eco_card.dart';

/// Weekly digest card. Shows only while the digest is fresh (≤3 days old)
/// and not dismissed; renders nothing otherwise, including its own bottom
/// spacing, so the page can mount it unconditionally.
class WeeklyDigestCard extends StatelessWidget {
  final Map<String, dynamic>? digest;
  final bool dismissed;
  final VoidCallback onDismiss;

  const WeeklyDigestCard({
    super.key,
    required this.digest,
    required this.dismissed,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final digest = this.digest;
    if (digest == null || dismissed) return const SizedBox.shrink();
    final createdAt = DateTime.tryParse(digest['createdAt'] as String? ?? '');
    if (createdAt == null ||
        DateTime.now().difference(createdAt).inDays > 3) {
      return const SizedBox.shrink();
    }
    final avgKg = (digest['avgKg'] as num?)?.toDouble();
    if (avgKg == null) return const SizedBox.shrink();
    final deltaPct = (digest['deltaPct'] as num?)?.toDouble();
    final insight = digest['insight'] as String?;
    final improved = deltaPct != null && deltaPct <= 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: EcoTokens.s16),
      child: EcoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.calendar_month_rounded,
                    size: 18, color: context.eco.glow),
                const SizedBox(width: EcoTokens.s8),
                Expanded(
                  child: Text(
                    'Your week in carbon',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.eco.textPrimary,
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Dismiss weekly digest',
                  child: GestureDetector(
                    onTap: onDismiss,
                    child: Icon(Icons.close_rounded,
                        size: 18, color: context.eco.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  avgKg.toStringAsFixed(1),
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    height: 1,
                    color: context.eco.textPrimary,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 2),
                    child: Text(
                      'kg/day avg · ${digest['daysLogged']} day${digest['daysLogged'] == 1 ? '' : 's'} logged',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 12,
                        color: context.eco.textSecondary,
                      ),
                    ),
                  ),
                ),
                if (deltaPct != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (improved ? context.eco.glow : context.eco.error)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${improved ? '↓' : '↑'} ${deltaPct.abs().toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color:
                            improved ? context.eco.glow : context.eco.error,
                      ),
                    ),
                  ),
              ],
            ),
            if (insight != null) ...[
              const SizedBox(height: EcoTokens.s8),
              Text(
                insight,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  color: context.eco.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
