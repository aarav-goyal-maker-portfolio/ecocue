import 'package:flutter/material.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';

/// Dashboard/section title row: themed title on the left, optional trailing
/// widget (page dots, "View all", a chip) on the right.
class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.padding = const EdgeInsets.only(bottom: EcoTokens.s16),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.eco.textPrimary,
                  ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
