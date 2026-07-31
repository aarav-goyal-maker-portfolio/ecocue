import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:ecohealth/services/guest_session_service.dart';
import 'package:ecohealth/widgets/carbon_result/footprint_verdict.dart';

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
                                  color: eco.glow.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'PREVIEW',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 10,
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
                                  fontFamily: 'Lexend',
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
                    ).animate().fadeIn(duration: 300.ms),

                    const SizedBox(height: 20),

                    // Real baseline card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: eco.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: eco.outline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'YOUR BASELINE',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                              color: eco.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _baseline.toStringAsFixed(1),
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  height: 1,
                                  color: eco.textPrimary,
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.only(left: 6, bottom: 4),
                                child: Text(
                                  'kg CO₂e/day',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 13,
                                    color: eco.textSecondary,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: verdict.color.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: verdict.color.withOpacity(0.4)),
                                ),
                                child: Text(
                                  verdict.shortLabel,
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: verdict.color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.06),

                    const SizedBox(height: 16),

                    // Sample trend
                    _buildSampleTrendCard(eco, isDark)
                        .animate()
                        .fadeIn(delay: 200.ms)
                        .slideY(begin: 0.06),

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
                          fontFamily: 'Lexend',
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
                      fontFamily: 'Lexend',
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

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: eco.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: eco.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Your trend',
                  style: TextStyle(
                    fontFamily: 'Lexend',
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
                  color: eco.warning.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'SAMPLE',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 9,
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
              fontFamily: 'Lexend',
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
                      color: eco.glow.withOpacity(0.7),
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            eco.glow.withOpacity(0.25),
                            eco.glow.withOpacity(0.0),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: eco.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: eco.outline),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: eco.textSecondary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: eco.textSecondary.withOpacity(0.7), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: eco.textPrimary.withOpacity(0.8),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 12,
                    color: eco.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.lock_rounded,
              size: 18, color: eco.textSecondary.withOpacity(0.5)),
        ],
      ),
    ).animate().fadeIn(delay: delay.ms).slideY(begin: 0.05);
  }
}
