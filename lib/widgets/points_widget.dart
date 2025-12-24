import 'dart:async';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/eco_points_models.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Modern animated EcoPoints widget with pop + color flash animations
class AnimatedEcoPointsWidget extends StatefulWidget {
  final bool showFloatingPoints;
  final double fontSize;

  const AnimatedEcoPointsWidget({
    super.key,
    this.showFloatingPoints = true,
    this.fontSize = 16,
  });

  @override
  State<AnimatedEcoPointsWidget> createState() => _AnimatedEcoPointsWidgetState();
}

class _AnimatedEcoPointsWidgetState extends State<AnimatedEcoPointsWidget>
    with TickerProviderStateMixin {
  StreamSubscription<PointsChangeEvent>? _subscription;
  PointsChangeEvent? _lastEvent;
  bool _showFloatingPoints = false;

  // Animation controllers
  late AnimationController _scaleController;
  late AnimationController _colorController;
  late AnimationController _floatController;

  // Animations
  late Animation<double> _scaleAnimation;
  late Animation<Color?> _borderColorAnimation;
  late Animation<double> _floatAnimation;
  late Animation<double> _floatOpacity;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
  }

  void _setupAnimations() {
    // Scale animation (pop effect)
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.15).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.15, end: 1.0).chain(CurveTween(curve: Curves.elasticOut)),
        weight: 60,
      ),
    ]).animate(_scaleController);

    // Color animation (flash effect)
    _colorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    // Float animation (for +points text)
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _floatAnimation = Tween<double>(begin: 0, end: -40).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeOutCubic),
    );

    _floatOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1, end: 1), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 30),
    ]).animate(_floatController);
  }

  void _setupColorAnimations(BuildContext context, bool isPositive) {
    final flashColor = isPositive ? context.ecoPointsPositive : context.ecoPointsNegative;
    final defaultBorder = context.communityPostContent;

    _borderColorAnimation = TweenSequence<Color?>([
      TweenSequenceItem(
        tween: ColorTween(begin: defaultBorder, end: context.ecoPointsGold),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: ColorTween(begin: context.ecoPointsGold, end: flashColor),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: ColorTween(begin: flashColor, end: defaultBorder),
        weight: 40,
      ),
    ]).animate(_colorController);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _subscription?.cancel();
    _subscription = context
        .read<EcoPointsProvider>()
        .pointsChangeStream
        .listen(_onPointsChanged);
  }

  void _onPointsChanged(PointsChangeEvent event) {
    if (!mounted) return;

    setState(() {
      _lastEvent = event;
      _showFloatingPoints = widget.showFloatingPoints;
    });

    // Setup color animations based on whether points increased or decreased
    _setupColorAnimations(context, event.isPositive);

    // Play animations
    _scaleController.forward(from: 0);
    _colorController.forward(from: 0);

    if (widget.showFloatingPoints) {
      _floatController.forward(from: 0).then((_) {
        if (mounted) {
          setState(() => _showFloatingPoints = false);
        }
      });
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _scaleController.dispose();
    _colorController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<EcoPointsProvider>(
      builder: (context, provider, child) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Main points container with animations
            AnimatedBuilder(
              animation: Listenable.merge([_scaleController, _colorController]),
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          context.ecoPointsGradientStart,
                          context.ecoPointsGradientEnd,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: _colorController.isAnimating
                            ? (_borderColorAnimation.value ?? context.communityPostContent)
                            : context.communityPostContent,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: context.ecoPointsGlow.withValues(
                            alpha: _colorController.isAnimating ? 0.4 : 0.15,
                          ),
                          blurRadius: _colorController.isAnimating ? 12 : 6,
                          spreadRadius: _colorController.isAnimating ? 2 : 0,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Icon with gradient effect
                        ShaderMask(
                          shaderCallback: (bounds) => LinearGradient(
                            colors: [
                              context.ecoPointsGold,
                              context.ecoPointsGlow,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ).createShader(bounds),
                          child: const Icon(
                            Icons.eco_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Points number
                        provider.isLoading
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: context.communityPostContent,
                                ),
                              )
                            : Text(
                                '${provider.currentPoints}',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: widget.fontSize,
                                  fontWeight: FontWeight.w700,
                                  color: context.communityPostContent,
                                ),
                              ),
                      ],
                    ),
                  ),
                );
              },
            ),

            // Floating +points indicator (dashboard only)
            if (_showFloatingPoints && _lastEvent != null)
              AnimatedBuilder(
                animation: _floatController,
                builder: (context, child) {
                  return Positioned(
                    top: _floatAnimation.value,
                    left: 0,
                    right: 0,
                    child: Opacity(
                      opacity: _floatOpacity.value,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (_lastEvent!.isPositive
                                    ? context.ecoPointsPositive
                                    : context.ecoPointsNegative)
                                .withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _lastEvent!.displayDelta,
                            style: const TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

/// Header widget for Daily Challenges page with title and points
class PointsWidget extends StatelessWidget {
  final bool compact;

  const PointsWidget({
    super.key,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    // Compact mode - just show the points badge
    if (compact) {
      return const AnimatedEcoPointsWidget(showFloatingPoints: false);
    }

    // Full mode - show title and points
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Daily Challenges',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: context.signUpTextHeader,
          ),
        ),
        const AnimatedEcoPointsWidget(showFloatingPoints: false),
      ],
    );
  }
}

/// Dashboard version - standalone widget
class PointsWidgetDashboard extends StatelessWidget {
  const PointsWidgetDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return const AnimatedEcoPointsWidget(showFloatingPoints: true);
  }
}
