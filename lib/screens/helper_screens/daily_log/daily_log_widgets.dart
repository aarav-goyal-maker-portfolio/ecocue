import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Shared building blocks for the daily-log sections, ported from the old
/// monolithic page. The accent is EcoColors.glow — the same values the old
/// inline `accentColor` getter produced.

InputDecoration dailyLogFieldDecoration(
  BuildContext context, {
  String? label,
  String? hint,
  bool isDark = false,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: TextStyle(
      fontSize: 14,
      color: context.eco.textBody.withValues(alpha: 0.6),
    ),
    hintStyle: TextStyle(color: context.eco.textBody.withValues(alpha: 0.4)),
    filled: true,
    fillColor:
        isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.withValues(alpha: 0.1),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide.none,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  );
}

BoxDecoration dailyLogCardDecoration(BuildContext context, bool isDark) {
  return BoxDecoration(
    color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(
      color:
          isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.2),
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.03),
        blurRadius: 10,
        offset: const Offset(0, 2),
      ),
    ],
  );
}

class DailyLogSectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  /// Category color for the icon tile (EcoCategoryColors); defaults to the
  /// brand glow.
  final Color? color;
  final bool optional;
  final int index;
  final Widget? trailing;

  const DailyLogSectionHeader({
    super.key,
    required this.title,
    required this.icon,
    this.color,
    this.optional = false,
    this.index = 0,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final accent = color ?? context.eco.glow;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: accent),
        ).animate().scale(
            delay: (50 * index).ms, duration: 300.ms, curve: Curves.elasticOut),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: context.eco.textBody,
            ),
          ),
        ),
        if (optional)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: context.eco.textBody.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Optional',
              style: TextStyle(
                fontSize: 11,
                color: context.eco.textBody.withValues(alpha: 0.6),
              ),
            ),
          ).animate().fadeIn(delay: (100 * index).ms),
        if (trailing != null) trailing!,
      ],
    ).animate().fadeIn(delay: (30 * index).ms).slideX(begin: -0.05);
  }
}

class LevelSelector extends StatelessWidget {
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final bool isDark;

  const LevelSelector({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final accent = context.eco.glow;
    const levels = ['low', 'typical', 'high'];
    const labels = ['Low', 'Typical', 'High'];
    const icons = [
      Icons.arrow_downward_rounded,
      Icons.remove_rounded,
      Icons.arrow_upward_rounded,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: context.eco.textBody.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: List.generate(3, (index) {
            final isSelected = value == levels[index];
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(levels[index]);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  margin: EdgeInsets.only(right: index < 2 ? 10 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? accent.withValues(alpha: 0.15)
                        : isDark
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? accent
                          : isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : Colors.grey.withValues(alpha: 0.2),
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedScale(
                        scale: isSelected ? 1.0 : 0.8,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          icons[index],
                          size: 16,
                          color: isSelected
                              ? accent
                              : context.eco.textBody.withValues(alpha: 0.4),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        labels[index],
                        style: TextStyle(
                          fontSize: 14,
                          color: isSelected
                              ? accent
                              : context.eco.textBody.withValues(alpha: 0.8),
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ).animate().fadeIn(delay: (50 * index).ms).slideX(begin: 0.1);
          }),
        ),
      ],
    );
  }
}

class EcoStepper extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final bool isDark;
  final bool compact;
  final bool inline;

  const EcoStepper({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.isDark,
    this.compact = false,
    this.inline = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = context.eco.glow;
    final stepperWidget = Container(
      padding: EdgeInsets.symmetric(
          horizontal: compact ? 4 : 8, vertical: compact ? 4 : 6),
      decoration: BoxDecoration(
        color:
            isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: inline ? MainAxisSize.min : MainAxisSize.max,
        children: [
          StepperButton(
            icon: Icons.remove,
            enabled: value > min,
            compact: compact,
            accentColor: accent,
            disabledColor: context.eco.textBody.withValues(alpha: 0.3),
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(value - 1);
            },
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: inline ? 16 : 8),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Text(
                '$value',
                key: ValueKey(value),
                style: TextStyle(
                  fontSize: compact ? 14 : 16,
                  fontWeight: FontWeight.w600,
                  color: context.eco.textBody,
                ),
              ),
            ),
          ),
          StepperButton(
            icon: Icons.add,
            enabled: value < max,
            compact: compact,
            accentColor: accent,
            disabledColor: context.eco.textBody.withValues(alpha: 0.3),
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(value + 1);
            },
          ),
        ],
      ),
    );

    if (inline) return stepperWidget;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: context.eco.textBody.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 6),
        ],
        stepperWidget,
      ],
    );
  }
}

class AddTileButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const AddTileButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final accent = context.eco.glow;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accent.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(Icons.add_rounded, size: 16, color: accent),
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(delay: 100.ms)
        .scale(begin: const Offset(0.95, 0.95), duration: 200.ms);
  }
}

/// Animated stepper button with pop/scale effect on tap.
class StepperButton extends StatefulWidget {
  final IconData icon;
  final bool enabled;
  final bool compact;
  final Color accentColor;
  final Color disabledColor;
  final VoidCallback onTap;

  const StepperButton({
    super.key,
    required this.icon,
    required this.enabled,
    required this.compact,
    required this.accentColor,
    required this.disabledColor,
    required this.onTap,
  });

  @override
  State<StepperButton> createState() => _StepperButtonState();
}

class _StepperButtonState extends State<StepperButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.85).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.compact ? 24.0 : 32.0;
    final iconSize = widget.compact ? 16.0 : 18.0;
    // Hit target stays ≥40pt even when the visual chip is smaller (D4).
    final hitSize = widget.compact ? 40.0 : 44.0;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.icon == Icons.remove ? 'Decrease' : 'Increase',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          if (widget.enabled) _controller.forward();
        },
        onTapUp: (_) {
          if (widget.enabled) {
            _controller.reverse();
            widget.onTap();
          }
        },
        onTapCancel: () {
          if (widget.enabled) _controller.reverse();
        },
        child: SizedBox(
          width: hitSize,
          height: hitSize,
          child: Center(
            child: AnimatedBuilder(
              animation: _scaleAnimation,
              builder: (context, child) =>
                  Transform.scale(scale: _scaleAnimation.value, child: child),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: widget.enabled
                      ? widget.accentColor.withValues(alpha: 0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  widget.icon,
                  size: iconSize,
                  color:
                      widget.enabled ? widget.accentColor : widget.disabledColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
