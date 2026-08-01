import 'package:flutter/material.dart';

import 'package:ecohealth/constants/eco_tokens.dart';

/// The rounded icon-in-tinted-box motif used by dashboard row cards
/// (quick log, leaderboard, digest) — extracted once.
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double radius;

  const IconTile({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
    this.iconSize = 22,
    this.radius = EcoTokens.rChip,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}
