import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/climate_news_models.dart';
import 'package:url_launcher/url_launcher.dart';

/// Horizontal scroll card for climate news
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

    return GestureDetector(
      onTap: onTap ?? () => _launchArticle(article.url),
      child: Container(
        width: cardWidth,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: context.trackCardBackground,
          border: Border.all(color: context.trackCardBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image section
              _buildImageSection(context),

              // Content section
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Source and time row
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            article.source,
                            style: const TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF4CAF50),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          article.timeAgo,
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 11,
                            color: context.dashboardEcoTipText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Title
                    Text(
                      article.title,
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.signUpTextHeader,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),

                    // Description
                    if (article.description.isNotEmpty)
                      Text(
                        article.description,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          color: context.dashboardEcoTipText,
                          height: 1.4,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection(BuildContext context) {
    if (article.imageUrl != null && article.imageUrl!.isNotEmpty) {
      return SizedBox(
        height: 120,
        width: double.infinity,
        child: Image.network(
          article.imageUrl!,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              color: context.imageFallbackGradientColor3,
              child: const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return _buildPlaceholderImage(context);
          },
        ),
      );
    }
    return _buildPlaceholderImage(context);
  }

  Widget _buildPlaceholderImage(BuildContext context) {
    return Container(
      height: 120,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.imageFallbackGradientColor1,
            context.imageFallbackGradientColor2,
            context.imageFallbackGradientColor3,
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
          color: context.trackCardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.trackCardBorder),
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
                      fontFamily: 'Lexend',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.signUpTextHeader,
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
                            fontFamily: 'Lexend',
                            fontSize: 11,
                            color: context.dashboardEcoTipText,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        ' • ',
                        style: TextStyle(
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                      Text(
                        article.timeAgo,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 11,
                          color: context.dashboardEcoTipText,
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
              color: context.dashboardEcoTipText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail(BuildContext context) {
    if (article.imageUrl != null && article.imageUrl!.isNotEmpty) {
      return Image.network(
        article.imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildPlaceholderThumbnail(context);
        },
      );
    }
    return _buildPlaceholderThumbnail(context);
  }

  Widget _buildPlaceholderThumbnail(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            context.imageFallbackGradientColor1,
            context.imageFallbackGradientColor3,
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
