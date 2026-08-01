import 'package:flutter/material.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/utils/motion.dart';
import 'package:ecohealth/widgets/common/icon_tile.dart';
import 'package:ecohealth/widgets/common/skeleton.dart';

/// Pinned above the daily-log form: the running footprint estimate for what
/// the user has entered so far, straight from the server's preview endpoint
/// (never client math — honesty rule). Shows a shimmer before the first
/// result and collapses gracefully if no preview ever arrives.
class LiveTotalBar extends StatelessWidget {
  final double? totalKg;
  final Map<String, double> breakdown;

  /// True until the first preview attempt has completed.
  final bool pending;

  const LiveTotalBar({
    super.key,
    required this.totalKg,
    required this.breakdown,
    required this.pending,
  });

  static const Map<String, String> _labels = {
    'transport': 'Transport',
    'electricity': 'Electricity',
    'food': 'Food',
    'diet': 'Food',
    'homeFuels': 'Home fuels',
    'flights': 'Flights',
    'hotels': 'Hotels',
    'water': 'Water',
    'lifestyle': 'Lifestyle',
  };

  @override
  Widget build(BuildContext context) {
    final reduced = reducedMotion(context);

    final Widget child;
    if (totalKg == null && !pending) {
      // Preview unavailable (offline / server error): vanish quietly.
      child = const SizedBox.shrink();
    } else {
      final top2 = breakdown.entries.where((e) => e.value >= 0.05).toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      child = Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
            horizontal: EcoTokens.page, vertical: EcoTokens.s12),
        decoration: BoxDecoration(
          color: context.eco.surface,
          border: Border(bottom: BorderSide(color: context.eco.outline)),
        ),
        child: Semantics(
          label: totalKg == null
              ? 'Estimating your footprint'
              : 'Estimated footprint so far: '
                  '${totalKg!.toStringAsFixed(1)} kilograms CO2e',
          child: ExcludeSemantics(
            child: Row(
              children: [
                IconTile(
                  icon: Icons.eco_rounded,
                  color: context.eco.glow,
                  size: 36,
                  iconSize: 18,
                ),
                const SizedBox(width: EcoTokens.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (totalKg == null)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: EcoSkeleton(child: SkeletonLine(width: 90)),
                        )
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: totalKg),
                              duration: reduced
                                  ? Duration.zero
                                  : const Duration(milliseconds: 500),
                              curve: Curves.easeOutCubic,
                              builder: (context, v, _) => Text(
                                v.toStringAsFixed(1),
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  height: 1.1,
                                  color: context.eco.textPrimary,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 4, bottom: 1),
                              child: Text(
                                'kg CO₂e',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: context.eco.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 1),
                      Text(
                        'Estimate — updates as you log',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 11,
                          color: context.eco.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                for (final entry in top2.take(2))
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: _CategoryChip(
                      label: _labels[entry.key] ?? entry.key,
                      kg: entry.value,
                      color: EcoCategoryColors.forKey(entry.key),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return AnimatedSize(
      duration: reduced ? Duration.zero : EcoTokens.base,
      curve: EcoTokens.enter,
      child: child,
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final double kg;
  final Color color;

  const _CategoryChip({
    required this.label,
    required this.kg,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    // Chip text on a light tint: darken light category colors for AA.
    final ink = context.isDarkMode
        ? color
        : Color.lerp(color, Colors.black, 0.3)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label ${kg.toStringAsFixed(1)}',
        maxLines: 1,
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
    );
  }
}
