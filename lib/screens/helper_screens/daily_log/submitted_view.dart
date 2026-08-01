import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/utils/carbon_equivalents.dart';
import 'package:ecohealth/utils/motion.dart';
import 'package:ecohealth/widgets/common/eco_card.dart';
import 'package:ecohealth/widgets/common/gradient_sheen.dart';
import 'package:ecohealth/widgets/common/stripe_texture.dart';

/// The post-submit view: a signature-gradient hero with the day's total,
/// the per-category breakdown, and the follow-up actions.
class SubmittedView extends StatefulWidget {
  final DailyLog log;
  final bool yesterdayMissing;
  final VoidCallback onEditToday;
  final VoidCallback onBackfillYesterday;

  const SubmittedView({
    super.key,
    required this.log,
    required this.yesterdayMissing,
    required this.onEditToday,
    required this.onBackfillYesterday,
  });

  @override
  State<SubmittedView> createState() => _SubmittedViewState();
}

class _SubmittedViewState extends State<SubmittedView>
    with SingleTickerProviderStateMixin {
  static const _greenTop = Color(0xFF2E7D32);
  static const _greenBottom = Color(0xFF1B4D1F);
  static const _greenTopDark = Color(0xFF1E4620);
  static const _greenBottomDark = Color(0xFF0E2410);

  late final AnimationController _count =
      AnimationController(vsync: this, duration: EcoTokens.countUp);
  bool _kicked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_kicked) return;
    _kicked = true;
    if (reducedMotion(context)) {
      _count.value = 1.0;
    } else {
      _count.forward();
    }
  }

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.log.calculatedDailyCarbonFootprint;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(EcoTokens.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heroCard(context, total).staggerIn(context, 0),
          const SizedBox(height: EcoTokens.s16),
          _breakdownCard(context, total).staggerIn(context, 1),
          const SizedBox(height: EcoTokens.s20),
          _actions(context).staggerIn(context, 2),
          const SizedBox(height: EcoTokens.s24),
        ],
      ),
    );
  }

  Widget _heroCard(BuildContext context, double total) {
    final isDark = context.isDarkMode;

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
            child: Semantics(
              label:
                  'Today logged: ${total.toStringAsFixed(1)} kilograms CO2e.',
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle_rounded,
                            size: 16, color: Colors.white),
                        const SizedBox(width: 6),
                        Text(
                          'TODAY · LOGGED',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: EcoTokens.s12),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: AnimatedBuilder(
                        animation: _count,
                        builder: (context, _) {
                          final t =
                              Curves.easeOutCubic.transform(_count.value);
                          final value = lerpDouble(0, total, t)!;
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                value.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 46,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.5,
                                  height: 0.95,
                                  color: Colors.white,
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.only(left: 6, bottom: 5),
                                child: Text(
                                  'kg CO₂e',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        Colors.white.withValues(alpha: 0.8),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: EcoTokens.s8),
                    CarbonEquivalenceChip(
                      kg: total,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                    const SizedBox(height: EcoTokens.s8),
                    Text(
                      'You can edit it any time before midnight',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 12.5,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Positioned.fill(child: SheenOverlay()),
        ],
      ),
    );
  }

  Widget _breakdownCard(BuildContext context, double total) {
    final breakdown = widget.log.carbonBreakdown;
    final rows = <(String, double, IconData, Color)>[
      ('Transport', breakdown.transport, Icons.directions_car_rounded,
          EcoCategoryColors.transport),
      (
        'Food',
        breakdown.food > 0 ? breakdown.food : breakdown.diet,
        Icons.restaurant_rounded,
        EcoCategoryColors.food
      ),
      ('Electricity', breakdown.electricity, Icons.bolt_rounded,
          EcoCategoryColors.electricity),
      if (breakdown.homeFuels > 0)
        ('Home Fuels', breakdown.homeFuels,
            Icons.local_fire_department_rounded, EcoCategoryColors.homeFuels),
      if (breakdown.lifestyle > 0)
        ('Lifestyle', breakdown.lifestyle, Icons.devices_rounded,
            EcoCategoryColors.lifestyle),
      if (breakdown.flights > 0)
        ('Flights', breakdown.flights, Icons.flight_rounded,
            EcoCategoryColors.flights),
      if (breakdown.hotels > 0)
        ('Hotels', breakdown.hotels, Icons.hotel_rounded,
            EcoCategoryColors.hotels),
      if (breakdown.water > 0)
        ('Water', breakdown.water, Icons.water_drop_rounded,
            EcoCategoryColors.water),
    ];

    return EcoCard(
      radius: EcoTokens.rCardLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Where it came from',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: context.eco.textPrimary,
            ),
          ),
          const SizedBox(height: EcoTokens.s16),
          for (int i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: EcoTokens.s8),
            _BreakdownRow(
              label: rows[i].$1,
              value: rows[i].$2,
              total: total,
              icon: rows[i].$3,
              color: rows[i].$4,
            ),
          ],
        ],
      ),
    );
  }

  Widget _actions(BuildContext context) {
    final accent = context.eco.glow;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.log.dailyLogDataV2 != null)
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              onPressed: widget.onEditToday,
              icon: const Icon(Icons.edit_rounded, size: 18),
              label: const Text(
                "Edit today's log",
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: accent,
                side: BorderSide(color: accent.withValues(alpha: 0.6)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        if (widget.yesterdayMissing) ...[
          const SizedBox(height: EcoTokens.s12),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              onPressed: widget.onBackfillYesterday,
              icon: const Icon(Icons.history_toggle_off_rounded, size: 18),
              label: const Text(
                'Backfill yesterday',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor:
                    context.eco.textBody.withValues(alpha: 0.8),
                side: BorderSide(
                    color: context.eco.textBody.withValues(alpha: 0.25)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: EcoTokens.s12),
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: () => context.push('/daily-log-history'),
            icon: const Icon(Icons.history_rounded, size: 20),
            label: const Text(
              'View Previous Logs',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.eco.textBody,
              foregroundColor: context.eco.background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
          ),
        ),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final double value;
  final double total;
  final IconData icon;
  final Color color;

  const _BreakdownRow({
    required this.label,
    required this.value,
    required this.total,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = total > 0 ? (value / total * 100).round() : 0;

    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: context.eco.textBody.withValues(alpha: 0.85),
                    ),
                  ),
                  // kg first, percent alongside — not %-only
                  Text(
                    '${value.toStringAsFixed(1)} kg · $percentage%',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: percentage / 100,
                  backgroundColor:
                      context.eco.textBody.withValues(alpha: 0.06),
                  valueColor: AlwaysStoppedAnimation(color),
                  minHeight: 5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
