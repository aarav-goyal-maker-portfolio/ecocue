import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/utils/motion.dart';
import 'package:ecohealth/widgets/common/eco_card.dart';
import 'package:ecohealth/widgets/common/icon_tile.dart';
import 'package:ecohealth/widgets/common/skeleton.dart';

/// EcoPoints + streak stat tiles, replacing the old banner. The points tile
/// opens the leaderboard; the streak tile carries the freeze count and the
/// community-post streak so no data from the banner is lost.
class StatTileRow extends StatelessWidget {
  const StatTileRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<EcoPointsProvider>(
      builder: (context, provider, child) {
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatTile(
                  icon: Icons.eco_rounded,
                  iconColor: context.eco.glow,
                  value: provider.currentPoints,
                  label: 'EcoPoints',
                  isLoading: provider.isLoading,
                  showChevron: true,
                  semanticLabel:
                      '${provider.currentPoints} EcoPoints. Tap to open the leaderboard.',
                  onTap: () => context.push('/leaderboard'),
                ),
              ),
              const SizedBox(width: EcoTokens.s12),
              Expanded(
                child: _StatTile(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: context.eco.warning,
                  value: provider.dailyLogStreak,
                  label: 'Day streak',
                  isLoading: provider.isLoading,
                  semanticLabel:
                      '${provider.dailyLogStreak} day logging streak.'
                      '${provider.streakFreezes > 0 ? ' ${provider.streakFreezes} streak freezes ready.' : ''}'
                      '${provider.communityPostStreak > 0 ? ' ${provider.communityPostStreak} day post streak.' : ''}',
                  extras: [
                    if (provider.streakFreezes > 0)
                      _MiniBadge(
                        icon: Icons.ac_unit_rounded,
                        color: const Color(0xFF4FC3F7),
                        text: '${provider.streakFreezes}',
                      ),
                    if (provider.communityPostStreak > 0)
                      _MiniBadge(
                        icon: Icons.forum_rounded,
                        color: context.eco.accent,
                        text: '${provider.communityPostStreak}',
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final int value;
  final String label;
  final bool isLoading;
  final bool showChevron;
  final String semanticLabel;
  final VoidCallback? onTap;
  final List<Widget> extras;

  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    required this.isLoading,
    required this.semanticLabel,
    this.showChevron = false,
    this.onTap,
    this.extras = const [],
  });

  @override
  Widget build(BuildContext context) {
    return EcoCard(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: ExcludeSemantics(
        child: Row(
          children: [
            IconTile(icon: icon, color: iconColor, size: 40, iconSize: 20),
            const SizedBox(width: EcoTokens.s12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  isLoading
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 5),
                          child: SkeletonLine(width: 48),
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: reducedMotion(context)
                              ? Text('$value', style: _valueStyle(context))
                              : TweenAnimationBuilder<double>(
                                  tween: Tween(
                                      begin: 0, end: value.toDouble()),
                                  duration: const Duration(milliseconds: 800),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, v, _) => Text(
                                    '${v.round()}',
                                    style: _valueStyle(context),
                                  ),
                                ),
                        ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 12,
                            color: context.eco.textSecondary,
                          ),
                        ),
                      ),
                      ...extras.map((e) => Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: e,
                          )),
                    ],
                  ),
                ],
              ),
            ),
            if (showChevron)
              Icon(Icons.chevron_right_rounded,
                  size: 18, color: context.eco.textSecondary),
          ],
        ),
      ),
    );
  }

  TextStyle _valueStyle(BuildContext context) => TextStyle(
        fontFamily: 'Lexend',
        fontSize: 22,
        fontWeight: FontWeight.w800,
        height: 1.1,
        color: context.eco.textPrimary,
      );
}

class _MiniBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _MiniBadge({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 2),
        Text(
          text,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
