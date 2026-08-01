import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/utils/motion.dart';

/// Types of celebrations
enum CelebrationType {
  dayComplete,
  milestone,
  challengeComplete,
  streakAchieved,
}

/// Full-screen celebration overlay with confetti and animations.
/// Theme-aware, respects reduced motion (card only, no confetti).
class CelebrationOverlay extends StatefulWidget {
  /// Type of celebration to show
  final CelebrationType type;

  /// Optional value to display (e.g., milestone percentage, streak days)
  final int? value;

  /// Challenge name (optional)
  final String? challengeName;

  /// Points earned (optional)
  final int? pointsEarned;

  /// Optional headline value line (e.g. "4.2 kg CO₂e today").
  final String? valueLabel;

  /// Callback when overlay is dismissed
  final VoidCallback? onDismiss;

  /// Auto-dismiss duration (null = no auto-dismiss)
  final Duration? autoDismissDuration;

  const CelebrationOverlay({
    super.key,
    required this.type,
    this.value,
    this.challengeName,
    this.pointsEarned,
    this.valueLabel,
    this.onDismiss,
    this.autoDismissDuration = const Duration(seconds: 3),
  });

  @override
  State<CelebrationOverlay> createState() => _CelebrationOverlayState();

  /// Show celebration as an overlay
  static Future<void> show(
    BuildContext context, {
    required CelebrationType type,
    int? value,
    String? challengeName,
    int? pointsEarned,
    String? valueLabel,
    Duration? autoDismissDuration = const Duration(seconds: 3),
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Celebration',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return CelebrationOverlay(
          type: type,
          value: value,
          challengeName: challengeName,
          pointsEarned: pointsEarned,
          valueLabel: valueLabel,
          autoDismissDuration: autoDismissDuration,
          onDismiss: () => Navigator.of(context).pop(),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: child,
        );
      },
    );
  }
}

class _CelebrationOverlayState extends State<CelebrationOverlay>
    with TickerProviderStateMixin {
  late AnimationController _confettiController;
  late AnimationController _contentController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late List<_ConfettiParticle> _particles;
  final math.Random _random = math.Random();
  bool _started = false;

  @override
  void initState() {
    super.initState();

    // Haptic feedback
    HapticFeedback.mediumImpact();

    // Initialize confetti
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _particles = List.generate(50, (_) => _generateParticle());

    // Initialize content animations
    _contentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.2)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.2, end: 1.0)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 40,
      ),
    ]).animate(_contentController);

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _contentController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    // Auto-dismiss
    if (widget.autoDismissDuration != null) {
      Future.delayed(widget.autoDismissDuration!, () {
        if (mounted) {
          widget.onDismiss?.call();
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Animation kickoff needs MediaQuery (reduced motion), so it lives here.
    if (_started) return;
    _started = true;
    if (reducedMotion(context)) {
      // Card appears in its final state; no confetti.
      _contentController.value = 1.0;
    } else {
      _confettiController.forward();
      _contentController.forward();
    }
  }

  _ConfettiParticle _generateParticle() {
    return _ConfettiParticle(
      x: _random.nextDouble(),
      startY: -0.1 - _random.nextDouble() * 0.2,
      size: 8 + _random.nextDouble() * 8,
      color: _confettiColors[_random.nextInt(_confettiColors.length)],
      speed: 0.3 + _random.nextDouble() * 0.4,
      wobble: _random.nextDouble() * math.pi * 2,
      wobbleSpeed: 2 + _random.nextDouble() * 3,
      rotation: _random.nextDouble() * math.pi * 2,
      rotationSpeed: (_random.nextDouble() - 0.5) * 10,
    );
  }

  static const _confettiColors = [
    Color(0xFFFF6B6B),
    Color(0xFF4ECDC4),
    Color(0xFFFFE66D),
    Color(0xFF95E1D3),
    Color(0xFFF38181),
    Color(0xFFAA96DA),
    Color(0xFFFCBAD3),
    Color(0xFF61C0BF),
  ];

  @override
  void dispose() {
    _confettiController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = _getCelebrationConfig();
    final semanticsLabel = [
      config.title,
      if (widget.valueLabel != null) widget.valueLabel!,
      config.subtitle,
      if (widget.pointsEarned != null && widget.pointsEarned! > 0)
        '${widget.pointsEarned} points earned',
    ].join('. ');

    return GestureDetector(
      onTap: widget.onDismiss,
      child: Material(
        color: Colors.transparent,
        child: Semantics(
          liveRegion: true,
          label: semanticsLabel,
          child: Stack(
            children: [
              // Confetti layer (skipped entirely under reduced motion)
              if (!reducedMotion(context))
                AnimatedBuilder(
                  animation: _confettiController,
                  builder: (context, child) {
                    return CustomPaint(
                      size: MediaQuery.of(context).size,
                      painter: _ConfettiPainter(
                        particles: _particles,
                        progress: _confettiController.value,
                      ),
                    );
                  },
                ),

              // Content layer
              Center(
                child: AnimatedBuilder(
                  animation: _contentController,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _fadeAnimation.value,
                      child: Transform.scale(
                        scale: _scaleAnimation.value,
                        child: _buildContent(context, config),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, _CelebrationConfig config) {
    final eco = context.eco;

    return Container(
      margin: const EdgeInsets.all(32),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: eco.surface,
        borderRadius: BorderRadius.circular(24),
        border: context.isDarkMode
            ? Border.all(color: Colors.white.withValues(alpha: 0.08))
            : null,
        boxShadow: [
          BoxShadow(
            color: config.color.withValues(alpha: 0.3),
            blurRadius: 30,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon in a tinted circle (replaces the old blank emoji slot)
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: config.color.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(config.icon, size: 44, color: config.color),
          ),
          const SizedBox(height: 16),

          // Title
          Text(
            config.title,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: config.color,
            ),
            textAlign: TextAlign.center,
          ),

          // Headline value (e.g. "4.2 kg CO₂e today")
          if (widget.valueLabel != null) ...[
            const SizedBox(height: 6),
            Text(
              widget.valueLabel!,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: eco.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 8),

          // Subtitle
          Text(
            config.subtitle,
            style: TextStyle(
              fontSize: 16,
              color: eco.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),

          // Points earned
          if (widget.pointsEarned != null && widget.pointsEarned! > 0) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD700).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.stars_rounded,
                    color: Color(0xFFFFD700),
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '+${widget.pointsEarned} pts',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: context.isDarkMode
                          ? const Color(0xFFFFD700)
                          : const Color(0xFFB8860B),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),

          // Dismiss hint
          Text(
            'Tap anywhere to continue',
            style: TextStyle(
              fontSize: 12,
              color: eco.textSecondary.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  _CelebrationConfig _getCelebrationConfig() {
    switch (widget.type) {
      case CelebrationType.dayComplete:
        return _CelebrationConfig(
          icon: Icons.eco_rounded,
          title: 'Day logged!',
          subtitle: 'Great job staying on track!',
          color: const Color(0xFF4CAF50),
        );
      case CelebrationType.milestone:
        final percent = widget.value ?? 50;
        return _CelebrationConfig(
          icon: Icons.flag_rounded,
          title: '$percent% Milestone!',
          subtitle: 'You\'re making amazing progress!',
          color: const Color(0xFF2196F3),
        );
      case CelebrationType.challengeComplete:
        return _CelebrationConfig(
          icon: Icons.emoji_events_rounded,
          title: 'Challenge Complete!',
          subtitle: widget.challengeName ?? 'Congratulations on finishing!',
          color: const Color(0xFFFF9800),
        );
      case CelebrationType.streakAchieved:
        final days = widget.value ?? 7;
        return _CelebrationConfig(
          icon: Icons.local_fire_department_rounded,
          title: '$days Day Streak!',
          subtitle: 'You\'re on fire! Keep it up!',
          color: const Color(0xFFFF5722),
        );
    }
  }
}

class _CelebrationConfig {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  _CelebrationConfig({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });
}

class _ConfettiParticle {
  final double x;
  final double startY;
  final double size;
  final Color color;
  final double speed;
  final double wobble;
  final double wobbleSpeed;
  final double rotation;
  final double rotationSpeed;

  _ConfettiParticle({
    required this.x,
    required this.startY,
    required this.size,
    required this.color,
    required this.speed,
    required this.wobble,
    required this.wobbleSpeed,
    required this.rotation,
    required this.rotationSpeed,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  _ConfettiPainter({
    required this.particles,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final particle in particles) {
      final y = particle.startY + progress * particle.speed * 1.5;
      if (y > 1.2) continue;

      final wobbleOffset =
          math.sin(progress * particle.wobbleSpeed + particle.wobble) * 0.05;
      final x = particle.x + wobbleOffset;
      final rotation = particle.rotation + progress * particle.rotationSpeed;

      final paint = Paint()
        ..color = particle.color.withValues(alpha: 1.0 - progress * 0.5)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(x * size.width, y * size.height);
      canvas.rotate(rotation);

      // Draw confetti shape (rectangle)
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: particle.size,
        height: particle.size * 0.6,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        paint,
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
