import 'dart:async';
import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';

/// Compact countdown badge for challenge cards
class LiveCountdownBadge extends StatefulWidget {
  final DateTime endDate;
  final bool compactMode;

  const LiveCountdownBadge({
    super.key,
    required this.endDate,
    this.compactMode = true,
  });

  @override
  State<LiveCountdownBadge> createState() => _LiveCountdownBadgeState();
}

class _LiveCountdownBadgeState extends State<LiveCountdownBadge> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _startTimer();
  }

  @override
  void didUpdateWidget(LiveCountdownBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endDate != widget.endDate) {
      _calculateRemaining();
      _timer?.cancel();
      _startTimer();
    }
  }

  void _calculateRemaining() {
    _remaining = widget.endDate.difference(DateTime.now());
    if (_remaining.isNegative) _remaining = Duration.zero;
  }

  void _startTimer() {
    // Update every second if less than 1 hour, else every minute
    final interval = _remaining.inHours < 1
        ? const Duration(seconds: 1)
        : const Duration(minutes: 1);

    _timer = Timer.periodic(interval, (_) {
      if (!mounted) return;
      setState(() {
        _calculateRemaining();
        if (_remaining == Duration.zero) {
          _timer?.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    if (d.inDays > 0) {
      return '${d.inDays}d ${d.inHours % 24}h';
    } else if (d.inHours > 0) {
      return '${d.inHours}h ${d.inMinutes % 60}m';
    } else if (d.inMinutes > 0) {
      return '${d.inMinutes}m ${d.inSeconds % 60}s';
    } else {
      return '${d.inSeconds}s';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining == Duration.zero) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.8),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 14, color: Colors.white),
            SizedBox(width: 4),
            Text(
              'Ended',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.timer, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            _formatDuration(_remaining),
            style: const TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Full countdown display for challenge detail screen
class FullCountdownTimer extends StatefulWidget {
  final DateTime endDate;

  const FullCountdownTimer({
    super.key,
    required this.endDate,
  });

  @override
  State<FullCountdownTimer> createState() => _FullCountdownTimerState();
}

class _FullCountdownTimerState extends State<FullCountdownTimer> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _startTimer();
  }

  @override
  void didUpdateWidget(FullCountdownTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endDate != widget.endDate) {
      _calculateRemaining();
      _timer?.cancel();
      _startTimer();
    }
  }

  void _calculateRemaining() {
    _remaining = widget.endDate.difference(DateTime.now());
    if (_remaining.isNegative) _remaining = Duration.zero;
  }

  void _startTimer() {
    // Always update every second for the full display
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _calculateRemaining();
        if (_remaining == Duration.zero) {
          _timer?.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final days = _remaining.inDays;
    final hours = _remaining.inHours % 24;
    final minutes = _remaining.inMinutes % 60;
    final seconds = _remaining.inSeconds % 60;

    if (_remaining == Duration.zero) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: context.startButtonChallengesPage.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: context.startButtonChallengesPage.withOpacity(0.3),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle_outline,
              color: context.startButtonChallengesPage,
              size: 24,
            ),
            const SizedBox(width: 12),
            Text(
              'Challenge Completed!',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: context.startButtonChallengesPage,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            context.startButtonChallengesPage.withOpacity(0.1),
            context.startButtonChallengesPage.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.startButtonChallengesPage.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          Text(
            'Time Remaining',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: context.dashboardEcoTipText,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildTimeUnit(context, days, 'days'),
              _buildSeparator(context),
              _buildTimeUnit(context, hours, 'hours'),
              _buildSeparator(context),
              _buildTimeUnit(context, minutes, 'mins'),
              if (days == 0) ...[
                _buildSeparator(context),
                _buildTimeUnit(context, seconds, 'secs'),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeUnit(BuildContext context, int value, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: context.challengeCardBackground,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: context.startButtonChallengesPage.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            value.toString().padLeft(2, '0'),
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: context.signUpTextHeader,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: context.dashboardEcoTipText,
          ),
        ),
      ],
    );
  }

  Widget _buildSeparator(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        ':',
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: context.signUpTextHeader.withOpacity(0.5),
        ),
      ),
    );
  }
}
