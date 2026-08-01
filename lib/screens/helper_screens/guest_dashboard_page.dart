import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/guest_session_service.dart';
import 'package:ecohealth/utils/motion.dart';
import 'package:ecohealth/widgets/carbon_result/footprint_verdict.dart';
import 'package:ecohealth/widgets/common/eco_card.dart';
import 'package:ecohealth/widgets/common/gradient_sheen.dart';
import 'package:ecohealth/widgets/common/icon_tile.dart';
import 'package:ecohealth/widgets/common/stripe_texture.dart';

/// Guest dashboard preview (U3): a read-only look at what the app becomes
/// after signing up — the guest's REAL baseline, a clearly-labeled sample
/// trend, and locked feature cards. Shown before the signup ask so the
/// account has visible value.
class GuestDashboardPage extends StatefulWidget {
  const GuestDashboardPage({super.key});

  @override
  State<GuestDashboardPage> createState() => _GuestDashboardPageState();
}

class _GuestDashboardPageState extends State<GuestDashboardPage> {
  Map<String, dynamic>? _results;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await GuestSessionService.getResults();
    if (!mounted) return;
    if (results == null) {
      context.go('/signup');
      return;
    }
    setState(() {
      _results = results;
      _isLoading = false;
    });
  }

  double get _baseline =>
      ((_results?['comparableDaily'] as Map?)?['total'] as num?)?.toDouble() ??
      (_results?['totalCarbonFootprint'] as num?)?.toDouble() ??
      0.0;

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: eco.background,
        body: Center(child: CircularProgressIndicator(color: eco.glow)),
      );
    }

    final verdict =
        FootprintVerdict.resolve(_results?['verdict'], _baseline);

    return Scaffold(
      backgroundColor: eco.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: eco.glow.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'PREVIEW',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.4,
                                    color: eco.glow,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Your EcoCue dashboard',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: eco.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => context.pop(),
                          icon: Icon(Icons.close_rounded,
                              color: eco.textSecondary),
                        ),
                      ],
                    ).staggerIn(context, 0),

                    const SizedBox(height: 20),

                    // Real baseline card — the guest's own number gets the
                    // signature hero treatment (same language as the real
                    // dashboard they're being pitched).
                    EcoCard.hero(
                      padding: EdgeInsets.zero,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? const [Color(0xFF1E4620), Color(0xFF0E2410)]
                            : const [Color(0xFF2E7D32), Color(0xFF1B4D1F)],
                      ),
                      shadowTint:
                          isDark ? null : const Color(0xFF1B4D1F),
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child:
                                StripeTexture(color: Color(0x08FFFFFF)),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(EcoTokens.s20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'YOUR BASELINE',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.4,
                                    color:
                                        Colors.white.withValues(alpha: 0.75),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      _baseline.toStringAsFixed(1),
                                      style: const TextStyle(
                                        fontSize: 40,
                                        fontWeight: FontWeight.w800,
                                        height: 1,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: 6, bottom: 4),
                                      child: Text(
                                        'kg CO₂e/day',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.white
                                              .withValues(alpha: 0.8),
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: 0.25),
                                        borderRadius:
                                            BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: verdict.color,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            verdict.shortLabel,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.8,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const Positioned.fill(child: SheenOverlay()),
                        ],
                      ),
                    ).staggerIn(context, 1),

                    const SizedBox(height: 16),

                    // Sample trend
                    _buildSampleTrendCard(eco, isDark)
                        .staggerIn(context, 2),

                    const SizedBox(height: 16),

                    // Locked features
                    _buildLockedCard(
                      eco,
                      icon: Icons.emoji_events_rounded,
                      title: 'Challenges & EcoPoints',
                      subtitle: 'Daily streaks, badges and a global leaderboard',
                      delay: 300,
                    ),
                    const SizedBox(height: 12),
                    _buildLockedCard(
                      eco,
                      icon: Icons.forum_rounded,
                      title: 'Community',
                      subtitle: 'Share progress with people cutting their footprint',
                      delay: 380,
                    ),
                    const SizedBox(height: 12),
                    _buildLockedCard(
                      eco,
                      icon: Icons.tips_and_updates_rounded,
                      title: 'Daily AI tips',
                      subtitle: 'Personalized ways to lower your biggest categories',
                      delay: 460,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        context.push('/signup?guest=true');
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: eco.glow,
                        foregroundColor: eco.onAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Create free account',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Keeps your survey answers and this baseline',
                    style: TextStyle(
                      fontSize: 12,
                      color: eco.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSampleTrendCard(EcoColors eco, bool isDark) {
    // Deterministic sample series around the guest's real baseline, so the
    // chart is meaningful without pretending to be their data.
    const fractions = [0.96, 1.07, 0.9, 1.01, 0.84, 1.09, 0.88];
    final base = _baseline > 0 ? _baseline : 10.0;
    final spots = [
      for (var i = 0; i < fractions.length; i++)
        FlSpot(i.toDouble(), base * fractions[i]),
    ];
    final maxY = base * 1.35;

    return EcoCard(
      radius: EcoTokens.rCardLarge,
      padding: const EdgeInsets.all(EcoTokens.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Your trend',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: eco.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: eco.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'SAMPLE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: eco.warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Log each day to see your real one',
            style: TextStyle(
              fontSize: 12,
              color: eco.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: IgnorePointer(
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  minY: 0,
                  maxY: maxY,
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      curveSmoothness: 0.35,
                      color: eco.glow.withValues(alpha: 0.7),
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            eco.glow.withValues(alpha: 0.25),
                            eco.glow.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ],
                  lineTouchData: const LineTouchData(enabled: false),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockedCard(
    EcoColors eco, {
    required IconData icon,
    required String title,
    required String subtitle,
    required int delay,
  }) {
    return EcoCard(
      child: Row(
        children: [
          IconTile(
            icon: icon,
            color: eco.textSecondary.withValues(alpha: 0.7),
            size: 46,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: eco.textPrimary.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: eco.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.lock_rounded,
              size: 18, color: eco.textSecondary.withValues(alpha: 0.5)),
        ],
      ),
    ).staggerIn(context, 3 + delay ~/ 80);
  }
}
