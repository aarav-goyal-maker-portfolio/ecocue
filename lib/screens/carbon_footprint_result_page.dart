import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';

class CarbonFootprintResultPage extends StatefulWidget {
  final double carbonFootprint;

  const CarbonFootprintResultPage({
    super.key,
    required this.carbonFootprint,
  });

  @override
  State<CarbonFootprintResultPage> createState() => _CarbonFootprintResultPageState();
}

class _CarbonFootprintResultPageState extends State<CarbonFootprintResultPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _countAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: Duration(milliseconds: 2000),
      vsync: this,
    );

    // Use default value of 30 if carbonFootprint is invalid
    final footprintValue = widget.carbonFootprint.isNaN || 
                          widget.carbonFootprint <= 0 || 
                          widget.carbonFootprint.isInfinite
                          ? 30.0 
                          : widget.carbonFootprint;

    _countAnimation = Tween<double>(
      begin: 0.0,
      end: footprintValue,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));

    // Start animation after a short delay
    Future.delayed(Duration(milliseconds: 500), () {
      if (mounted) {
        _animationController.forward();
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Title text - slides in from top
                    Text(
                      'Your Carbon Footprint is',
                      style: TextStyle(
                        color: context.signUpTextHeader,
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Manrope',
                        letterSpacing: -0.5,
                      ),
                      textAlign: TextAlign.center,
                    ).animate().slideY(
                      begin: -2.0,
                      end: 0.0,
                      duration: 800.ms,
                      curve: Curves.easeOutBack,
                    ).fadeIn(duration: 800.ms),

                    SizedBox(height: 50),

                    // Animated carbon footprint value
                    AnimatedBuilder(
                      animation: _countAnimation,
                      builder: (context, child) {
                        return Text(
                          '${_countAnimation.value.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: AppColors.startButtonChallengesPage,
                            fontSize: 84,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Lexend',
                            letterSpacing: -2.0,
                          ),
                        );
                      },
                    ).animate().scale(
                      begin: Offset(0.5, 0.5),
                      end: Offset(1.0, 1.0),
                      duration: 1000.ms,
                      delay: 300.ms,
                      curve: Curves.elasticOut,
                    ),

                    SizedBox(height: 20),

                    // Unit text - slides in from bottom
                    Text(
                      'kg CO2e/day',
                      style: TextStyle(
                        color: context.signUpTextHeader.withAlpha(153),
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Manrope',
                        letterSpacing: 0.2,
                      ),
                    ).animate().slideY(
                      begin: 2.0,
                      end: 0.0,
                      duration: 800.ms,
                      delay: 600.ms,
                      curve: Curves.easeOutBack,
                    ).fadeIn(duration: 800.ms, delay: 600.ms),

                    SizedBox(height: 60),
                  ],
                ),
              ),

              // Done button - slides up from bottom
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: () {
                    context.go('/dashboard');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.startButtonChallengesPage,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(29),
                    ),
                    elevation: 0,
                    shadowColor: Colors.transparent,
                  ),
                  child: Text(
                    'Done',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Manrope',
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ).animate().slideY(
                begin: 3.0,
                end: 0.0,
                duration: 800.ms,
                delay: 1200.ms,
                curve: Curves.easeOutBack,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
