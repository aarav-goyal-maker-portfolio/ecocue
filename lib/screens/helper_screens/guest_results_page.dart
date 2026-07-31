import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:ecohealth/constants/country_co2e_averages.dart';
import 'package:ecohealth/widgets/carbon_result/footprint_verdict.dart';
import 'package:ecohealth/services/guest_session_service.dart';
import 'dart:ui' as ui;
import 'dart:math' as math;

/// Results page for guest users who completed the survey without signing in.
/// Shows carbon footprint results with the same design as CarbonFootprintResultPage.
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

    // Background animation
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    // Entry animation for staggered reveals
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    // Pulse animation for the value
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    // Count-up animation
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

    // Start animations after a short delay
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

  /// Gauge ceiling scales to the value (the old fixed /80 flattened normal
  /// footprints and clipped high ones off-scale).
  double get _gaugeMax => math.max(2 * _footprintValue, 40.0);

  /// Honest state for an invalid/missing result — replaces the old
  /// fabricated "30.0 kg". Signing up still works: the server recalculates
  /// the baseline during guest migration.
  Widget _buildInvalidState(BuildContext context, bool isDark,
      Color accentGreen, Color textColor, Color bgColor) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.calculate_outlined,
                  size: 56, color: textColor.withOpacity(0.4)),
              const SizedBox(height: 20),
              Text(
                "We couldn't calculate your footprint",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your answers are saved — create an account and we\'ll recalculate your baseline.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  color: textColor.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    context.go('/signup?guest=true');
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: accentGreen,
                    foregroundColor: isDark ? Colors.black : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Create Account',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _shareResultsCard() async {
    if (_isSharing) return;
    HapticFeedback.mediumImpact();

    final pixelRatio = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);

    setState(() => _isSharing = true);
    try {
      if (_countController.status != AnimationStatus.completed) {
        _countController.value = 1.0;
      }
      await WidgetsBinding.instance.endOfFrame;
      await Future.delayed(const Duration(milliseconds: 100));

      final boundary = _shareCardKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Share card boundary not found');
      }

      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Failed to encode share image');
      }

      final pngBytes = byteData.buffer.asUint8List();
      final file = XFile.fromData(
        pngBytes,
        mimeType: 'image/png',
        name: 'ecocue-carbon-footprint.png',
      );

      final value = _footprintValue;
      final verdict = _verdict;
      final level = verdict.label;
      final emoji = verdict.emoji;

      if (!mounted) return;

      final box = context.findRenderObject() as RenderBox?;
      final sharePositionOrigin =
          box != null ? box.localToGlobal(Offset.zero) & box.size : null;

      await Share.shareXFiles(
        [file],
        text:
            '$emoji My carbon footprint is ${value.toStringAsFixed(1)} kg CO₂e/day, rated "$level"!\n\nTrack yours with EcoCue now!\n\nDownload & Explore: https://linktr.ee/EcoCue',
        subject: 'My EcoCue Carbon Footprint Results',
        sharePositionOrigin: sharePositionOrigin,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              const Text('Couldn\'t share right now. Please try again.'),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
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
                context.go('/signup');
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
    final accentGreen =
        isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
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
    final verdict = _verdict;
    final countryInfo = _countryInfo;
    final level = verdict.label;
    final footprintColor = verdict.color;
    final summary = verdict.detail;
    final comparisonPercent = countryInfo != null
        ? ((countryInfo.avgKgPerDay - value) / countryInfo.avgKgPerDay * 100)
            .clamp(-100.0, 100.0)
            .toDouble()
        : 0.0;
    final breakdown = _results?['breakdown'] as Map<String, dynamic>? ?? {};

    if (!_hasValidFootprint) {
      return _buildInvalidState(context, isDark, accentGreen, textColor, bgColor);
    }

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Animated background with floating leaves
          AnimatedBuilder(
            animation: _bgController,
            builder: (context, _) {
              final t = _bgController.value;
              return Stack(
                children: [
                  // Gradient background
                  Container(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(
                          math.sin(t * math.pi * 2) * 0.5,
                          math.cos(t * math.pi * 2) * 0.3 - 0.3,
                        ),
                        radius: 1.8,
                        colors: [
                          footprintColor.withAlpha(
                              (30 + 20 * math.sin(t * math.pi * 4)).round()),
                          accentGreen.withAlpha(
                              (15 + 10 * math.sin(t * math.pi * 2)).round()),
                          bgColor,
                        ],
                        stops: const [0.0, 0.4, 1.0],
                      ),
                    ),
                  ),
                  // Floating leaves overlay
                  CustomPaint(
                    painter: _FloatingLeavesPainter(
                      animationValue: t,
                      isDark: isDark,
                      accentColor: accentGreen,
                      footprintColor: footprintColor,
                    ),
                    size: Size.infinite,
                  ),
                ],
              );
            },
          ),

          // Content
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
                      _GlassButton(
                        icon: Icons.ios_share_rounded,
                        isDark: isDark,
                        onPressed: _isSharing ? null : _shareResultsCard,
                        loading: _isSharing,
                        accentColor: accentGreen,
                      ),
                    ],
                  ),
                )
                    .animate(controller: _entryController)
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: -0.2, duration: 400.ms, curve: Curves.easeOut),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding:
                        EdgeInsets.fromLTRB(24, 8, 24, size.height * 0.02),
                    child: Column(
                      children: [
                        // Share card (captured for screenshot)
                        RepaintBoundary(
                          key: _shareCardKey,
                          child: _ShareableResultCard(
                            isDark: isDark,
                            accentGreen: accentGreen,
                            textColor: textColor,
                            footprintColor: footprintColor,
                            level: level,
                            icon: verdict.icon,
                            summary: summary,
                            countAnimation: _countAnimation,
                            pulseAnimation: _pulseController,
                            comparisonPercent: comparisonPercent,
                            countryAverage: countryInfo?.avgKgPerDay ?? 0,
                            countryName: countryInfo?.country ?? _country,
                            hasCountryData: countryInfo != null,
                            gaugeMax: _gaugeMax,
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

                        // Breakdown cards
                        _BreakdownSection(
                          isDark: isDark,
                          accentGreen: accentGreen,
                          textColor: textColor,
                          footprintColor: footprintColor,
                          breakdown: breakdown,
                        )
                            .animate(controller: _entryController)
                            .fadeIn(delay: 500.ms, duration: 500.ms)
                            .slideY(begin: 0.15, delay: 500.ms, duration: 500.ms),

                        const SizedBox(height: 20),

                        // Create account prompt card
                        _CreateAccountCard(
                          isDark: isDark,
                          accentGreen: accentGreen,
                          textColor: textColor,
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
                              backgroundColor: accentGreen,
                              foregroundColor:
                                  isDark ? Colors.black : Colors.white,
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
                        )
                            .animate(controller: _entryController)
                            .fadeIn(delay: 900.ms, duration: 450.ms)
                            .slideY(begin: 0.15, delay: 900.ms, duration: 450.ms),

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

// Glass-style button with blur effect
class _GlassButton extends StatelessWidget {
  final IconData icon;
  final bool isDark;
  final VoidCallback? onPressed;
  final bool loading;
  final Color? accentColor;

  const _GlassButton({
    required this.icon,
    required this.isDark,
    required this.onPressed,
    this.loading = false,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = isDark ? Colors.white : Colors.black;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: baseColor.withOpacity(isDark ? 0.08 : 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: baseColor.withOpacity(isDark ? 0.12 : 0.08),
            width: 1.5,
          ),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Center(
          child: loading
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      accentColor ?? baseColor.withOpacity(0.7),
                    ),
                  ),
                )
              : Icon(
                  icon,
                  color: onPressed == null
                      ? baseColor.withOpacity(0.35)
                      : baseColor.withOpacity(0.85),
                  size: 22,
                ),
        ),
      ),
    );
  }
}

// Main shareable result card
class _ShareableResultCard extends StatelessWidget {
  final bool isDark;
  final Color accentGreen;
  final Color textColor;
  final Color footprintColor;
  final String level;
  final IconData icon;
  final String summary;
  final Animation<double> countAnimation;
  final Animation<double> pulseAnimation;
  final double comparisonPercent;
  final double countryAverage;
  final String? countryName;
  final bool hasCountryData;

  final double gaugeMax;

  const _ShareableResultCard({
    required this.isDark,
    required this.accentGreen,
    required this.textColor,
    required this.footprintColor,
    required this.level,
    required this.icon,
    required this.summary,
    required this.countAnimation,
    required this.pulseAnimation,
    required this.comparisonPercent,
    required this.countryAverage,
    this.countryName,
    required this.hasCountryData,
    required this.gaugeMax,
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
            ? [
                BoxShadow(
                  color: footprintColor.withOpacity(0.15),
                  blurRadius: 40,
                  spreadRadius: -10,
                ),
              ]
            : [
                BoxShadow(
                  color: footprintColor.withOpacity(0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                  spreadRadius: -4,
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 40,
                  offset: const Offset(0, 16),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Gradient overlay - only in dark mode
            if (isDark)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        footprintColor.withOpacity(0.12),
                        accentGreen.withOpacity(0.06),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.3, 0.7],
                    ),
                  ),
                ),
              ),
            // Light mode: subtle top accent
            if (!isDark)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 120,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        footprintColor.withOpacity(0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            // Subtle pattern overlay - only in dark mode
            if (isDark)
              Positioned.fill(
                child: CustomPaint(
                  painter: _PatternPainter(
                    isDark: isDark,
                    color: footprintColor,
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header row
                  Row(
                    children: [
                      // EcoCue branding
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: accentGreen.withOpacity(isDark ? 0.20 : 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: accentGreen.withOpacity(0.25),
                          ),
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
                      // Level badge
                      AnimatedBuilder(
                        animation: pulseAnimation,
                        builder: (context, _) {
                          final glow = 0.15 + (pulseAnimation.value * 0.1);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: footprintColor
                                  .withOpacity(isDark ? 0.20 : 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: footprintColor.withOpacity(0.35)),
                              boxShadow: [
                                BoxShadow(
                                  color: footprintColor.withOpacity(glow),
                                  blurRadius: 12,
                                  spreadRadius: -2,
                                ),
                              ],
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
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // Big number display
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
                                  final scale =
                                      1.0 + (pulseAnimation.value * 0.02);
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
                                padding:
                                    const EdgeInsets.only(bottom: 12, left: 6),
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

                  // Animated progress bar
                  AnimatedBuilder(
                    animation: countAnimation,
                    builder: (context, _) {
                      return Column(
                        children: [
                          Stack(
                            children: [
                              // Background track
                              Container(
                                height: 12,
                                decoration: BoxDecoration(
                                  color: (isDark ? Colors.white : Colors.black)
                                      .withOpacity(0.06),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              // Progress fill
                              FractionallySizedBox(
                                widthFactor:
                                    (countAnimation.value / gaugeMax).clamp(0.0, 1.0),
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
                                    boxShadow: [
                                      BoxShadow(
                                        color: footprintColor.withOpacity(0.4),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // Country average marker (if available)
                              if (hasCountryData)
                                Positioned(
                                  left: (countryAverage / gaugeMax).clamp(0.0, 1.0) *
                                      (MediaQuery.of(context).size.width - 96),
                                  top: -4,
                                  child: Container(
                                    width: 3,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: accentGreen,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                              // Global average marker
                              Positioned(
                                left: (globalAverage / gaugeMax).clamp(0.0, 1.0) *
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
                          // Country average row (if available)
                          if (hasCountryData) ...[
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  size: 16,
                                  color: accentGreen,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '$countryName ${CountryComparisonInfo.honestLabel}: ~${countryAverage.toStringAsFixed(1)} kg/day',
                                    style: TextStyle(
                                      fontFamily: 'Lexend',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: accentGreen,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                          ],
                          // Global average row
                          Row(
                            children: [
                              Icon(
                                Icons.public_rounded,
                                size: 16,
                                color: textColor.withOpacity(0.5),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Global average (all sectors): ~${globalAverage.toStringAsFixed(0)} kg/day',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: textColor.withOpacity(0.5),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // Comparison badges row
                          Builder(
                            builder: (context) {
                              final globalCompare =
                                  ((globalAverage - countAnimation.value) /
                                          globalAverage *
                                          100)
                                      .clamp(-100.0, 100.0);
                              return Row(
                                children: [
                                  if (hasCountryData && comparisonPercent != 0)
                                    _ComparisonBadge(
                                      icon: Icons.location_on_rounded,
                                      percent: comparisonPercent,
                                    ),
                                  if (hasCountryData && comparisonPercent != 0)
                                    const SizedBox(width: 8),
                                  if (globalCompare != 0)
                                    _ComparisonBadge(
                                      icon: Icons.public_rounded,
                                      percent: globalCompare,
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Summary with icon
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: (isDark ? Colors.white : Colors.black)
                          .withOpacity(0.04),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: (isDark ? Colors.white : Colors.black)
                            .withOpacity(0.06),
                      ),
                    ),
                    child: Row(
                      children: [
                        AnimatedBuilder(
                          animation: pulseAnimation,
                          builder: (context, _) {
                            final scale = 1.0 + (pulseAnimation.value * 0.08);
                            return Transform.scale(
                              scale: scale,
                              child: Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: [
                                      footprintColor.withOpacity(0.25),
                                      footprintColor.withOpacity(0.10),
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: footprintColor.withOpacity(0.25),
                                      blurRadius: 16,
                                      spreadRadius: 0,
                                    ),
                                  ],
                                ),
                                child: Icon(icon, size: 26, color: footprintColor),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            summary,
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: textColor.withOpacity(0.85),
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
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
}

// Breakdown section with category percentages
class _BreakdownSection extends StatelessWidget {
  final bool isDark;
  final Color accentGreen;
  final Color textColor;
  final Color footprintColor;
  final Map<String, dynamic> breakdown;

  const _BreakdownSection({
    required this.isDark,
    required this.accentGreen,
    required this.textColor,
    required this.footprintColor,
    required this.breakdown,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = isDark ? Colors.white : Colors.black;

    final electricity = (breakdown['electricity'] as num?)?.toDouble() ?? 0.0;
    final homeFuels = (breakdown['homeFuels'] as num?)?.toDouble() ?? 0.0;
    final transport = (breakdown['transport'] as num?)?.toDouble() ?? 0.0;
    final flights = (breakdown['flights'] as num?)?.toDouble() ?? 0.0;
    final food = (breakdown['food'] as num?)?.toDouble() ?? 0.0;
    final lifestyle = (breakdown['lifestyle'] as num?)?.toDouble() ?? 0.0;

    final total =
        electricity + homeFuels + transport + flights + food + lifestyle;

    // No breakdown → say so honestly (the old code fabricated a
    // 12/12/22/22/17/15 split and presented it as the user's data).
    if (total <= 0) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: baseColor.withOpacity(isDark ? 0.04 : 0.03),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: baseColor.withOpacity(isDark ? 0.08 : 0.06),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.pie_chart_outline_rounded,
                color: textColor.withOpacity(0.4), size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Category breakdown isn\'t available for this result.',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 13,
                  color: textColor.withOpacity(0.6),
                ),
              ),
            ),
          ],
        ),
      );
    }

    int electricityPercent, homeFuelsPercent, transportPercent, flightsPercent,
        foodPercent, lifestylePercent;

    {
      electricityPercent = ((electricity / total) * 100).round();
      homeFuelsPercent = ((homeFuels / total) * 100).round();
      transportPercent = ((transport / total) * 100).round();
      flightsPercent = ((flights / total) * 100).round();
      foodPercent = ((food / total) * 100).round();
      lifestylePercent = ((lifestyle / total) * 100).round();

      final sum = electricityPercent +
          homeFuelsPercent +
          transportPercent +
          flightsPercent +
          foodPercent +
          lifestylePercent;
      if (sum != 100) {
        final diff = 100 - sum;
        final percentages = [
          electricityPercent,
          homeFuelsPercent,
          transportPercent,
          flightsPercent,
          foodPercent,
          lifestylePercent
        ];
        final maxVal = percentages.reduce((a, b) => a > b ? a : b);
        if (electricityPercent == maxVal) {
          electricityPercent += diff;
        } else if (homeFuelsPercent == maxVal) {
          homeFuelsPercent += diff;
        } else if (transportPercent == maxVal) {
          transportPercent += diff;
        } else if (flightsPercent == maxVal) {
          flightsPercent += diff;
        } else if (foodPercent == maxVal) {
          foodPercent += diff;
        } else {
          lifestylePercent += diff;
        }
      }
    }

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
                'What Makes Up Your Footprint',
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
            kg: electricity,
            percentage: electricityPercent,
            color: const Color(0xFFFFB300),
            isDark: isDark,
            textColor: textColor,
          ),
          const SizedBox(height: 10),
          _BreakdownItem(
            icon: Icons.local_fire_department_rounded,
            label: 'Home Fuels',
            kg: homeFuels,
            percentage: homeFuelsPercent,
            color: const Color(0xFFFF7043),
            isDark: isDark,
            textColor: textColor,
          ),
          const SizedBox(height: 10),
          _BreakdownItem(
            icon: Icons.directions_car_rounded,
            label: 'Transport',
            kg: transport,
            percentage: transportPercent,
            color: const Color(0xFF2196F3),
            isDark: isDark,
            textColor: textColor,
          ),
          const SizedBox(height: 10),
          _BreakdownItem(
            icon: Icons.flight_rounded,
            label: 'Flights',
            kg: flights,
            percentage: flightsPercent,
            color: const Color(0xFF9C27B0),
            isDark: isDark,
            textColor: textColor,
          ),
          const SizedBox(height: 10),
          _BreakdownItem(
            icon: Icons.restaurant_rounded,
            label: 'Food',
            kg: food,
            percentage: foodPercent,
            color: const Color(0xFF4CAF50),
            isDark: isDark,
            textColor: textColor,
          ),
          const SizedBox(height: 10),
          _BreakdownItem(
            icon: Icons.devices_rounded,
            label: 'Lifestyle',
            kg: lifestyle,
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
  final double kg;
  final int percentage;
  final Color color;
  final bool isDark;
  final Color textColor;

  const _BreakdownItem({
    required this.icon,
    required this.label,
    required this.kg,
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
                    '${kg.toStringAsFixed(1)} kg · $percentage%',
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
                  backgroundColor:
                      (isDark ? Colors.white : Colors.black).withOpacity(0.06),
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
              boxShadow: [
                BoxShadow(
                  color: accentGreen.withOpacity(0.20),
                  blurRadius: 12,
                  spreadRadius: -2,
                ),
              ],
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

// Small comparison badge with icon and percentage
class _ComparisonBadge extends StatelessWidget {
  final IconData icon;
  final double percent;

  const _ComparisonBadge({
    required this.icon,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = percent > 0;
    final color = isPositive ? const Color(0xFF00C853) : const Color(0xFFFF5252);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Icon(
            isPositive
                ? Icons.arrow_downward_rounded
                : Icons.arrow_upward_rounded,
            size: 10,
            color: color,
          ),
          Text(
            '${percent.abs().toStringAsFixed(0)}%',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// Floating leaves painter
class _FloatingLeavesPainter extends CustomPainter {
  final double animationValue;
  final bool isDark;
  final Color accentColor;
  final Color footprintColor;

  _FloatingLeavesPainter({
    required this.animationValue,
    required this.isDark,
    required this.accentColor,
    required this.footprintColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);

    // Draw floating leaf particles
    for (int i = 0; i < 12; i++) {
      final baseX = random.nextDouble() * size.width;
      final baseY = random.nextDouble() * size.height;
      final leafSize = 8 + random.nextDouble() * 12;
      final speed = 0.3 + random.nextDouble() * 0.5;
      final wobble = math.sin((animationValue + i * 0.15) * 2 * math.pi) * 25;
      final rotation = animationValue * math.pi * 2 * (0.5 + random.nextDouble());

      final x = baseX + wobble;
      final y = (baseY + animationValue * size.height * speed) %
          (size.height + 50);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rotation);

      // Draw leaf shape
      final leafPaint = Paint()
        ..color = accentColor.withOpacity(
            (isDark ? 0.25 : 0.18) + random.nextDouble() * 0.08);

      final path = Path()
        ..moveTo(0, -leafSize / 2)
        ..quadraticBezierTo(leafSize / 3, -leafSize / 4, leafSize / 4, 0)
        ..quadraticBezierTo(leafSize / 3, leafSize / 4, 0, leafSize / 2)
        ..quadraticBezierTo(-leafSize / 3, leafSize / 4, -leafSize / 4, 0)
        ..quadraticBezierTo(-leafSize / 3, -leafSize / 4, 0, -leafSize / 2);

      canvas.drawPath(path, leafPaint);
      canvas.restore();
    }

    // Draw subtle glow orbs
    for (int i = 0; i < 5; i++) {
      final orbX = random.nextDouble() * size.width;
      final orbY = random.nextDouble() * size.height * 0.7;
      final orbSize = 60 + random.nextDouble() * 80;
      final phase = (animationValue + i * 0.2) * 2 * math.pi;
      final opacity = 0.03 + math.sin(phase).abs() * 0.04;

      final orbPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            footprintColor.withOpacity(opacity),
            footprintColor.withOpacity(0),
          ],
        ).createShader(
            Rect.fromCircle(center: Offset(orbX, orbY), radius: orbSize));

      canvas.drawCircle(Offset(orbX, orbY), orbSize, orbPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FloatingLeavesPainter oldDelegate) =>
      animationValue != oldDelegate.animationValue;
}

// Subtle pattern painter for card background
class _PatternPainter extends CustomPainter {
  final bool isDark;
  final Color color;

  _PatternPainter({required this.isDark, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(isDark ? 0.03 : 0.02)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Draw subtle diagonal lines
    for (double i = -size.height; i < size.width + size.height; i += 40) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
