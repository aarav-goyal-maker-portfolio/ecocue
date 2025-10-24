import 'package:flutter/material.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';

class TrackScreen extends StatelessWidget {
  const TrackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Daily Actions Section
                Text(
                  'Daily Actions',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: context.signUpTextHeader,
                  ),
                ),
                const SizedBox(height: 24),
        
                // Action Items
                _buildActionItem(
                  context: context,
                  icon: Icons.directions_car_outlined,
                  title: 'Transportation',
                  subtitle: 'Walking, cycling, or public transport',
                ),
                const SizedBox(height: 20),
        
                _buildActionItem(
                  context: context,
                  icon: Icons.restaurant_outlined,
                  title: 'Diet',
                  subtitle: 'Plant-based meals, local produce',
                ),
                const SizedBox(height: 20),
        
                _buildActionItem(
                  context: context,
                  icon: Icons.lightbulb_outline,
                  title: 'Energy Use',
                  subtitle: 'Energy-efficient appliances, renewable sources',
                ),
        
                const SizedBox(height: 50),
        
                // Tips Section
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: context.trackCardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.signUpTextHeader, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            color: context.signUpTextHeader,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Tracking Tips',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: context.signUpTextHeader,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'View your carbon footprint trends and detailed analytics on the Dashboard.',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 16,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Log your daily activities to track progress and identify areas for improvement.',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 16,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                    ],
                  ),
                ),
                      ],
            ),
          ),
        ),
      ),
    );
  }



  Widget _buildActionItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.lightSignUpHeader,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 28),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: context.signUpTextHeader,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 15,
                  color: context.dashboardEcoTipText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }


}
