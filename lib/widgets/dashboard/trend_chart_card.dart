import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/widgets/common/eco_card.dart';
import 'package:ecohealth/widgets/common/skeleton.dart';

/// The decluttered trend card: range selector + chart + a quiet footer with
/// the baseline link and the goal chip. The headline number and delta live
/// in the hero card now.
///
/// Honesty rules preserved from the revival plan: unlogged days are
/// `FlSpot.nullSpot` gaps (never fake zeros) and the average uses only the
/// days the chart draws.
class TrendChartCard extends StatefulWidget {
  final WeeklySummary? weeklySummary;
  final bool isLoading;
  final double? baselineComparable;
  final double? baselineFallback;
  final double? goalKg;
  final VoidCallback onBaselineTap;

  const TrendChartCard({
    super.key,
    required this.weeklySummary,
    required this.isLoading,
    required this.baselineComparable,
    required this.baselineFallback,
    required this.goalKg,
    required this.onBaselineTap,
  });

  @override
  State<TrendChartCard> createState() => _TrendChartCardState();
}

class _TrendChartCardState extends State<TrendChartCard> {
  int _selectedTimeRange = 7; // 7, 14, or 30 days

  @override
  Widget build(BuildContext context) {
    final days = List.generate(_selectedTimeRange, (index) {
      return DateTime.now()
          .subtract(Duration(days: _selectedTimeRange - 1 - index));
    });

    double totalFootprint = 0.0;
    int daysWithData = 0;
    final spots = <FlSpot>[];
    for (int i = 0; i < days.length; i++) {
      final d = days[i];
      final dateString =
          "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
      final log = widget.weeklySummary?.getDailyLogByDate(dateString);
      if (log != null) {
        spots.add(FlSpot(i.toDouble(), log.calculatedDailyCarbonFootprint));
        totalFootprint += log.calculatedDailyCarbonFootprint;
        daysWithData++;
      } else {
        spots.add(FlSpot.nullSpot);
      }
    }
    final averageDailyFootprint =
        daysWithData > 0 ? totalFootprint / daysWithData : 0.0;

    final dataYs = spots.where((s) => !s.isNull()).map((s) => s.y).toList();
    double maxY = dataYs.isNotEmpty
        ? dataYs.reduce((a, b) => a > b ? a : b) * 1.25
        : 10.0;
    if (maxY < 5) maxY = 5;
    final goalKg = widget.goalKg;
    if (goalKg != null && goalKg * 1.15 > maxY) maxY = goalKg * 1.15;

    return EcoCard(
      radius: EcoTokens.rHero,
      padding: const EdgeInsets.all(EcoTokens.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your trend',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: context.eco.textPrimary,
                      ),
                    ),
                    if (daysWithData > 0) ...[
                      const SizedBox(height: 2),
                      Text(
                        'avg ${averageDailyFootprint.toStringAsFixed(1)} kg/day',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          color: context.eco.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              _TimeRangeSelector(
                selected: _selectedTimeRange,
                onChanged: (days) {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedTimeRange = days);
                },
              ),
            ],
          ),
          const SizedBox(height: EcoTokens.s16),
          SizedBox(
            height: 220,
            child: widget.isLoading
                ? const EcoSkeleton(
                    child: SkeletonBox(
                        width: double.infinity, height: double.infinity),
                  )
                : daysWithData == 0
                    ? _EmptyState(failedToLoad: widget.weeklySummary == null)
                    : _chart(context, days, spots, maxY, goalKg),
          ),
          const SizedBox(height: EcoTokens.s12),
          _footer(context, daysWithData > 0 ? averageDailyFootprint : null),
        ],
      ),
    );
  }

  Widget _chart(BuildContext context, List<DateTime> days, List<FlSpot> spots,
      double maxY, double? goalKg) {
    // Sparse dots keep gaps legible without measles: at 7D every logged day
    // gets a dot; at 14/30D only the endpoints of each contiguous run and
    // the latest point.
    bool showDotAt(int index) {
      if (_selectedTimeRange <= 7) return true;
      if (index == spots.length - 1) return true;
      final prevNull = index == 0 || spots[index - 1].isNull();
      final nextNull =
          index == spots.length - 1 || spots[index + 1].isNull();
      return prevNull || nextNull;
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (value) => FlLine(
            color: context.eco.outline.withValues(alpha: 0.4),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: _bottomTitleInterval,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < days.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      _dateLabel(days[index]),
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 11,
                        color: context.eco.textSecondary,
                      ),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              interval: maxY / 4,
              getTitlesWidget: (value, meta) => Text(
                value >= 10
                    ? value.toStringAsFixed(0)
                    : value.toStringAsFixed(1),
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 11,
                  color: context.eco.textSecondary,
                ),
              ),
            ),
          ),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: (_selectedTimeRange - 1).toDouble(),
        minY: 0,
        maxY: maxY,
        extraLinesData: goalKg == null
            ? null
            : ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: goalKg,
                    color: context.eco.accent.withValues(alpha: 0.7),
                    strokeWidth: 1.5,
                    dashArray: [6, 4],
                    label: HorizontalLineLabel(
                      show: true,
                      alignment: Alignment.topRight,
                      padding: const EdgeInsets.only(right: 4, bottom: 2),
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: context.eco.accent,
                      ),
                      labelResolver: (_) =>
                          'Goal ${goalKg.toStringAsFixed(1)}',
                    ),
                  ),
                ],
              ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.3,
            color: context.eco.accent,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              checkToShowDot: (spot, barData) => showDotAt(spot.x.toInt()),
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 4,
                  color: context.eco.accent,
                  strokeWidth: 2,
                  strokeColor: context.eco.surface,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  context.eco.accent.withValues(alpha: 0.20),
                  context.eco.accent.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (spot) => context.eco.surfaceAlt,
            tooltipBorder: BorderSide(color: context.eco.outline),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final index = spot.x.toInt();
                final date =
                    index < days.length ? days[index] : DateTime.now();
                return LineTooltipItem(
                  '${_fullDateLabel(date)}\n${spot.y.toStringAsFixed(1)} kg',
                  TextStyle(
                    fontFamily: 'Lexend',
                    color: context.eco.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                );
              }).toList();
            },
          ),
          handleBuiltInTouches: true,
        ),
      ),
      duration: EcoTokens.base,
      curve: Curves.easeInOut,
    );
  }

  Widget _footer(BuildContext context, double? currentAvg) {
    final baseline = widget.baselineComparable ?? widget.baselineFallback;
    return Wrap(
      spacing: EcoTokens.s8,
      runSpacing: EcoTokens.s8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (baseline != null && baseline > 0)
          Semantics(
            button: true,
            label:
                'From your survey: typical day ${baseline.toStringAsFixed(1)} kilograms. Open your baseline result.',
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: widget.onBaselineTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: context.eco.glow.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.eco_rounded,
                        size: 14, color: context.eco.glow),
                    const SizedBox(width: 4),
                    Text(
                      widget.baselineComparable != null
                          ? 'Typical day ${baseline.toStringAsFixed(1)} kg'
                          : 'Baseline ${baseline.toStringAsFixed(1)} kg',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.eco.glow,
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        size: 14,
                        color: context.eco.glow.withValues(alpha: 0.7)),
                  ],
                ),
              ),
            ),
          ),
        _goalChip(context, currentAvg),
      ],
    );
  }

  /// Goal chip: on-track/over status against the self-set target, or a
  /// quiet "Set a goal" nudge. Tapping either opens /set-goal.
  Widget _goalChip(BuildContext context, double? currentAvg) {
    final eco = context.eco;
    final goalKg = widget.goalKg;

    if (goalKg == null) {
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => context.push('/set-goal'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.flag_outlined, size: 15, color: eco.accent),
              const SizedBox(width: 4),
              Text(
                'Set a goal',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: eco.accent,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final onTrack = currentAvg != null && currentAvg <= goalKg;
    final chipColor = currentAvg == null
        ? eco.textSecondary
        : (onTrack ? eco.success : eco.warning);

    return Semantics(
      button: true,
      label:
          'Goal ${goalKg.toStringAsFixed(1)} kilograms a day. Tap to change.',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => context.push('/set-goal'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: chipColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                currentAvg == null
                    ? Icons.flag_rounded
                    : (onTrack
                        ? Icons.check_circle_rounded
                        : Icons.flag_rounded),
                size: 14,
                color: chipColor,
              ),
              const SizedBox(width: 4),
              Text(
                'Goal ${goalKg.toStringAsFixed(1)}',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: chipColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double get _bottomTitleInterval {
    if (_selectedTimeRange <= 7) return 1;
    if (_selectedTimeRange <= 14) return 2;
    return 5;
  }

  String _dateLabel(DateTime date) {
    if (_selectedTimeRange <= 7) return _dayName(date.weekday);
    return '${date.day}/${date.month}';
  }

  String _fullDateLabel(DateTime date) =>
      '${_dayName(date.weekday)}, ${date.day}/${date.month}';

  static String _dayName(int weekday) {
    switch (weekday) {
      case 1:
        return 'Mon';
      case 2:
        return 'Tue';
      case 3:
        return 'Wed';
      case 4:
        return 'Thu';
      case 5:
        return 'Fri';
      case 6:
        return 'Sat';
      case 7:
        return 'Sun';
      default:
        return '';
    }
  }
}

/// Segmented 7D/14D/30D control with an animated thumb.
class _TimeRangeSelector extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;

  const _TimeRangeSelector({required this.selected, required this.onChanged});

  static const _options = [7, 14, 30];

  @override
  Widget build(BuildContext context) {
    final index = _options.indexOf(selected).clamp(0, 2);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: context.eco.surfaceAlt,
        borderRadius: BorderRadius.circular(EcoTokens.rChip),
      ),
      child: SizedBox(
        width: 132,
        height: 28,
        child: Stack(
          children: [
            AnimatedAlign(
              duration: EcoTokens.pressOut,
              curve: Curves.easeOutCubic,
              alignment: Alignment(-1.0 + index * 1.0, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / 3,
                heightFactor: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: context.eco.accent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            ),
            Row(
              children: _options.map((days) {
                final isSelected = selected == days;
                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label: 'Show $days days',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(days),
                      child: Center(
                        child: Text(
                          '${days}D',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? context.eco.onAccent
                                : context.eco.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool failedToLoad;

  const _EmptyState({required this.failedToLoad});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            failedToLoad ? Icons.cloud_off_rounded : Icons.show_chart_rounded,
            size: 36,
            color: context.eco.textSecondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 10),
          Text(
            failedToLoad
                ? "Couldn't load your trend"
                : 'No logs in this period yet',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.eco.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            failedToLoad
                ? 'Pull down to try again'
                : 'Log your day to start your trend',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              color: context.eco.textSecondary,
            ),
          ),
          if (!failedToLoad) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => context.push('/daily-log'),
              icon: Icon(Icons.add_rounded, size: 18, color: context.eco.glow),
              label: Text(
                'Log today',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.eco.glow,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
