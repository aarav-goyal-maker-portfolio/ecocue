import 'dart:async';

import 'package:flutter/material.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/utils/motion.dart';
import 'package:ecohealth/widgets/common/eco_card.dart';
import 'package:ecohealth/widgets/common/section_header.dart';
import 'package:ecohealth/widgets/common/skeleton.dart';
import 'package:ecohealth/widgets/common/stripe_texture.dart';
import 'package:ecohealth/widgets/dashboard/tip_detail_sheet.dart';

/// Today's tips carousel. Keeps the proven behavior (auto-advance every 8s,
/// pause on swipe, resume 10s after the last touch) and owns its own
/// timers/controller. Cards draw from [EcoCategoryColors] — the canonical
/// palette — replacing the legacy private gradient map.
class EcoTipsCarousel extends StatefulWidget {
  final List<MapEntry<String, String>> tips;
  final bool isLoading;
  final String tipId;

  /// Whether today's tip set is already marked done (server `isRead`).
  final bool tipDone;
  final VoidCallback? onTipDone;

  const EcoTipsCarousel({
    super.key,
    required this.tips,
    required this.isLoading,
    required this.tipId,
    this.tipDone = false,
    this.onTipDone,
  });

  @override
  State<EcoTipsCarousel> createState() => _EcoTipsCarouselState();
}

class _EcoTipsCarouselState extends State<EcoTipsCarousel> {
  final PageController _controller = PageController(viewportFraction: 0.92);
  int _currentIndex = 0;
  Timer? _autoScrollTimer;
  Timer? _resumeTimer;
  bool _isUserSwiping = false;

  List<MapEntry<String, String>> get _tips =>
      widget.tips.take(4).toList(growable: false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startAutoScroll();
  }

  @override
  void didUpdateWidget(EcoTipsCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Compare content, not identity — the parent builds a fresh list every
    // rebuild and identity comparison would restart the timer each time.
    if (!_sameTips(oldWidget.tips, widget.tips)) _startAutoScroll();
  }

  static bool _sameTips(
      List<MapEntry<String, String>> a, List<MapEntry<String, String>> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].key != b[i].key || a[i].value != b[i].value) return false;
    }
    return true;
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    if (_tips.length <= 1 || reducedMotion(context)) return;

    _autoScrollTimer = Timer.periodic(const Duration(seconds: 8), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_isUserSwiping || !_controller.hasClients) return;
      final nextIndex = (_currentIndex + 1) % _tips.length;
      _controller.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  void _onUserSwipeStart() {
    _isUserSwiping = true;
    _resumeTimer?.cancel();
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
  }

  void _onUserSwipeEnd() {
    _isUserSwiping = false;
    _resumeTimer?.cancel();
    _resumeTimer = Timer(const Duration(seconds: 10), () {
      if (mounted) _startAutoScroll();
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _resumeTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tips = _tips;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: "Today's tips",
          trailing: tips.isEmpty
              ? null
              : Row(
                  children: List.generate(
                    tips.length,
                    (index) => Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _currentIndex == index
                            ? EcoCategoryColors.forKey(tips[index].key)
                            : context.eco.textSecondary
                                .withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                ),
        ),
        if (widget.isLoading)
          const EcoSkeleton(child: SkeletonCard(height: 190))
        else if (tips.isEmpty)
          _emptyCard(context)
        else
          SizedBox(
            height: 190,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.depth != 0) return false;
                if (notification is ScrollStartNotification) {
                  if (notification.dragDetails != null) _onUserSwipeStart();
                } else if (notification is ScrollEndNotification) {
                  _onUserSwipeEnd();
                }
                return false;
              },
              child: PageView.builder(
                controller: _controller,
                padEnds: false,
                itemCount: tips.length,
                onPageChanged: (index) =>
                    setState(() => _currentIndex = index),
                itemBuilder: (context, index) =>
                    _tipCard(context, tips[index]),
              ),
            ),
          ),
      ],
    );
  }

  Widget _tipCard(BuildContext context, MapEntry<String, String> tipEntry) {
    final category = tipEntry.key;
    final message = tipEntry.value;
    final base = EcoCategoryColors.forKey(category);
    // Darkened stops keep white text at AA even for the light categories
    // (electricity amber, lifestyle cyan).
    final top = Color.lerp(base, Colors.black, 0.35)!;
    final bottom = Color.lerp(base, Colors.black, 0.62)!;

    return Padding(
      padding: const EdgeInsets.only(right: EcoTokens.s12),
      child: EcoCard.hero(
        radius: EcoTokens.rCardLarge,
        padding: EdgeInsets.zero,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top, bottom],
        ),
        shadowTint: context.isDarkMode ? base : bottom,
        onTap: () => showTipDetailSheet(
          context,
          TipDetail(
            category: category,
            text: message,
            tipId: widget.tipId,
            color: Color.lerp(
                base, Colors.black, context.isDarkMode ? 0.0 : 0.25)!,
            icon: _categoryIcon(category),
            initiallyDone: widget.tipDone,
          ),
          onMarkedDone: widget.onTipDone,
        ),
        semanticLabel: '$category tip: $message. Tap to read more.',
        child: ExcludeSemantics(
          child: Stack(
            children: [
              const Positioned.fill(
                child: StripeTexture(color: Color(0x0AFFFFFF)),
              ),
              Padding(
                padding: const EdgeInsets.all(EcoTokens.s20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius:
                                BorderRadius.circular(EcoTokens.rChip),
                          ),
                          child: Icon(
                            _categoryIcon(category),
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: EcoTokens.s12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: EcoTokens.s12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            category.toUpperCase(),
                            style: const TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: EcoTokens.s12),
                    Expanded(
                      child: Text(
                        message,
                        style: const TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                          height: 1.5,
                        ),
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: EcoTokens.s4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.tipDone) ...[
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          widget.tipDone ? 'Done today' : 'Read more',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                        if (!widget.tipDone)
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                      ],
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

  Widget _emptyCard(BuildContext context) {
    return EcoCard(
      radius: EcoTokens.rCardLarge,
      padding: const EdgeInsets.all(EcoTokens.s24),
      child: Column(
        children: [
          Icon(
            Icons.eco_rounded,
            size: 40,
            color: context.eco.glow.withValues(alpha: 0.7),
          ),
          const SizedBox(height: EcoTokens.s12),
          Text(
            'No tips available',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: context.eco.textPrimary,
            ),
          ),
          const SizedBox(height: EcoTokens.s4),
          Text(
            'Check back tomorrow for fresh eco tips',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12.5,
              color: context.eco.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  static IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'transport':
      case 'transportation':
        return Icons.directions_car_rounded;
      case 'lifestyle':
        return Icons.eco_rounded;
      case 'energy':
      case 'electricity':
        return Icons.flash_on_rounded;
      case 'diet':
      case 'food':
        return Icons.restaurant_rounded;
      case 'water':
        return Icons.water_drop_rounded;
      case 'waste':
        return Icons.recycling_rounded;
      default:
        return Icons.lightbulb_rounded;
    }
  }
}
