import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';

/// Visual milestone progress indicator showing achievement milestones
class MilestoneMarkers extends StatelessWidget {
  /// Current progress (0.0 to 1.0)
  final double progress;

  /// List of milestone positions (0.0 to 1.0)
  final List<double> milestones;

  /// Labels for each milestone (optional)
  final List<String>? labels;

  /// Primary color for completed milestones
  final Color? activeColor;

  /// Color for incomplete milestones
  final Color? inactiveColor;

  /// Height of the progress bar
  final double barHeight;

  /// Size of milestone dots
  final double dotSize;

  /// Callback when a milestone is reached
  final ValueChanged<int>? onMilestoneReached;

  const MilestoneMarkers({
    super.key,
    required this.progress,
    this.milestones = const [0.25, 0.5, 0.75, 1.0],
    this.labels,
    this.activeColor,
    this.inactiveColor,
    this.barHeight = 8,
    this.dotSize = 24,
    this.onMilestoneReached,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final active = activeColor ?? context.startButtonChallengesPage;
    final inactive = inactiveColor ??
        (isDark ? Colors.white.withOpacity(0.15) : Colors.black.withOpacity(0.1));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Progress bar with milestones
        SizedBox(
          height: dotSize + 8,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Background bar
                  Positioned(
                    top: (dotSize - barHeight) / 2,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: inactive,
                        borderRadius: BorderRadius.circular(barHeight / 2),
                      ),
                    ),
                  ),

                  // Progress bar
                  Positioned(
                    top: (dotSize - barHeight) / 2,
                    left: 0,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutCubic,
                      height: barHeight,
                      width: width * progress,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            active,
                            active.withOpacity(0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(barHeight / 2),
                        boxShadow: [
                          BoxShadow(
                            color: active.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Milestone dots
                  ...milestones.asMap().entries.map((entry) {
                    final index = entry.key;
                    final milestone = entry.value;
                    final isCompleted = progress >= milestone;
                    final isCurrent = progress >= milestone - 0.01 &&
                        progress < milestone + 0.01;

                    return Positioned(
                      left: (width * milestone) - (dotSize / 2),
                      top: 0,
                      child: _MilestoneDot(
                        isCompleted: isCompleted,
                        isCurrent: isCurrent,
                        size: dotSize,
                        activeColor: active,
                        inactiveColor: inactive,
                        milestoneIndex: index,
                        milestoneValue: milestone,
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ),

        // Labels
        if (labels != null && labels!.isNotEmpty) ...[
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;

              return Stack(
                children: milestones.asMap().entries.map((entry) {
                  final index = entry.key;
                  final milestone = entry.value;
                  final label = index < labels!.length ? labels![index] : '';
                  final isCompleted = progress >= milestone;

                  return Positioned(
                    left: (width * milestone) - 30,
                    child: SizedBox(
                      width: 60,
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 10,
                          fontWeight:
                              isCompleted ? FontWeight.w600 : FontWeight.w400,
                          color: isCompleted
                              ? context.signUpTextHeader
                              : context.dashboardEcoTipText,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _MilestoneDot extends StatefulWidget {
  final bool isCompleted;
  final bool isCurrent;
  final double size;
  final Color activeColor;
  final Color inactiveColor;
  final int milestoneIndex;
  final double milestoneValue;

  const _MilestoneDot({
    required this.isCompleted,
    required this.isCurrent,
    required this.size,
    required this.activeColor,
    required this.inactiveColor,
    required this.milestoneIndex,
    required this.milestoneValue,
  });

  @override
  State<_MilestoneDot> createState() => _MilestoneDotState();
}

class _MilestoneDotState extends State<_MilestoneDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );

    if (widget.isCurrent) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(_MilestoneDot oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isCurrent && !oldWidget.isCurrent) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isCurrent && oldWidget.isCurrent) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final percentLabel = '${(widget.milestoneValue * 100).toInt()}%';

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        final scale = widget.isCurrent ? _pulseAnimation.value : 1.0;

        return Transform.scale(
          scale: scale,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: widget.isCompleted ? widget.activeColor : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: widget.isCompleted
                    ? widget.activeColor
                    : widget.inactiveColor,
                width: 3,
              ),
              boxShadow: widget.isCompleted
                  ? [
                      BoxShadow(
                        color: widget.activeColor.withOpacity(0.4),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: widget.isCompleted
                  ? const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 14,
                    )
                  : Text(
                      percentLabel,
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 8,
                        fontWeight: FontWeight.w600,
                        color: widget.inactiveColor,
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}

/// Simple milestone indicator with just dots and no bar
class SimpleMilestoneIndicator extends StatelessWidget {
  final int totalMilestones;
  final int completedMilestones;
  final Color? activeColor;
  final Color? inactiveColor;
  final double dotSize;
  final double spacing;

  const SimpleMilestoneIndicator({
    super.key,
    required this.totalMilestones,
    required this.completedMilestones,
    this.activeColor,
    this.inactiveColor,
    this.dotSize = 12,
    this.spacing = 8,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final active = activeColor ?? context.startButtonChallengesPage;
    final inactive = inactiveColor ??
        (isDark ? Colors.white.withOpacity(0.2) : Colors.black.withOpacity(0.1));

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(totalMilestones, (index) {
        final isCompleted = index < completedMilestones;

        return Padding(
          padding: EdgeInsets.only(right: index < totalMilestones - 1 ? spacing : 0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: isCompleted ? active : inactive,
              shape: BoxShape.circle,
              boxShadow: isCompleted
                  ? [
                      BoxShadow(
                        color: active.withOpacity(0.4),
                        blurRadius: 4,
                      ),
                    ]
                  : null,
            ),
          ),
        );
      }),
    );
  }
}
