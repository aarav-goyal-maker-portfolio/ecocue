import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';

class CachedProfileImage extends StatelessWidget {
  final String? imageUrl;
  final double size;
  final String fallbackInitial;
  final BoxFit fit;
  final bool showBorder;
  final Color? borderColor;
  final double borderWidth;

  const CachedProfileImage({
    super.key,
    this.imageUrl,
    required this.size,
    this.fallbackInitial = 'U',
    this.fit = BoxFit.cover,
    this.showBorder = false,
    this.borderColor,
    this.borderWidth = 2.0,
  });

  @override
  Widget build(BuildContext context) {
    // SizedBox enforces tight constraints that cannot be overridden by parent Row/Column
    return SizedBox(
      width: size,
      height: size,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: showBorder
              ? Border.all(
                  color: borderColor ?? context.ecoPointsGlow.withValues(alpha: 0.5),
                  width: borderWidth,
                )
              : null,
        ),
        child: ClipOval(
          child: _buildImage(context),
        ),
      ),
    );
  }

  Widget _buildImage(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return _buildFallback(context);
    }

    return CachedNetworkImage(
      imageUrl: imageUrl!,
      width: size,
      height: size,
      fit: fit,
      memCacheWidth: (size * 2).toInt(),
      memCacheHeight: (size * 2).toInt(),
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholderFadeInDuration: Duration.zero,
      // Show fallback avatar while loading instead of spinner
      placeholder: (context, url) => _buildFallback(context),
      errorWidget: (context, url, error) => _buildFallback(context),
    );
  }

  Widget _buildFallback(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.registerAndGoogleButtonColor.withValues(alpha: 0.7),
            context.registerAndGoogleButtonColor,
          ],
        ),
      ),
      child: Center(
        child: Text(
          fallbackInitial.isNotEmpty ? fallbackInitial[0].toUpperCase() : 'U',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.4,
            fontWeight: FontWeight.bold,
            fontFamily: 'Lexend',
          ),
        ),
      ),
    );
  }
}
