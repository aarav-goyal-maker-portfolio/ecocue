import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/climate_news_models.dart';
import 'package:url_launcher/url_launcher.dart';

/// Horizontal scroll card for climate news: image with a gradient-scrim
/// caption (source + age) up top, title and description below.
class ClimateNewsCard extends StatelessWidget {
  final ClimateNewsArticle article;
  final VoidCallback? onTap;
  final double? width;

  const ClimateNewsCard({
    super.key,
    required this.article,
    this.onTap,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final cardWidth = width ?? 280.0;

    return Semantics(
      button: true,
      label:
          '${article.source} article, ${article.timeAgo}: ${article.title}. Asks before opening in browser.',
      child: GestureDetector(
        onTap: onTap ?? () => _confirmAndLaunch(context),
        child: Container(
          width: cardWidth,
          margin: const EdgeInsets.only(right: EcoTokens.s16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(EcoTokens.rCard),
            color: context.eco.surface,
            border: Border.all(color: context.eco.outline),
            boxShadow: EcoShadows.card(context),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(EcoTokens.rCard),
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildImageSection(context),
                  Padding(
                    padding: const EdgeInsets.all(EcoTokens.s12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          article.title,
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.eco.textPrimary,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (article.description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            article.description,
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 12,
                              color: context.eco.textSecondary,
                              height: 1.4,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection(BuildContext context) {
    final hasImage =
        article.imageUrl != null && article.imageUrl!.isNotEmpty;

    return SizedBox(
      height: 132,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasImage)
            CachedNetworkImage(
              imageUrl: article.imageUrl!,
              fit: BoxFit.cover,
              // 280dp card at ~2x — keeps decode cost off the scroll.
              memCacheWidth: 560,
              fadeInDuration: const Duration(milliseconds: 200),
              placeholder: (context, url) =>
                  Container(color: context.eco.surfaceAlt),
              errorWidget: (context, url, error) =>
                  _placeholderImage(context),
            )
          else
            _placeholderImage(context),
          // Scrim caption: source + age over the image.
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                  EcoTokens.s12, EcoTokens.s20, EcoTokens.s12, EcoTokens.s8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0),
                    Colors.black.withValues(alpha: 0.55),
                  ],
                ),
              ),
              child: Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        article.source,
                        style: const TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    article.timeAgo,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholderImage(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.eco.surfaceAlt,
            context.eco.glow.withValues(alpha: 0.30),
            context.eco.accent.withValues(alpha: 0.85),
          ],
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.eco_rounded,
          size: 40,
          color: Colors.white,
        ),
      ),
    );
  }

  /// Horizontal rails invite accidental taps mid-scroll, so confirm before
  /// yanking the user out to the browser.
  Future<void> _confirmAndLaunch(BuildContext context) async {
    if (article.url.isEmpty) return;
    final open = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Open on ${article.source}?',
          style: const TextStyle(fontFamily: 'Lexend'),
        ),
        content: Text(
          '“${article.title}”\n\nThis opens the article in your browser.',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 14,
            height: 1.5,
            color: context.eco.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: context.eco.accent,
              foregroundColor: context.eco.onAccent,
            ),
            child: const Text('Open'),
          ),
        ],
      ),
    );
    if (open == true) await _launchArticle(article.url);
  }

  Future<void> _launchArticle(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

/// Compact list item for climate news (for vertical lists)
class CompactClimateNewsItem extends StatelessWidget {
  final ClimateNewsArticle article;
  final VoidCallback? onTap;

  const CompactClimateNewsItem({
    super.key,
    required this.article,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => _launchArticle(article.url),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.eco.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.eco.outline),
        ),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 70,
                height: 70,
                child: _buildThumbnail(context),
              ),
            ),
            const SizedBox(width: 12),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.eco.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          article.source,
                          style: TextStyle(
                            fontSize: 11,
                            color: context.eco.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        ' • ',
                        style: TextStyle(
                          color: context.eco.textSecondary,
                        ),
                      ),
                      Text(
                        article.timeAgo,
                        style: TextStyle(
                          fontSize: 11,
                          color: context.eco.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Arrow
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: context.eco.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail(BuildContext context) {
    if (article.imageUrl != null && article.imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: article.imageUrl!,
        fit: BoxFit.cover,
        memCacheWidth: 140,
        errorWidget: (context, url, error) =>
            _buildPlaceholderThumbnail(context),
      );
    }
    return _buildPlaceholderThumbnail(context);
  }

  Widget _buildPlaceholderThumbnail(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            context.eco.surfaceAlt,
            context.eco.accent.withValues(alpha: 0.85),
          ],
        ),
      ),
      child: const Center(
        child: Icon(Icons.eco_rounded, color: Colors.white, size: 24),
      ),
    );
  }

  Future<void> _launchArticle(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
