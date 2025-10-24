import 'package:ecohealth/constants/AppColors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background image
          Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/forest_path.jpeg'),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(
                  Colors.transparent.withAlpha(153), // 40% opacity
                  BlendMode.dstATop,
                ),
              ),
            ),
          ),

          // Gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.welcomeGradientStart,
                  AppColors.welcomeGradientEnd,
                ],
              ),
            ),
          ),
          // Foreground content
          Column(
            children: [
              const SizedBox(height: 170),
              // Title + Subtitle
              Column(
                children: [
                  Text(
                    'EcoCue',
                    style: TextStyle(
                      fontFamily: 'Raleway',
                      fontSize: MediaQuery.of(context).size.width * 0.12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  )
                      .animate()
                      .fadeIn(duration: 800.ms, curve: Curves.easeOut)
                      .slideY(begin: -0.3, end: 0, duration: 800.ms, curve: Curves.easeOut),
                  const SizedBox(height: 3),
                  Text(
                    'Breathe In Wellness. Exhale Impact.',
                    style: TextStyle(
                      fontFamily: 'Times New Roman',
                      fontSize: MediaQuery.of(context).size.width * 0.037,
                      color: AppColors.welcomeSubtitleText,
                    ),
                    textAlign: TextAlign.center,
                  )
                      .animate()
                      .fadeIn(duration: 600.ms, delay: 300.ms, curve: Curves.easeOut)
                      .slideY(begin: 0.3, end: 0, duration: 600.ms, delay: 300.ms, curve: Curves.easeOut),
                ],
              ),
              const SizedBox(height: 370),
              // Button
              Center(child: GetStartedButton())
                  .animate()
                  .fadeIn(duration: 500.ms, delay: 800.ms)
                  .scale(begin: Offset(0.8, 0.8), end: Offset(1.0, 1.0), duration: 500.ms, delay: 800.ms, curve: Curves.easeOutBack),
              const Spacer(flex: 1),
            ],
          ),
        ],
      ),
    );
  }
}

class GetStartedButton extends StatelessWidget {
  const GetStartedButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        context.push('/signup');
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: MediaQuery.of(context).size.height * 0.008,
          horizontal: MediaQuery.of(context).size.width * 0.06,
        ),
        decoration: BoxDecoration(
          color: AppColors.welcomeGetStartedButtonBg,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Get Started',
              style: TextStyle(
                fontFamily: 'Times New Roman',
                fontSize: MediaQuery.of(context).size.height * 0.034,
                color: Colors.green.shade900,
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_right_alt, color: Colors.green.shade900, size: 40),
          ],
        ),
      ),
    );
  }
}
