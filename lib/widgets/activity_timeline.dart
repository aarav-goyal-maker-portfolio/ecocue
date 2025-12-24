import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/challenge_models.dart';

/// Horizontal scrollable activity timeline showing check-in history
class ActivityTimeline extends StatelessWidget {
  final List<ActivityLogEntry> entries;
  final VoidCallback? onCheckInToday;
  final int? scrollToDay;

  const ActivityTimeline({
    super.key,
    required this.entries,
    this.onCheckInToday,
    this.scrollToDay,
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.challengeCardBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            'No activity yet',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.dashboardEcoTipText,
            ),
          ),
        ),
      );
    }

    // Find today's index for initial scroll position
    final todayIndex = entries.indexWhere((e) => e.isToday);
    final initialScrollOffset = todayIndex > 2 ? (todayIndex - 2) * 72.0 : 0.0;

    return Container(
      height: 110,
      decoration: BoxDecoration(
        color: context.challengeCardBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        controller: ScrollController(initialScrollOffset: initialScrollOffset),
        itemCount: entries.length,
        itemBuilder: (context, index) {
          final entry = entries[index];
          final isFirst = index == 0;
          final isLast = index == entries.length - 1;

          return _DayNode(
            entry: entry,
            isFirst: isFirst,
            isLast: isLast,
            onCheckIn: entry.isToday && entry.status == CheckInStatus.pending
                ? onCheckInToday
                : null,
          );
        },
      ),
    );
  }
}

class _DayNode extends StatelessWidget {
  final ActivityLogEntry entry;
  final bool isFirst;
  final bool isLast;
  final VoidCallback? onCheckIn;

  const _DayNode({
    required this.entry,
    required this.isFirst,
    required this.isLast,
    this.onCheckIn,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Connector line (left)
        if (!isFirst) _buildConnector(context),
        // Day circle and label
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Circle with status
            GestureDetector(
              onTap: onCheckIn,
              child: _buildCircle(context),
            ),
            const SizedBox(height: 8),
            // Day label
            Text(
              'Day ${entry.dayNumber}',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 11,
                fontWeight: entry.isToday ? FontWeight.bold : FontWeight.normal,
                color: entry.isToday
                    ? context.signUpTextHeader
                    : context.dashboardEcoTipText,
              ),
            ),
            // Today indicator
            if (entry.isToday)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: context.startButtonChallengesPage,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Today',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
        // Connector line (right)
        if (!isLast) _buildConnector(context),
      ],
    );
  }

  Widget _buildCircle(BuildContext context) {
    final color = _getStatusColor(context);
    final icon = _getStatusIcon();
    final isPending = entry.status == CheckInStatus.pending;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withOpacity(entry.status == CheckInStatus.future ? 0.1 : 0.2),
        shape: BoxShape.circle,
        border: Border.all(
          color: color,
          width: entry.isToday ? 3 : 2,
        ),
        boxShadow: isPending
            ? [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: icon != null
          ? Icon(icon, size: 20, color: color)
          : null,
    );
  }

  Widget _buildConnector(BuildContext context) {
    final isCompleted = entry.status == CheckInStatus.completed;
    return Container(
      width: 24,
      height: 3,
      decoration: BoxDecoration(
        color: isCompleted
            ? const Color(0xFF4CAF50).withOpacity(0.5)
            : context.dashboardEcoTipText.withOpacity(0.2),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Color _getStatusColor(BuildContext context) {
    return switch (entry.status) {
      CheckInStatus.completed => const Color(0xFF4CAF50),
      CheckInStatus.missed => const Color(0xFFF44336),
      CheckInStatus.pending => context.startButtonChallengesPage,
      CheckInStatus.future => context.dashboardEcoTipText.withOpacity(0.4),
    };
  }

  IconData? _getStatusIcon() {
    return switch (entry.status) {
      CheckInStatus.completed => Icons.check,
      CheckInStatus.missed => Icons.close,
      CheckInStatus.pending => Icons.touch_app,
      CheckInStatus.future => null,
    };
  }
}

/// Compact activity summary for cards
class ActivitySummary extends StatelessWidget {
  final int daysCompleted;
  final int totalDays;
  final int currentStreak;

  const ActivitySummary({
    super.key,
    required this.daysCompleted,
    required this.totalDays,
    required this.currentStreak,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Days completed
        _buildStat(
          context,
          Icons.calendar_today,
          '$daysCompleted/$totalDays',
          'Days',
        ),
        const SizedBox(width: 16),
        // Current streak
        if (currentStreak > 0)
          _buildStat(
            context,
            Icons.local_fire_department,
            '$currentStreak',
            'Streak',
            color: const Color(0xFFFF9800),
          ),
      ],
    );
  }

  Widget _buildStat(
    BuildContext context,
    IconData icon,
    String value,
    String label, {
    Color? color,
  }) {
    final statColor = color ?? context.startButtonChallengesPage;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: statColor),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: statColor,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 12,
            color: context.dashboardEcoTipText,
          ),
        ),
      ],
    );
  }
}
