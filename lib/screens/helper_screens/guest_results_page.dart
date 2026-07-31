import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/guest_session_service.dart';
import 'package:ecohealth/widgets/carbon_result/footprint_verdict.dart';
import 'package:ecohealth/widgets/carbon_result/result_hero_card.dart';
import 'package:ecohealth/widgets/carbon_result/result_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

/// Results page for guest users who completed the survey without signing in.
/// Same shared result experience as CarbonFootprintResultPage, plus the
/// save-your-results funnel (create account / preview / continue without).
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
  late AnimationController _entryController;
  late Animation<double> _countAnimation;
  final GlobalKey _shareCardKey = GlobalKey();
  bool _isSharing = false;

  Map<String, dynamic>? _results;
  bool _isLoading = true;
  double _carbonFootprint = 0;
  String? _country;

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

    _countAnimation = Tween<double>(begin: 0.0, end: 0.0).animate(
      CurvedAnimation(parent: _countController, curve: Curves.easeOutCubic),
    );

    _loadResults();
  }

  Future<void> _loadResults() async {
    final results = await GuestSessionService.getResults();
    final country = await GuestSessionService.getCountry();

    if (results == null) {
      // No results found, go back to signup
      if (mounted) {
        context.go('/signup');
      }
      return;
    }

    // No fabricated fallback: an invalid value renders an honest empty
    // state in build() instead of a fake 30.0.
    final footprintValue =
        (results['totalCarbonFootprint'] as num?)?.toDouble() ?? 0.0;
    final safeFootprint =
        footprintValue.isNaN || footprintValue.isInfinite || footprintValue <= 0
            ? 0.0
            : footprintValue;

    setState(() {
      _results = results;
      _carbonFootprint = safeFootprint;
      _country = country;
      _isLoading = false;
    });

    _countAnimation = Tween<double>(
      begin: 0.0,
      end: safeFootprint,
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

  bool get _hasValidFootprint => _carbonFootprint > 0;

  double get _footprintValue => _hasValidFootprint ? _carbonFootprint : 0.0;

  /// Global-target verdict (server-provided, or identical client bands).
  FootprintVerdict get _verdict =>
      FootprintVerdict.resolve(_results?['verdict'], _footprintValue);

  /// National number as honest context — never the verdict.
  CountryComparisonInfo? get _countryInfo =>
      CountryComparisonInfo.resolve(_results?['countryComparison'], _country);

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

  void _createAccount() {
    HapticFeedback.mediumImpact();
    context.go('/signup?guest=true');
  }

  void _continueWithoutAccount() {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Continue without saving?',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        content: const Text(
          'Your carbon footprint data will not be saved. You can calculate again anytime, but you\'ll need to retake the survey.',
          style: TextStyle(fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Go Back'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await GuestSessionService.clearGuestData();
              if (mounted) {
                context.go('/signup');
              }
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    final size = MediaQuery.sizeOf(context);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: eco.background,
        body: Center(
          child: CircularProgressIndicator(color: eco.accent),
        ),
      );
    }

    if (!_hasValidFootprint) {
      return ResultInvalidState(
        message:
            'Your answers are saved — create an account and we\'ll recalculate your baseline.',
        ctaLabel: 'Create Account',
        onPressed: () => context.push('/signup?guest=true'),
      );
    }

    final value = _footprintValue;
    final verdict = _verdict;
    final breakdown = _results?['breakdown'] as Map<String, dynamic>? ?? {};
    double? cat(String key) => (breakdown[key] as num?)?.toDouble();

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
                  kicker: 'SURVEY COMPLETE',
                  title: 'Your Carbon Footprint',
                  sharing: _isSharing,
                  onShare: _share,
                )
                    .animate(controller: _entryController)
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: -0.2, duration: 400.ms, curve: Curves.easeOut),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(24, 8, 24, size.height * 0.02),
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
                          electricity: cat('electricity'),
                          homeFuels: cat('homeFuels'),
                          transport: cat('transport'),
                          flights: cat('flights'),
                          food: cat('food'),
                          lifestyle: cat('lifestyle'),
                        )
                            .animate(controller: _entryController)
                            .fadeIn(delay: 500.ms, duration: 500.ms)
                            .slideY(begin: 0.15, delay: 500.ms, duration: 500.ms),

                        const SizedBox(height: 20),

                        const ResultInfoCard(
                          icon: Icons.save_rounded,
                          title: 'Save your results',
                          subtitle:
                              'Create an account to track progress, get AI tips, and join challenges.',
                        )
                            .animate(controller: _entryController)
                            .fadeIn(delay: 700.ms, duration: 450.ms)
                            .slideY(begin: 0.12, delay: 700.ms, duration: 450.ms),

                        const SizedBox(height: 24),

                        // Primary CTA - Create Account
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: FilledButton(
                            onPressed: _createAccount,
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
                                Icon(Icons.person_add_rounded, size: 20),
                                SizedBox(width: 10),
                                Text(
                                  'Create Account to Save',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                            .animate(controller: _entryController)
                            .fadeIn(delay: 900.ms, duration: 450.ms)
                            .slideY(begin: 0.15, delay: 900.ms, duration: 450.ms),

                        const SizedBox(height: 12),

                        // Preview what the app looks like before the ask
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              context.push('/guest-dashboard');
                            },
                            icon: const Icon(Icons.space_dashboard_rounded,
                                size: 18),
                            label: const Text(
                              'Preview the app',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: eco.accent,
                              side: BorderSide(
                                  color: eco.accent.withValues(alpha: 0.5)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        )
                            .animate(controller: _entryController)
                            .fadeIn(delay: 1000.ms, duration: 450.ms),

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
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: eco.textBody.withAlpha(150),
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
