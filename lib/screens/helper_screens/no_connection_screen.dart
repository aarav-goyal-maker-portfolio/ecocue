import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

class NoConnectionScreen extends StatelessWidget {
  final VoidCallback? onReconnect;

  const NoConnectionScreen({Key? key, this.onReconnect}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Image from assets
              Image.asset(
                'assets/images/image.png',
                width: MediaQuery.of(context).size.width * 0.9,
                fit: BoxFit.contain,
              ),

              SizedBox(height: MediaQuery.of(context).size.height*0.02),

              // Title
              Text(
                'The Connection is Resting',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Manrope',
                  color: context.communityPostContent,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              // Subtitle
              Text(
                'Reconnect to continue tracking your progress.',
                style: TextStyle(
                  fontSize: 16,
                  color: context.communityPostContent,
                  fontFamily: 'Manrope',
                ),
                textAlign: TextAlign.center,
              ),

              SizedBox(height: MediaQuery.of(context).size.height*0.02,),

              // Reconnect button
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed:
                      onReconnect ??
                      () {
                        // Default reconnect logic
                        _handleReconnect(context);
                      },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.signUpWithEmailButtonColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    elevation: 0, // Remove shadow
                    shadowColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Reconnect',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleReconnect(BuildContext context) async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(
                AppColors.signUpWithEmailButtonColor,
              ),
            ),
          ),
    );

    // Simulate connection check
    await Future.delayed(const Duration(seconds: 2));

    Navigator.of(context).pop(); // Close loading dialog

    // In a real app, you would check actual connectivity here
    // and either navigate back or show an error message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Checking connection...'),
        backgroundColor: AppColors.signUpWithEmailButtonColor,
      ),
    );
  }
}
