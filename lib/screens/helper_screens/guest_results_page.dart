import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/services/guest_session_service.dart';
import 'package:ecohealth/constants/country_co2e_averages.dart';
import 'dart:math' as math;

/// Results page for guest users who completed the survey without signing in.
/// Shows carbon footprint results and prompts to create an account.
class GuestResultsPage extends StatefulWidget {
  const GuestResultsPage({super.key});

  @override
  State<GuestResultsPage> createState() => _GuestResultsPageState();
}

class _GuestResultsPageState extends State<GuestResultsPage>
    with TickerProviderStateMixin {
  late AnimationController _countController;
  late AnimationController _pulseController;
  late AnimationController _bgController;
  late Animation<double> _countAnimation;

  Map<String, dynamic>? _results;
  bool _isLoading = true;
  double _carbonFootprint = 0;

  @override
  void initState() {
    super.initState();

    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _countController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _loadResults();
  }

  Future<void> _loadResults() async {
    final results = await GuestSessionService.getResults();

    if (results == null) {
      // No results found, go back to guest landing
      if (mounted) {
        context.go('/guest-landing');
      }
      return;
    }

    setState(() {
      _results = results;
      _carbonFootprint = (results['totalCarbonFootprint'] as num?)?.toDouble() ?? 0;
      _isLoading = false;
    });

    _countAnimation = Tween<double>(
      begin: 0.0,
      end: _carbonFootprint.isNaN || _carbonFootprint <= 0 ? 30.0 : _carbonFootprint,
    ).animate(CurvedAnimation(
      parent: _countController,
      curve: Curves.easeOutCubic,
    ));

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _countController.forward();
    });
  }

  @override
  void dispose() {
    _countController.dispose();
    _pulseController.dispose();
    _bgController.dispose();
    super.dispose();
  }

  double get _footprintValue {
    if (_carbonFootprint.isNaN || _carbonFootprint <= 0) return 30.0;
    return _carbonFootprint;
  }

  String _getFootprintLevel(double value) {
    const average = CountryCO2eAverages.globalAverage;
    if (value < average) {
      return 'Below Average';
    } else {
      return 'Above Average';
    }
  }

  Color _getFootprintColor(double value) {
    const average = CountryCO2eAverages.globalAverage;
    if (value < average * 0.5) return const Color(0xFF00C853);
    if (value < average * 0.8) return const Color(0xFF69F0AE);
    if (value < average) return const Color(0xFF8BC34A);
    if (value < average * 1.3) return const Color(0xFFFF9100);
    return const Color(0xFFFF5252);
  }

  IconData _getFootprintIcon(double value) {
    const average = CountryCO2eAverages.globalAverage;
    if (value < average * 0.5) return Icons.eco_rounded;
    if (value < average * 0.8) return Icons.park_rounded;
    if (value < average) return Icons.wb_sunny_rounded;
    if (value < average * 1.3) return Icons.cloud_rounded;
    return Icons.warning_amber_rounded;
  }

  void _createAccount() {
    HapticFeedback.mediumImpact();
    // Navigate to signup with flag indicating this is post-guest-survey
    context.go('/signup', extra: {'isPostGuestSurvey': true});
  }

  void _continueWithoutAccount() {
    HapticFeedback.lightImpact();
    // Show confirmation dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Continue without saving?',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontWeight: FontWeight.w600,
          ),
        ),
        content: const Text(
          'Your carbon footprint data will not be saved. You can calculate again anytime, but you\'ll need to retake the survey.',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 14,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Go Back',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await GuestSessionService.clearGuestData();
              if (mounted) {
                context.go('/guest-landing');
              }
            },
            child: const Text(
              'Continue',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);

    final bgColor = isDark ? const Color(0xFF000000) : const Color(0xFFF8F8F8);
    final accentGreen = isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: bgColor,
        body: Center(
          child: CircularProgressIndicator(color: accentGreen),
        ),
      );
    }

    final value = _footprintValue;
    final level = _getFootprintLevel(value);
    final footprintColor = _getFootprintColor(value);
    final breakdown = _results?['breakdown'] as Map<String, dynamic>? ?? {};

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Animated background
          AnimatedBuilder(
            animation: _bgController,
            builder: (context, _) {
              final t = _bgController.value;
              return Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(
                      math.sin(t * math.pi * 2) * 0.5,
                      math.cos(t * math.pi * 2) * 0.3 - 0.3,
                    ),
                    radius: 1.8,
                    colors: [
                      footprintColor.withAlpha((30 + 20 * math.sin(t * math.pi * 4)).round()),
                      accentGreen.withAlpha((15 + 10 * math.sin(t * math.pi * 2)).round()),
                      bgColor,
                    ],
                    stops: const [0.0, 0.4, 1.0],
                  ),
                ),
              );
            },
          ),

          // Content
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SURVEY COMPLETE',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                                color: accentGreen,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Your Carbon Footprint',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: textColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(24, 8, 24, size.height * 0.02),
                    child: Column(
                      children: [
                        // Main result card
                        _ResultCard(
                          isDark: isDark,
                          accentGreen: accentGreen,
                          textColor: textColor,
                          footprintColor: footprintColor,
                          level: level,
                          icon: _getFootprintIcon(value),
                          countAnimation: _countAnimation,
                          pulseAnimation: _pulseController,
                        ),

                        const SizedBox(height: 20),

                        // Breakdown section
                        _BreakdownSection(
                          isDark: isDark,
                          accentGreen: accentGreen,
                          textColor: textColor,
                          breakdown: breakdown,
                          total: value,
                        ),

                        const SizedBox(height: 20),

                        // Create account prompt card
                        _CreateAccountCard(
                          isDark: isDark,
                          accentGreen: accentGreen,
                          textColor: textColor,
                        ),

                        const SizedBox(height: 24),

                        // Primary CTA - Create Account
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: FilledButton(
                            onPressed: _createAccount,
                            style: FilledButton.styleFrom(
                              backgroundColor: accentGreen,
                              foregroundColor: isDark ? Colors.black : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.person_add_rounded, size: 20),
                                SizedBox(width: 10),
                                Text(
                                  'Create Account to Save',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Secondary - Continue without account
                        TextButton(
                          onPressed: _continueWithoutAccount,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          child: Text(
                            'Continue without saving',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: textColor.withAlpha(120),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final bool isDark;
  final Color accentGreen;
  final Color textColor;
  final Color footprintColor;
  final String level;
  final IconData icon;
  final Animation<double> countAnimation;
  final Animation<double> pulseAnimation;

  const _ResultCard({
    required this.isDark,
    required this.accentGreen,
    required this.textColor,
    required this.footprintColor,
    required this.level,
    required this.icon,
    required this.countAnimation,
    required this.pulseAnimation,
  });

  @override
  Widget build(BuildContext context) {
    const globalAverage = CountryCO2eAverages.globalAverage;
    final border = isDark
        ? Colors.white.withOpacity(0.10)
        : footprintColor.withOpacity(0.15);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        border: Border.all(color: border, width: isDark ? 1.5 : 2),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: footprintColor.withOpacity(0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: accentGreen.withOpacity(isDark ? 0.20 : 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.eco_rounded, size: 16, color: accentGreen),
                      const SizedBox(width: 6),
                      Text(
                        'EcoCue',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: accentGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: footprintColor.withOpacity(isDark ? 0.20 : 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: footprintColor.withOpacity(0.35)),
                  ),
                  child: Text(
                    level.toUpperCase(),
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: footprintColor,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Big number
            AnimatedBuilder(
              animation: countAnimation,
              builder: (context, _) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AnimatedBuilder(
                          animation: pulseAnimation,
                          builder: (context, _) {
                            final scale = 1.0 + (pulseAnimation.value * 0.02);
                            return Transform.scale(
                              scale: scale,
                              alignment: Alignment.bottomLeft,
                              child: Text(
                                countAnimation.value.toStringAsFixed(1),
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 72,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -2,
                                  color: textColor,
                                  height: 0.95,
                                ),
                              ),
                            );
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12, left: 6),
                          child: Text(
                            'kg',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 28,
                              fontWeight: FontWeight.w600,
                              color: footprintColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'CO₂ equivalent per day',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: textColor.withOpacity(0.6),
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),

            // Progress bar
            AnimatedBuilder(
              animation: countAnimation,
              builder: (context, _) {
                return Column(
                  children: [
                    Stack(
                      children: [
                        Container(
                          height: 12,
                          decoration: BoxDecoration(
                            color: (isDark ? Colors.white : Colors.black).withOpacity(0.06),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: (countAnimation.value / 80.0).clamp(0.0, 1.0),
                          child: Container(
                            height: 12,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  footprintColor,
                                  footprintColor.withOpacity(0.7),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                        Positioned(
                          left: (globalAverage / 80.0).clamp(0.0, 1.0) *
                              (MediaQuery.of(context).size.width - 96),
                          top: -4,
                          child: Container(
                            width: 3,
                            height: 20,
                            decoration: BoxDecoration(
                              color: textColor.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.public_rounded,
                          size: 16,
                          color: textColor.withOpacity(0.5),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Global average: ~${globalAverage.toStringAsFixed(0)} kg/day',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: textColor.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BreakdownSection extends StatelessWidget {
  final bool isDark;
  final Color accentGreen;
  final Color textColor;
  final Map<String, dynamic> breakdown;
  final double total;

  const _BreakdownSection({
    required this.isDark,
    required this.accentGreen,
    required this.textColor,
    required this.breakdown,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = isDark ? Colors.white : Colors.black;

    final electricity = (breakdown['electricity'] as num?)?.toDouble() ?? 0;
    final homeFuels = (breakdown['homeFuels'] as num?)?.toDouble() ?? 0;
    final transport = (breakdown['transport'] as num?)?.toDouble() ?? 0;
    final flights = (breakdown['flights'] as num?)?.toDouble() ?? 0;
    final food = (breakdown['food'] as num?)?.toDouble() ?? 0;
    final lifestyle = (breakdown['lifestyle'] as num?)?.toDouble() ?? 0;

    final actualTotal = electricity + homeFuels + transport + flights + food + lifestyle;
    final divisor = actualTotal > 0 ? actualTotal : 1;

    int electricityPercent = ((electricity / divisor) * 100).round();
    int homeFuelsPercent = ((homeFuels / divisor) * 100).round();
    int transportPercent = ((transport / divisor) * 100).round();
    int flightsPercent = ((flights / divisor) * 100).round();
    int foodPercent = ((food / divisor) * 100).round();
    int lifestylePercent = ((lifestyle / divisor) * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: baseColor.withOpacity(isDark ? 0.04 : 0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: baseColor.withOpacity(isDark ? 0.08 : 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentGreen.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.pie_chart_rounded,
                  color: accentGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Footprint Breakdown',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _BreakdownItem(
            icon: Icons.bolt_rounded,
            label: 'Electricity',
            percentage: electricityPercent,
            color: const Color(0xFFFFB300),
            isDark: isDark,
            textColor: textColor,
          ),
          const SizedBox(height: 10),
          _BreakdownItem(
            icon: Icons.local_fire_department_rounded,
            label: 'Home Fuels',
            percentage: homeFuelsPercent,
            color: const Color(0xFFFF7043),
            isDark: isDark,
            textColor: textColor,
          ),
          const SizedBox(height: 10),
          _BreakdownItem(
            icon: Icons.directions_car_rounded,
            label: 'Transport',
            percentage: transportPercent,
            color: const Color(0xFF2196F3),
            isDark: isDark,
            textColor: textColor,
          ),
          const SizedBox(height: 10),
          _BreakdownItem(
            icon: Icons.flight_rounded,
            label: 'Flights',
            percentage: flightsPercent,
            color: const Color(0xFF9C27B0),
            isDark: isDark,
            textColor: textColor,
          ),
          const SizedBox(height: 10),
          _BreakdownItem(
            icon: Icons.restaurant_rounded,
            label: 'Food',
            percentage: foodPercent,
            color: const Color(0xFF4CAF50),
            isDark: isDark,
            textColor: textColor,
          ),
          const SizedBox(height: 10),
          _BreakdownItem(
            icon: Icons.devices_rounded,
            label: 'Lifestyle',
            percentage: lifestylePercent,
            color: const Color(0xFF00BCD4),
            isDark: isDark,
            textColor: textColor,
          ),
        ],
      ),
    );
  }
}

class _BreakdownItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int percentage;
  final Color color;
  final bool isDark;
  final Color textColor;

  const _BreakdownItem({
    required this.icon,
    required this.label,
    required this.percentage,
    required this.color,
    required this.isDark,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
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
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: textColor.withOpacity(0.85),
                    ),
                  ),
                  Text(
                    '$percentage%',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: percentage / 100,
                  backgroundColor: (isDark ? Colors.white : Colors.black).withOpacity(0.06),
                  valueColor: AlwaysStoppedAnimation(color),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CreateAccountCard extends StatelessWidget {
  final bool isDark;
  final Color accentGreen;
  final Color textColor;

  const _CreateAccountCard({
    required this.isDark,
    required this.accentGreen,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = isDark ? Colors.white : Colors.black;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentGreen.withOpacity(isDark ? 0.12 : 0.08),
            baseColor.withOpacity(isDark ? 0.04 : 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accentGreen.withOpacity(0.20),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accentGreen.withOpacity(0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.save_rounded,
              color: accentGreen,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Save your results',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Create an account to track progress, get AI tips, and join challenges.',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: textColor.withOpacity(0.65),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
