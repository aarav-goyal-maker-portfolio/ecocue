import 'package:ecohealth/constants/AppColors.dart';
import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';

class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20.0, left: 20, right: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title

          // Daily Challenges Section
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  SizedBox(height: MediaQuery.of(context).size.height * 0.031),
                  // Eco Challenge
                  _buildChallengeCard(
                    context: context,
                    title: 'Eco Challenge',
                    subtitle: 'No Plastic Today',
                    description: 'Avoid single-use plastics for a day.',
                  ),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.02),

                  // Health Challenge
                  _buildChallengeCard(
                    context: context,
                    title: 'Health Challenge',
                    subtitle: 'Walk 10,000 Steps',
                    description: 'Reach your daily step goal.',
                  ),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.028),

                  // Weekly Goals Title
                  Text(
                    'Weekly Goals',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: context.signUpTextHeader,
                    ),
                  ),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.031),

                  // Eco Goal
                  _buildChallengeCard(
                    context: context,
                    title: 'Eco Goal',
                    subtitle: 'Reduce Meat Consumption',
                    description: 'Have at least 3 meat-free meals this week.',
                  ),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.02),

                  // Health Goal
                  _buildChallengeCard(
                    context: context,
                    title: 'Health Goal',
                    subtitle: 'Meditate 5 Times',
                    description:
                        'Practice mindfulness for 10 minutes each session.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChallengeCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String description,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: context.challengeCardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // Left side with text content
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.all(5.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      color: context.dashboardEcoTipText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: context.signUpTextHeader,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      color: context.dashboardEcoTipText,
                    ),
                  ),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.02),

                  ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.startButtonChallengesPage,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Start',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.signUpTextHeader,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Right side with image placeholder
          Expanded(
            flex: 1,
            child: Container(
              height: 150,
              margin: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: context.imageFallbackGradientColor3,
              ),
              child: const Center(
                child: Icon(
                  Icons.nature,
                  size: 60,
                  color: AppColors.challengeCardText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
