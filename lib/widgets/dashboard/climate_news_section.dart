import 'package:flutter/material.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/climate_news_models.dart';
import 'package:ecohealth/widgets/climate_news_card.dart';
import 'package:ecohealth/widgets/common/eco_card.dart';
import 'package:ecohealth/widgets/common/section_header.dart';
import 'package:ecohealth/widgets/common/skeleton.dart';

/// Climate news rail: header + horizontally scrolling cards, with a
/// skeleton row while loading and an honest placeholder when empty.
class ClimateNewsSection extends StatelessWidget {
  final List<ClimateNewsArticle> articles;
  final bool isLoading;

  const ClimateNewsSection({
    super.key,
    required this.articles,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Climate news'),
        if (isLoading)
          SizedBox(
            height: 250,
            child: EcoSkeleton(
              child: Row(
                children: const [
                  Expanded(child: SkeletonBox(height: 250)),
                  SizedBox(width: EcoTokens.s16),
                  Expanded(child: SkeletonBox(height: 250)),
                ],
              ),
            ),
          )
        else if (articles.isEmpty)
          _placeholder(context)
        else
          SizedBox(
            height: 250,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: articles.length.clamp(0, 5),
              itemBuilder: (context, index) =>
                  ClimateNewsCard(article: articles[index]),
            ),
          ),
      ],
    );
  }

  Widget _placeholder(BuildContext context) {
    return EcoCard(
      padding: const EdgeInsets.all(EcoTokens.s24),
      child: Column(
        children: [
          Icon(
            Icons.newspaper_rounded,
            size: 40,
            color: context.eco.textSecondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: EcoTokens.s12),
          Text(
            'Climate news coming soon',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.eco.textPrimary,
            ),
          ),
          const SizedBox(height: EcoTokens.s4),
          Text(
            'Stay tuned for the latest environmental updates',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              color: context.eco.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
