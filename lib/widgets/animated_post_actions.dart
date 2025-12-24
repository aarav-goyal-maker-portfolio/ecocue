import 'dart:math' as math;
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Animated like button with heart pop, particles, and count animation
class AnimatedLikeButton extends StatefulWidget {
  final bool isLiked;
  final int likeCount;
  final VoidCallback onTap;

  const AnimatedLikeButton({
    super.key,
    required this.isLiked,
    required this.likeCount,
    required this.onTap,
  });

  @override
  State<AnimatedLikeButton> createState() => _AnimatedLikeButtonState();
}

class _AnimatedLikeButtonState extends State<AnimatedLikeButton>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late AnimationController _particleController;
  late AnimationController _countController;

  late Animation<double> _scaleAnimation;
  late Animation<double> _particleAnimation;
  late Animation<double> _countSlideAnimation;
  late Animation<double> _countOpacityAnimation;

  bool _previousLikedState = false;
  int _previousCount = 0;

  @override
  void initState() {
    super.initState();
    _previousLikedState = widget.isLiked;
    _previousCount = widget.likeCount;
    _setupAnimations();
  }

  void _setupAnimations() {
    // Scale animation for heart pop
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.8).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 15,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.8, end: 1.3).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.3, end: 1.0).chain(CurveTween(curve: Curves.elasticOut)),
        weight: 50,
      ),
    ]).animate(_scaleController);

    // Particle burst animation
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _particleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _particleController, curve: Curves.easeOut),
    );

    // Count animation
    _countController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _countSlideAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _countController, curve: Curves.easeOutCubic),
    );

    _countOpacityAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 60),
    ]).animate(_countController);
  }

  @override
  void didUpdateWidget(AnimatedLikeButton oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isLiked != _previousLikedState) {
      if (widget.isLiked) {
        // Liking - play full animation
        _scaleController.forward(from: 0);
        _particleController.forward(from: 0);
        HapticFeedback.lightImpact();
      } else {
        // Unliking - subtle animation
        _scaleController.forward(from: 0.5);
      }
      _previousLikedState = widget.isLiked;
    }

    if (widget.likeCount != _previousCount) {
      _countController.forward(from: 0);
      _previousCount = widget.likeCount;
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _particleController.dispose();
    _countController.dispose();
    super.dispose();
  }

  void _handleTap() {
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Heart with particles
            SizedBox(
              width: 32,
              height: 32,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Particle burst
                  if (widget.isLiked)
                    AnimatedBuilder(
                      animation: _particleController,
                      builder: (context, child) {
                        return CustomPaint(
                          size: const Size(32, 32),
                          painter: _ParticlePainter(
                            progress: _particleAnimation.value,
                            color: AppColors.postLikedColor,
                          ),
                        );
                      },
                    ),
                  // Heart icon
                  AnimatedBuilder(
                    animation: _scaleController,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _scaleAnimation.value,
                        child: Icon(
                          widget.isLiked ? Icons.favorite : Icons.favorite_border,
                          color: widget.isLiked
                              ? AppColors.postLikedColor
                              : AppColors.postButtonsColors,
                          size: 22,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            // Animated count - only apply transform when animating
            AnimatedBuilder(
              animation: _countController,
              builder: (context, child) {
                final isAnimating = _countController.isAnimating;
                return Opacity(
                  opacity: isAnimating ? _countOpacityAnimation.value : 1.0,
                  child: Transform.translate(
                    offset: isAnimating
                        ? Offset(
                            0,
                            widget.likeCount > _previousCount
                                ? -8 * (1 - _countSlideAnimation.value)
                                : 8 * (1 - _countSlideAnimation.value),
                          )
                        : Offset.zero,
                    child: Text(
                      widget.likeCount.toString(),
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        color: AppColors.postButtonsColors,
                        fontSize: 14,
                        fontWeight: widget.isLiked ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Particle painter for like burst effect
class _ParticlePainter extends CustomPainter {
  final double progress;
  final Color color;

  _ParticlePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0 || progress == 1) return;

    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color.withValues(alpha: (1 - progress) * 0.8)
      ..style = PaintingStyle.fill;

    // Draw 8 particles radiating outward
    for (int i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4);
      final distance = 12 + (progress * 18);
      final particleSize = 3.0 * (1 - progress);

      final particleCenter = Offset(
        center.dx + distance * math.cos(angle),
        center.dy + distance * math.sin(angle),
      );

      canvas.drawCircle(particleCenter, particleSize, paint);
    }

    // Draw expanding ring
    final ringPaint = Paint()
      ..color = color.withValues(alpha: (1 - progress) * 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * (1 - progress);

    canvas.drawCircle(center, 8 + (progress * 16), ringPaint);
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

/// Animated comment button with bounce effect
class AnimatedCommentButton extends StatefulWidget {
  final int commentCount;
  final VoidCallback onTap;

  const AnimatedCommentButton({
    super.key,
    required this.commentCount,
    required this.onTap,
  });

  @override
  State<AnimatedCommentButton> createState() => _AnimatedCommentButtonState();
}

class _AnimatedCommentButtonState extends State<AnimatedCommentButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.9).chain(CurveTween(curve: Curves.easeIn)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.9, end: 1.05).chain(CurveTween(curve: Curves.easeOut)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.05, end: 1.0).chain(CurveTween(curve: Curves.easeOut)),
        weight: 20,
      ),
    ]).animate(_controller);

    _rotateAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: -0.05),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(begin: -0.05, end: 0.0),
        weight: 50,
      ),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    _controller.forward(from: 0);
    HapticFeedback.selectionClick();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Transform.rotate(
                    angle: _rotateAnimation.value,
                    child: FaIcon(
                      FontAwesomeIcons.comment,
                      color: AppColors.postButtonsColors,
                      size: 19,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(width: 6),
            Text(
              widget.commentCount.toString(),
              style: TextStyle(
                fontFamily: 'Lexend',
                color: AppColors.postButtonsColors,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated share button with ripple effect
class AnimatedShareButton extends StatefulWidget {
  final int shareCount;
  final VoidCallback? onTap;

  const AnimatedShareButton({
    super.key,
    required this.shareCount,
    this.onTap,
  });

  @override
  State<AnimatedShareButton> createState() => _AnimatedShareButtonState();
}

class _AnimatedShareButtonState extends State<AnimatedShareButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _translateAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.85),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.85, end: 1.1),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.1, end: 1.0),
        weight: 30,
      ),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _translateAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: -3.0),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: -3.0, end: 3.0),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 3.0, end: 0.0),
        weight: 30,
      ),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    _controller.forward(from: 0);
    HapticFeedback.selectionClick();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(_translateAnimation.value, -_translateAnimation.value * 0.5),
                  child: Transform.scale(
                    scale: _scaleAnimation.value,
                    child: FaIcon(
                      FontAwesomeIcons.paperPlane,
                      color: AppColors.postButtonsColors,
                      size: 19,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(width: 6),
            Text(
              widget.shareCount.toString(),
              style: TextStyle(
                fontFamily: 'Lexend',
                color: AppColors.postButtonsColors,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated post card wrapper with entrance animation
class AnimatedPostCard extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration delay;

  const AnimatedPostCard({
    super.key,
    required this.child,
    required this.index,
    this.delay = const Duration(milliseconds: 50),
  });

  @override
  State<AnimatedPostCard> createState() => _AnimatedPostCardState();
}

class _AnimatedPostCardState extends State<AnimatedPostCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    // Staggered start based on index
    Future.delayed(widget.delay * widget.index, () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: widget.child,
          ),
        );
      },
    );
  }
}

/// Double-tap to like overlay effect
class DoubleTapLikeOverlay extends StatefulWidget {
  final Widget child;
  final bool isLiked;
  final VoidCallback onDoubleTap;

  const DoubleTapLikeOverlay({
    super.key,
    required this.child,
    required this.isLiked,
    required this.onDoubleTap,
  });

  @override
  State<DoubleTapLikeOverlay> createState() => _DoubleTapLikeOverlayState();
}

class _DoubleTapLikeOverlayState extends State<DoubleTapLikeOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  bool _showHeart = false;
  Offset _tapPosition = Offset.zero;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.2).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.2, end: 1.0),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.0),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0),
        weight: 20,
      ),
    ]).animate(_controller);

    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 30),
    ]).animate(_controller);

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _showHeart = false);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDoubleTap(TapDownDetails details) {
    if (!widget.isLiked) {
      setState(() {
        _showHeart = true;
        _tapPosition = details.localPosition;
      });
      _controller.forward(from: 0);
      HapticFeedback.mediumImpact();
    }
    widget.onDoubleTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: _handleDoubleTap,
      onDoubleTap: () {}, // Required for onDoubleTapDown to work
      child: Stack(
        children: [
          widget.child,
          if (_showHeart)
            Positioned(
              left: _tapPosition.dx - 40,
              top: _tapPosition.dy - 40,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Opacity(
                    opacity: _opacityAnimation.value,
                    child: Transform.scale(
                      scale: _scaleAnimation.value,
                      child: const Icon(
                        Icons.favorite,
                        color: AppColors.postLikedColor,
                        size: 80,
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
