import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/connectivity_provider.dart';
import 'package:ecohealth/core/provider/user_profile_provider.dart';
import 'package:ecohealth/app/app_startup.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:ecohealth/services/notification_service.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/services/onboarding_service.dart';
import 'package:ecohealth/services/version_service.dart';
import 'package:ecohealth/services/guest_session_service.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with TickerProviderStateMixin {
  late final AnimationController _mainController;
  late final AnimationController _pulseController;
  late final AnimationController _particleController;
  late final List<_FloatingParticle> _particles;
  bool _hasNavigated = false;

  // Loading state tracking
  bool _isUserSignedIn = false;
  String _currentLoadingStep = 'Starting';
  bool _hasCheckedAuth = false;

  // Navigation readiness tracking (run checks in parallel with animation)
  bool _animationComplete = false;
  bool _navigationChecksComplete = false;
  String? _navigationTarget; // null = not ready, otherwise the route to navigate to
  Future<void>? _carbonPrefetchFuture;

  @override
  void initState() {
    super.initState();

    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    final random = math.Random(42);
    _particles = List.generate(20, (_) => _FloatingParticle.random(random));

    _mainController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationComplete = true;
        _tryNavigate(); // Navigate immediately if checks are done
      }
    });

    _mainController.forward();

    // Start navigation checks early (parallel with animation)
    _runNavigationChecks();

    // Preload data in background (non-blocking, fire-and-forget)
    _preloadDataInBackground();
  }

  /// Runs navigation checks in parallel with animation.
  /// Sets _navigationTarget when ready.
  Future<void> _runNavigationChecks() async {
    try {
      // Run Firebase init and connectivity check in parallel
      final results = await Future.wait([
        AppStartup.ensureInitialized().then((_) => true).catchError((_) => true),
        context.read<ConnectivityProvider>().checkConnection(),
      ]);

      if (!mounted) return;

      final isConnected = results[1];

      // Check for required updates (only if connected)
      if (isConnected) {
        try {
          final updateRequired = await VersionService.checkUpdateRequired();
          if (updateRequired && mounted) {
            _navigationTarget = '/update-required';
            _navigationChecksComplete = true;
            _tryNavigate();
            return;
          }
        } catch (_) {
          // Non-blocking: continue if version check fails
        }
      }

      if (!mounted) return;

      final isSignedIn = context.read<AuthProvider>().isSignedIn;

      // Initialize notifications in background (don't wait)
      if (isSignedIn) {
        NotificationService.initializeForReturningUser().catchError((_) {});
      }

      if (!isConnected) {
        final destination = isSignedIn ? '/dashboard' : '/onboarding';
        final from = Uri.encodeComponent(destination);
        _navigationTarget = '/no-connection?from=$from';
      } else if (!isSignedIn) {
        // Check if guest has already completed the survey
        final hasGuestResults = await GuestSessionService.hasCompletedSurvey();
        if (hasGuestResults) {
          _navigationTarget = '/guest-results';
        } else {
          _navigationTarget = '/onboarding';
        }
      } else {
        // User is signed in - check if onboarding is completed
        _updateLoadingStep('Checking profile');
        final onboardingCompleted = await OnboardingService.isOnboardingCompleted();
        if (!mounted) return;

        if (onboardingCompleted) {
          _navigationTarget = '/dashboard';
        } else {
          // Onboarding incomplete - send to survey
          _navigationTarget = '/survey';
        }
      }

      // If we're headed to the dashboard, ensure data is ready
      // so the dashboard doesn't flash loaders.
      if (isConnected && isSignedIn && _navigationTarget == '/dashboard') {
        _updateLoadingStep('Loading your profile');

        // Store provider reference before async gap
        final userProfileProvider = context.read<UserProfileProvider>();
        await userProfileProvider.refreshProfile(forceRefresh: true).catchError((_) {});
        if (!mounted) return;

        // Precache profile picture and wait for it to complete
        final profilePictureUrl = userProfileProvider.profilePictureUrl;
        if (profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
          _updateLoadingStep('Loading profile picture');
          if (mounted) {
            await precacheImage(CachedNetworkImageProvider(profilePictureUrl), context).catchError((_) {});
          }
          if (!mounted) return;
        }

        _updateLoadingStep('Loading carbon footprint');
        await _ensureCarbonFootprintPrefetched(forceRefresh: true).catchError((_) {});
        if (!mounted) return;
        _updateLoadingStep('Preparing dashboard');
      }

      _navigationChecksComplete = true;
      _tryNavigate();
    } catch (_) {
      // Fallback: just go to onboarding if everything fails
      _navigationTarget = '/onboarding';
      _navigationChecksComplete = true;
      _tryNavigate();
    }
  }

  Future<void> _ensureCarbonFootprintPrefetched({required bool forceRefresh}) {
    _carbonPrefetchFuture ??= _prefetchCarbonFootprintData(forceRefresh: forceRefresh);
    return _carbonPrefetchFuture!;
  }

  Future<void> _prefetchCarbonFootprintData({required bool forceRefresh}) async {
    await Future.wait<void>([
      BaselineFootprintCache.fetchAndCache(forceRefresh: forceRefresh)
          .then((_) {})
          .catchError((_) {}),
      WeeklySummaryService.getWeeklySummary(forceRefresh: forceRefresh)
          .then((_) {})
          .catchError((_) {}),
    ]).timeout(const Duration(seconds: 12), onTimeout: () => <void>[]);
  }

  /// Navigate only when both animation is complete AND checks are done.
  void _tryNavigate() {
    if (_hasNavigated || !mounted) return;
    if (!_animationComplete || !_navigationChecksComplete) return;
    if (_navigationTarget == null) return;

    _hasNavigated = true;
    context.go(_navigationTarget!);
  }

  void _updateLoadingStep(String step) {
    if (mounted) {
      setState(() => _currentLoadingStep = step);
    }
  }

  /// Preloads data in background without blocking the splash animation.
  /// Failures are silently ignored - the dashboard will handle loading if needed.
  Future<void> _preloadDataInBackground() async {
    try {
      _updateLoadingStep('Checking connection');

      final isConnected =
          await context.read<ConnectivityProvider>().checkConnection();
      if (!isConnected) {
        _updateLoadingStep('Offline mode');
        return;
      }

      final authProvider = context.read<AuthProvider>();

      // Small delay to let auth provider initialize
      await Future.delayed(const Duration(milliseconds: 50));

      setState(() {
        _hasCheckedAuth = true;
        _isUserSignedIn = authProvider.isSignedIn;
      });

      if (!mounted || !authProvider.isSignedIn) {
        _updateLoadingStep('Getting ready');
        return;
      }

      // User is signed in - show detailed loading steps
      _updateLoadingStep('Loading your profile');

      final ecoPointsProvider = context.read<EcoPointsProvider>();
      final challengeProvider = context.read<ChallengeProvider>();
      final userProfileProvider = context.read<UserProfileProvider>();

      // Load EcoPoints and UserProfile in parallel (most important)
      await Future.wait([
        ecoPointsProvider.refreshProfile(forceRefresh: true).catchError((_) {}),
        userProfileProvider.refreshProfile(forceRefresh: true).catchError((_) {}),
      ]);

      if (!mounted) return;

      // Precache profile picture if available (uses CachedNetworkImage for disk caching)
      final profilePictureUrl = userProfileProvider.profilePictureUrl;
      if (profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
        precacheImage(CachedNetworkImageProvider(profilePictureUrl), context).catchError((_) {});
      }

      if (!mounted) return;
      _updateLoadingStep('Fetching eco points');

      // Load challenges
      await challengeProvider.refresh().catchError((_) {});

      if (!mounted) return;
      _updateLoadingStep('Loading carbon footprint');

      // Kick off carbon data preload (shared with navigation checks)
      await _ensureCarbonFootprintPrefetched(forceRefresh: true).catchError((_) {});

      if (!mounted) return;
      _updateLoadingStep('Preparing dashboard');

      // Load weekly summary
      // (Already included in carbon prefetch above)

      if (!mounted) return;
      _updateLoadingStep('Almost ready');
    } catch (_) {
      // Silently ignore all errors - dashboard will handle loading
      _updateLoadingStep('Finishing up');
    }
  }

  @override
  void dispose() {
    _mainController.dispose();
    _pulseController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Colors matching main app theme
    final bgColor = isDark ? const Color(0xFF000000) : const Color(0xFFF5F5F5);
    final accentGreen =
        isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final subtleGreen =
        isDark ? const Color(0xFF2B4724) : const Color(0xFFE8F5E8);

    return Scaffold(
      backgroundColor: bgColor,
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _mainController,
          _pulseController,
          _particleController,
        ]),
        builder: (context, _) {
          final t = _mainController.value;
          final pulseT = _pulseController.value;

          // Use actual loading step for signed-in users, generic text for others
          final String statusText;
          if (!_hasCheckedAuth) {
            // Still initializing
            statusText = 'Starting…';
          } else if (!_isUserSignedIn) {
            // Not logged in - show simple generic messages based on animation
            statusText = switch (t) {
              < 0.3 => 'Starting…',
              < 0.7 => 'Getting ready…',
              _ => 'Almost there…',
            };
          } else {
            // Logged in - show actual loading step
            statusText = '$_currentLoadingStep…';
          }

          // Animation phases
          final logoFade = Curves.easeOut.transform((t / 0.3).clamp(0.0, 1.0));
          final logoScale =
              0.8 +
              0.2 * Curves.elasticOut.transform((t / 0.5).clamp(0.0, 1.0));
          final taglineFade = Curves.easeOut.transform(
            ((t - 0.2) / 0.3).clamp(0.0, 1.0),
          );
          final taglineSlide =
              30 *
              (1 - Curves.easeOut.transform(((t - 0.2) / 0.3).clamp(0.0, 1.0)));
          final ringProgress = Curves.easeInOut.transform(
            ((t - 0.1) / 0.7).clamp(0.0, 1.0),
          );
          final glowIntensity = 0.3 + 0.2 * math.sin(pulseT * math.pi);

          return Stack(
            children: [
              // Animated gradient background
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.3),
                      radius: 1.5,
                      colors: [
                        Color.lerp(bgColor, subtleGreen, 0.15 * t)!,
                        bgColor,
                      ],
                    ),
                  ),
                ),
              ),

              // Floating particles
              ...List.generate(_particles.length, (i) {
                final particle = _particles[i];
                final particleT =
                    (_particleController.value + particle.offset) % 1.0;
                final y = size.height * (1.2 - particleT * 1.4);
                final x =
                    size.width * particle.x +
                    math.sin(particleT * math.pi * 2 + particle.offset * 10) *
                        30;
                final opacity =
                    math.sin(particleT * math.pi) * particle.opacity * t;

                return Positioned(
                  left: x,
                  top: y,
                  child: Container(
                    width: particle.size,
                    height: particle.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accentGreen.withOpacity(opacity.clamp(0.0, 1.0)),
                    ),
                  ),
                );
              }),

              // Center content
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Animated ring with glow
                    Transform.scale(
                      scale: logoScale,
                      child: Opacity(
                        opacity: logoFade,
                        child: SizedBox(
                          width: 140,
                          height: 140,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Glow effect
                              Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: accentGreen.withOpacity(
                                        glowIntensity * logoFade,
                                      ),
                                      blurRadius: 40,
                                      spreadRadius: 10,
                                    ),
                                  ],
                                ),
                              ),
                              // Progress ring
                              CustomPaint(
                                size: const Size(120, 120),
                                painter: _RingPainter(
                                  progress: ringProgress,
                                  color: accentGreen,
                                  bgColor:
                                      isDark
                                          ? Colors.white.withOpacity(0.1)
                                          : Colors.black.withOpacity(0.1),
                                  strokeWidth: 4,
                                ),
                              ),
                              // Leaf icon
                              Icon(
                                Icons.eco_rounded,
                                size: 48,
                                color: accentGreen,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Logo text
                    Transform.scale(
                      scale: logoScale,
                      child: Opacity(
                        opacity: logoFade,
                        child: RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 42,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1,
                            ),
                            children: [
                              TextSpan(
                                text: 'Eco',
                                style: TextStyle(color: textColor),
                              ),
                              TextSpan(
                                text: 'Cue',
                                style: TextStyle(color: accentGreen),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Tagline with slide animation
                    Transform.translate(
                      offset: Offset(0, taglineSlide),
                      child: Opacity(
                        opacity: taglineFade,
                        child: Text(
                          'Small steps. Big impact.',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            color: textColor.withOpacity(0.6),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom progress indicator
              Positioned(
                left: 0,
                right: 0,
                bottom: size.height * 0.1,
                child: Opacity(
                  opacity: logoFade,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          switchInCurve: Curves.easeOut,
                          switchOutCurve: Curves.easeIn,
                          child: Text(
                            statusText,
                            key: ValueKey(statusText),
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: textColor.withOpacity(0.55),
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: 120,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: t,
                              backgroundColor:
                                  isDark
                                      ? Colors.white.withOpacity(0.1)
                                      : Colors.black.withOpacity(0.1),
                              valueColor: AlwaysStoppedAnimation(accentGreen),
                              minHeight: 3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FloatingParticle {
  final double x;
  final double offset;
  final double size;
  final double opacity;

  const _FloatingParticle({
    required this.x,
    required this.offset,
    required this.size,
    required this.opacity,
  });

  factory _FloatingParticle.random(math.Random random) {
    return _FloatingParticle(
      x: random.nextDouble(),
      offset: random.nextDouble(),
      size: 3 + random.nextDouble() * 5,
      opacity: 0.2 + random.nextDouble() * 0.4,
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color bgColor;
  final double strokeWidth;

  _RingPainter({
    required this.progress,
    required this.color,
    required this.bgColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background ring
    final bgPaint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..color = bgColor;
    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final progressPaint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..color = color;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
