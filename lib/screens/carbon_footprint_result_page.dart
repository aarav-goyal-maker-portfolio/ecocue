import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/services/eco_points_service.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/services/notification_service.dart';
import 'package:ecohealth/widgets/carbon_result/footprint_verdict.dart';
import 'package:ecohealth/widgets/carbon_result/result_hero_card.dart';
import 'package:ecohealth/widgets/carbon_result/result_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CarbonFootprintResultPage extends StatefulWidget {
  final double carbonFootprint;
  final double? electricityCarbon;
  final double? homeFuelsCarbon;
  final double? transportCarbon;
  final double? flightsCarbon;
  final double? foodCarbon;
  final double? lifestyleCarbon;
  final String? country;
  final bool fromDashboard;

  /// Full server carbonData (methodology v2): verdict, countryComparison,
  /// annualEstimate, comparableDaily. Null for cached pre-v2 entries —
  /// the page then computes an identical verdict client-side.
  final Map<String, dynamic>? carbonData;

  const CarbonFootprintResultPage({
    super.key,
    required this.carbonFootprint,
    this.electricityCarbon,
    this.homeFuelsCarbon,
    this.transportCarbon,
    this.flightsCarbon,
    this.foodCarbon,
    this.lifestyleCarbon,
    this.country,
    this.fromDashboard = false,
    this.carbonData,
  });

  @override
  State<CarbonFootprintResultPage> createState() =>
      _CarbonFootprintResultPageState();
}

class _CarbonFootprintResultPageState extends State<CarbonFootprintResultPage>
    with TickerProviderStateMixin {
  late AnimationController _countController;
  late AnimationController _pulseController;
  late AnimationController _bgController;
  late AnimationController _entryController;
  late Animation<double> _countAnimation;
  final GlobalKey _shareCardKey = GlobalKey();
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();

    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _countController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    // No fabricated fallback: an invalid value renders an honest empty
    // state in build() instead of a fake 30.0.
    final footprintValue = _hasValidFootprint ? widget.carbonFootprint : 0.0;

    _countAnimation = Tween<double>(
      begin: 0.0,
      end: footprintValue,
    ).animate(CurvedAnimation(
      parent: _countController,
      curve: Curves.easeOutCubic,
    ));

    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        _entryController.forward();
        Future.delayed(const Duration(milliseconds: 400), () {
          if (mounted) _countController.forward();
        });
      }
    });
  }

  @override
  void dispose() {
    _countController.dispose();
    _pulseController.dispose();
    _bgController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  /// Leaves the onboarding result page. This is the end of initial setup —
  /// the one moment we pitch notifications (U1): the user has just seen their
  /// baseline, so "we'll remind you to log daily" lands with context. Shown
  /// at most once ever (notif_prompt_shown), and only if the OS permission
  /// isn't already granted.
  Future<void> _continueToDashboard() async {
    // Clear caches to ensure fresh data on dashboard after onboarding
    WeeklySummaryService.clearCache();
    EcoPointsService.clearCache();
    Provider.of<EcoPointsProvider>(context, listen: false)
        .refreshProfile(forceRefresh: true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final shown = prefs.getBool('notif_prompt_shown') ?? false;
      final granted = await NotificationService.isPermissionGranted();
      if (!shown && !granted) {
        await prefs.setBool('notif_prompt_shown', true);
        if (mounted) {
          context.go('/notification-permission?from=onboarding');
        }
        return;
      }
    } catch (_) {
      // The pitch must never block reaching the dashboard.
    }
    if (mounted) context.go('/dashboard');
  }

  void _close() {
    HapticFeedback.lightImpact();
    if (widget.fromDashboard) {
      context.pop();
    } else {
      _continueToDashboard();
    }
  }

  bool get _hasValidFootprint {
    final value = widget.carbonFootprint;
    return !value.isNaN && !value.isInfinite && value > 0;
  }

  double get _footprintValue =>
      _hasValidFootprint ? widget.carbonFootprint : 0.0;

  /// Global-target verdict (server-provided, or identical client bands).
  FootprintVerdict get _verdict =>
      FootprintVerdict.resolve(widget.carbonData?['verdict'], _footprintValue);

  /// National number as honest context — never the verdict.
  CountryComparisonInfo? get _countryInfo => CountryComparisonInfo.resolve(
      widget.carbonData?['countryComparison'], widget.country);

  Future<void> _share() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    await shareResultCard(
      context: context,
      boundaryKey: _shareCardKey,
      countController: _countController,
      value: _footprintValue,
      verdict: _verdict,
    );
    if (mounted) setState(() => _isSharing = false);
  }

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    final size = MediaQuery.sizeOf(context);

    if (!_hasValidFootprint) {
      return ResultInvalidState(
        message:
            'Something went wrong with the calculation. Your answers are saved — please try again from the dashboard.',
        ctaLabel: 'Continue to Dashboard',
        onPressed: _close,
      );
    }

    final value = _footprintValue;
    final verdict = _verdict;

    return Scaffold(
      backgroundColor: eco.background,
      body: Stack(
        children: [
          ResultBackground(
            animation: _bgController,
            footprintColor: verdict.color,
          ),
          SafeArea(
            child: Column(
              children: [
                ResultHeader(
                  kicker:
                      widget.fromDashboard ? 'YOUR BASELINE' : 'SURVEY COMPLETE',
                  title: widget.fromDashboard
                      ? 'Carbon Footprint Profile'
                      : 'Your Carbon Footprint',
                  leading: ResultGlassButton(
                    icon: Icons.close_rounded,
                    semanticLabel: 'Close',
                    onPressed: _close,
                  ),
                  sharing: _isSharing,
                  onShare: _share,
                )
                    .animate(controller: _entryController)
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: -0.2, duration: 400.ms, curve: Curves.easeOut),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(24, 8, 24, size.height * 0.04),
                    child: Column(
                      children: [
                        // Share card (captured for screenshot)
                        RepaintBoundary(
                          key: _shareCardKey,
                          child: ResultHeroCard(
                            isDark: context.isDarkMode,
                            accentGreen: eco.accent,
                            textColor: eco.textBody,
                            verdict: verdict,
                            countryInfo: _countryInfo,
                            countAnimation: _countAnimation,
                            pulseAnimation: _pulseController,
                            heroValue: value,
                          ),
                        )
                            .animate(controller: _entryController)
                            .fadeIn(delay: 200.ms, duration: 600.ms)
                            .slideY(
                                begin: 0.1,
                                delay: 200.ms,
                                duration: 600.ms,
                                curve: Curves.easeOutCubic)
                            .scale(
                                begin: const Offset(0.95, 0.95),
                                delay: 200.ms,
                                duration: 600.ms),

                        const SizedBox(height: 20),

                        ResultBreakdownSection(
                          electricity: widget.electricityCarbon,
                          homeFuels: widget.homeFuelsCarbon,
                          transport: widget.transportCarbon,
                          flights: widget.flightsCarbon,
                          food: widget.foodCarbon,
                          lifestyle: widget.lifestyleCarbon,
                        )
                            .animate(controller: _entryController)
                            .fadeIn(delay: 500.ms, duration: 500.ms)
                            .slideY(begin: 0.15, delay: 500.ms, duration: 500.ms),

                        const SizedBox(height: 20),

                        const ResultInfoCard(
                          icon: Icons.auto_awesome_rounded,
                          title: 'Ready to reduce your impact?',
                          subtitle:
                              'Explore AI-powered tips and daily challenges.',
                        )
                            .animate(controller: _entryController)
                            .fadeIn(delay: 700.ms, duration: 450.ms)
                            .slideY(begin: 0.12, delay: 700.ms, duration: 450.ms),

                        // Continue button — onboarding flow only (not when
                        // viewing the baseline from the dashboard).
                        if (!widget.fromDashboard) ...[
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: FilledButton(
                              onPressed: () {
                                HapticFeedback.mediumImpact();
                                _continueToDashboard();
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: eco.accent,
                                foregroundColor: eco.onAccent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 0,
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Continue to Dashboard',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Icon(Icons.arrow_forward_rounded, size: 20),
                                ],
                              ),
                            ),
                          )
                              .animate(controller: _entryController)
                              .fadeIn(delay: 900.ms, duration: 450.ms)
                              .slideY(
                                  begin: 0.15, delay: 900.ms, duration: 450.ms),
                        ],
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
