import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';

/// Animated counter widget for displaying stats with smooth number transitions
class AnimatedStatCounter extends StatefulWidget {
  /// The current value to display
  final int value;

  /// Label displayed below the value
  final String label;

  /// Icon displayed above the value
  final IconData icon;

  /// Color for the icon and accent elements
  final Color? color;

  /// Whether to animate value changes
  final bool animate;

  /// Animation duration
  final Duration animationDuration;

  /// Optional suffix (e.g., "pts", "%", "days")
  final String? suffix;

  /// Size variant
  final StatCounterSize size;

  const AnimatedStatCounter({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    this.color,
    this.animate = true,
    this.animationDuration = const Duration(milliseconds: 600),
    this.suffix,
    this.size = StatCounterSize.medium,
  });

  @override
  State<AnimatedStatCounter> createState() => _AnimatedStatCounterState();
}

enum StatCounterSize { small, medium, large }

class _AnimatedStatCounterState extends State<AnimatedStatCounter>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<int> _valueAnimation;
  int _previousValue = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );

    _setupAnimation();

    if (widget.animate) {
      _controller.forward();
    }
  }

  void _setupAnimation() {
    _valueAnimation = IntTween(
      begin: _previousValue,
      end: widget.value,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));
  }

  @override
  void didUpdateWidget(AnimatedStatCounter oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.value != widget.value) {
      _previousValue = oldWidget.value;
      _setupAnimation();
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.startButtonChallengesPage;
    final sizing = _getSizing();

    return AnimatedBuilder(
      animation: _valueAnimation,
      builder: (context, child) {
        final displayValue = widget.animate ? _valueAnimation.value : widget.value;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              padding: EdgeInsets.all(sizing.iconPadding),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.icon,
                size: sizing.iconSize,
                color: color,
              ),
            ),
            SizedBox(height: sizing.spacing),

            // Value with optional suffix
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$displayValue',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: sizing.valueFontSize,
                    fontWeight: FontWeight.bold,
                    color: context.signUpTextHeader,
                  ),
                ),
                if (widget.suffix != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 2, bottom: 2),
                    child: Text(
                      widget.suffix!,
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: sizing.suffixFontSize,
                        fontWeight: FontWeight.w500,
                        color: context.dashboardEcoTipText,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: sizing.spacing / 2),

            // Label
            Text(
              widget.label,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: sizing.labelFontSize,
                color: context.dashboardEcoTipText,
              ),
            ),
          ],
        );
      },
    );
  }

  _StatCounterSizing _getSizing() {
    switch (widget.size) {
      case StatCounterSize.small:
        return const _StatCounterSizing(
          iconSize: 18,
          iconPadding: 6,
          valueFontSize: 18,
          suffixFontSize: 10,
          labelFontSize: 10,
          spacing: 6,
        );
      case StatCounterSize.medium:
        return const _StatCounterSizing(
          iconSize: 24,
          iconPadding: 8,
          valueFontSize: 24,
          suffixFontSize: 12,
          labelFontSize: 12,
          spacing: 8,
        );
      case StatCounterSize.large:
        return const _StatCounterSizing(
          iconSize: 32,
          iconPadding: 12,
          valueFontSize: 36,
          suffixFontSize: 16,
          labelFontSize: 14,
          spacing: 12,
        );
    }
  }
}

class _StatCounterSizing {
  final double iconSize;
  final double iconPadding;
  final double valueFontSize;
  final double suffixFontSize;
  final double labelFontSize;
  final double spacing;

  const _StatCounterSizing({
    required this.iconSize,
    required this.iconPadding,
    required this.valueFontSize,
    required this.suffixFontSize,
    required this.labelFontSize,
    required this.spacing,
  });
}

/// Horizontal row of stat counters with consistent spacing
class StatCounterRow extends StatelessWidget {
  final List<AnimatedStatCounter> counters;
  final MainAxisAlignment alignment;

  const StatCounterRow({
    super.key,
    required this.counters,
    this.alignment = MainAxisAlignment.spaceAround,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: alignment,
      children: counters,
    );
  }
}

/// Streak counter with flame animation
class StreakCounter extends StatefulWidget {
  final int streak;
  final bool isActive;

  const StreakCounter({
    super.key,
    required this.streak,
    this.isActive = true,
  });

  @override
  State<StreakCounter> createState() => _StreakCounterState();
}

class _StreakCounterState extends State<StreakCounter>
    with SingleTickerProviderStateMixin {
  late AnimationController _flameController;
  late Animation<double> _flameAnimation;

  @override
  void initState() {
    super.initState();
    _flameController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _flameAnimation = Tween<double>(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(
        parent: _flameController,
        curve: Curves.easeInOut,
      ),
    );

    if (widget.isActive && widget.streak > 0) {
      _flameController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(StreakCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && widget.streak > 0) {
      if (!_flameController.isAnimating) {
        _flameController.repeat(reverse: true);
      }
    } else {
      _flameController.stop();
    }
  }

  @override
  void dispose() {
    _flameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final streakColor = widget.streak >= 7
        ? const Color(0xFFFF6B00) // Hot orange for 7+ day streaks
        : const Color(0xFFFF9800); // Regular orange

    return AnimatedBuilder(
      animation: _flameAnimation,
      builder: (context, child) {
        return AnimatedStatCounter(
          value: widget.streak,
          label: 'Streak',
          icon: Icons.local_fire_department,
          color: streakColor,
          suffix: widget.streak == 1 ? 'day' : 'days',
        );
      },
    );
  }
}
