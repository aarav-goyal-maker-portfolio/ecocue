import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/utils/carbon_equivalents.dart';
import 'package:ecohealth/utils/motion.dart';
import 'package:ecohealth/widgets/challenges/circular_progress_ring.dart';
import 'package:ecohealth/widgets/common/eco_card.dart';
import 'package:ecohealth/widgets/common/gradient_sheen.dart';
import 'package:ecohealth/widgets/common/stripe_texture.dart';

/// The dashboard hero: today's footprint (or the week average before
/// today is logged), a baseline delta, an equivalence chip, the goal ring,
/// and the log CTA — in the signature green-gradient widget language.
class FootprintHeroCard extends StatefulWidget {
  final WeeklySummary? weeklySummary;
  final bool isLoading;

  /// Baseline "comparable daily" total when the server provides it
  /// (methodology v2), else the legacy baseline total.
  final double? baselineComparable;
  final double? baselineFallback;
  final double? goalKg;

  const FootprintHeroCard({
    super.key,
    required this.weeklySummary,
    required this.isLoading,
    required this.baselineComparable,
    required this.baselineFallback,
    required this.goalKg,
  });

  @override
  State<FootprintHeroCard> createState() => _FootprintHeroCardState();
}

class _FootprintHeroCardState extends State<FootprintHeroCard>
    with SingleTickerProviderStateMixin {
  static const Color _greenTop = Color(0xFF2E7D32);
  static const Color _greenBottom = Color(0xFF1B4D1F);
  static const Color _greenTopDark = Color(0xFF1E4620);
  static const Color _greenBottomDark = Color(0xFF0E2410);
  static const Color _overAmber = Color(0xFFFFD54F);

  late final AnimationController _count =
      AnimationController(vsync: this, duration: EcoTokens.countUp);
  double _from = 0;
  double _to = 0;
  bool _kicked = false;

  static String _dateKey(DateTime d) =>
      "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  DailyLog? get _todayLog =>
      widget.weeklySummary?.getDailyLogByDate(_dateKey(DateTime.now()));

  bool get _yesterdayMissing =>
      widget.weeklySummary != null &&
      widget.weeklySummary!.getDailyLogByDate(
              _dateKey(DateTime.now().subtract(const Duration(days: 1)))) ==
          null;

  /// Average over the drawn days of the last 7 — same honesty rule as the
  /// chart: unlogged days are absent, never zeros.
  double? get _weekAvg {
    final summary = widget.weeklySummary;
    if (summary == null) return null;
    double total = 0;
    int daysWithData = 0;
    final now = DateTime.now();
    for (int i = 0; i < 7; i++) {
      final log =
          summary.getDailyLogByDate(_dateKey(now.subtract(Duration(days: i))));
      if (log != null) {
        total += log.calculatedDailyCarbonFootprint;
        daysWithData++;
      }
    }
    return daysWithData > 0 ? total / daysWithData : null;
  }

  double? get _shownValue =>
      _todayLog?.calculatedDailyCarbonFootprint ?? _weekAvg;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncCount(initial: !_kicked);
  }

  @override
  void didUpdateWidget(FootprintHeroCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncCount(initial: !_kicked);
  }

  void _syncCount({required bool initial}) {
    final value = _shownValue;
    if (value == null) return;
    if (_kicked && (value - _to).abs() < 0.05) return;
    _from = initial ? 0 : lerpDouble(_from, _to, _curvedT)!;
    _to = value;
    _kicked = true;
    _count.duration = initial ? EcoTokens.countUp : EcoTokens.base;
    if (reducedMotion(context)) {
      _count.value = 1.0;
    } else {
      _count.forward(from: 0);
    }
  }

  double get _curvedT => Curves.easeOutCubic.transform(_count.value);

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final logged = _todayLog != null;
    final shown = _shownValue;
    final baseline = widget.baselineComparable ?? widget.baselineFallback;
    final double? deltaPct = (shown != null && baseline != null && baseline > 0)
        ? (shown - baseline) / baseline * 100
        : null;

    return EcoCard.hero(
      padding: EdgeInsets.zero,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [_greenTopDark, _greenBottomDark]
            : const [_greenTop, _greenBottom],
      ),
      shadowTint: isDark ? null : _greenBottom,
      child: Stack(
        children: [
          const Positioned.fill(
            child: StripeTexture(color: Color(0x08FFFFFF)),
          ),
          Padding(
            padding: const EdgeInsets.all(EcoTokens.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kickerRow(logged),
                const SizedBox(height: EcoTokens.s16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: _numberBlock(logged, shown, deltaPct)),
                    const SizedBox(width: EcoTokens.s16),
                    _goalRing(shown),
                  ],
                ),
                const SizedBox(height: EcoTokens.s20),
                _ctaBlock(logged),
              ],
            ),
          ),
          const Positioned.fill(child: SheenOverlay()),
        ],
      ),
    );
  }

  Widget _kickerRow(bool logged) {
    final kicker = logged ? 'TODAY' : 'THIS WEEK · AVG PER DAY';
    return Row(
      children: [
        Expanded(
          child: Text(
            kicker,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: logged ? Colors.white.withValues(alpha: 0.14) : null,
            border: logged
                ? null
                : Border.all(color: Colors.white.withValues(alpha: 0.35)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (logged) ...[
                const Icon(Icons.check_circle_rounded,
                    size: 13, color: Colors.white),
                const SizedBox(width: 4),
              ],
              Text(
                logged ? 'Logged' : 'Not logged yet',
                style: const TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _numberBlock(bool logged, double? shown, double? deltaPct) {
    if (widget.isLoading && shown == null) {
      return const SizedBox(
        height: 84,
        child: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Colors.white),
          ),
        ),
      );
    }

    final semanticsLabel = shown == null
        ? 'No footprint data yet'
        : '${logged ? 'Today' : 'This week'}: '
            '${shown.toStringAsFixed(1)} kilograms CO2e'
            '${deltaPct == null ? '' : ', ${deltaPct.abs().toStringAsFixed(0)} percent ${deltaPct <= 0 ? 'below' : 'above'} your typical day'}';

    return Semantics(
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: shown == null
                  ? Text(
                      'No data yet',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    )
                  : AnimatedBuilder(
                      animation: _count,
                      builder: (context, _) {
                        final t = _curvedT;
                        final value = lerpDouble(_from, _to, t)!;
                        // Gentle pulse as the count lands.
                        final pulseT =
                            (((_count.value - 0.8) / 0.2).clamp(0.0, 1.0));
                        final scale = 1.0 + 0.02 * math.sin(math.pi * pulseT);
                        return Transform.scale(
                          scale: scale,
                          alignment: Alignment.bottomLeft,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                value.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 54,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -2,
                                  height: 0.95,
                                  color: Colors.white,
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.only(left: 6, bottom: 6),
                                child: Text(
                                  'kg CO₂e',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            if (shown != null) ...[
              const SizedBox(height: EcoTokens.s8),
              Wrap(
                spacing: EcoTokens.s8,
                runSpacing: EcoTokens.s4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (deltaPct != null) _deltaPill(deltaPct),
                  CarbonEquivalenceChip(
                    kg: shown,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _deltaPill(double deltaPct) {
    final improved = deltaPct <= 0;
    final color = improved ? Colors.white : _overAmber;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '${improved ? '↓' : '↑'} ${deltaPct.abs().toStringAsFixed(0)}% vs typical day',
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _goalRing(double? shown) {
    final goal = widget.goalKg;

    if (goal == null || goal <= 0) {
      return Semantics(
        button: true,
        label: 'Set a daily goal',
        child: GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            context.push('/set-goal');
          },
          child: SizedBox(
            width: 76,
            height: 76,
            child: CustomPaint(
              painter: _DashedCirclePainter(
                color: Colors.white.withValues(alpha: 0.45),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.flag_rounded,
                      size: 18, color: Colors.white),
                  const SizedBox(height: 2),
                  Text(
                    'Set goal',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final hasData = shown != null;
    final over = hasData && shown > goal;
    final progress = hasData ? (shown / goal).clamp(0.0, 1.0) : 0.0;
    final pct = hasData ? (shown / goal * 100).round() : null;

    return Semantics(
      button: true,
      label: 'Goal ${goal.toStringAsFixed(1)} kilograms a day. '
          '${pct == null ? 'No data yet' : over ? 'Over goal' : '$pct percent used'}. '
          'Tap to change.',
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          context.push('/set-goal');
        },
        child: CircularProgressRing(
          progress: progress,
          size: 76,
          strokeWidth: 8,
          color: over ? _overAmber : Colors.white,
          backgroundColor: Colors.white.withValues(alpha: 0.18),
          animate: !reducedMotion(context),
          showGlow: !reducedMotion(context),
          center: ExcludeSemantics(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  pct == null ? '—' : '$pct%',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: over ? _overAmber : Colors.white,
                  ),
                ),
                Text(
                  'of goal',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 9,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _ctaBlock(bool logged) {
    if (!logged) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            label: 'Log today\'s activities',
            child: GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                context.push('/daily-log');
              },
              child: Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Text(
                      'Log your day',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _greenBottom,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded,
                        size: 18, color: _greenBottom),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: EcoTokens.s8),
          Center(
            child: Text(
              _yesterdayMissing
                  ? 'Log today or backfill yesterday'
                  : 'Takes under a minute',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
          ),
        ],
      );
    }

    return Semantics(
      button: true,
      label: 'Edit today\'s log',
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          context.push('/daily-log');
        },
        child: Container(
          width: double.infinity,
          padding:
              const EdgeInsets.symmetric(horizontal: EcoTokens.s12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(EcoTokens.rChip),
          ),
          child: Row(
            children: [
              Icon(Icons.edit_calendar_rounded,
                  size: 16, color: Colors.white.withValues(alpha: 0.85)),
              const SizedBox(width: EcoTokens.s8),
              Expanded(
                child: Text(
                  _yesterdayMissing
                      ? 'Edit today or backfill yesterday'
                      : 'View or edit before midnight',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  size: 18, color: Colors.white.withValues(alpha: 0.7)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dashed circular outline for the "no goal yet" ghost ring.
class _DashedCirclePainter extends CustomPainter {
  final Color color;
  _DashedCirclePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 2;
    const dashCount = 20;
    const gapFraction = 0.45;
    final sweep = 2 * math.pi / dashCount;
    for (int i = 0; i < dashCount; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * sweep,
        sweep * (1 - gapFraction),
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color;
}
