import 'package:ecohealth/constants/AppColors.dart';
import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:ecohealth/services/token_manager.dart';

class ChallengeDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> challenge;

  const ChallengeDetailsScreen({
    super.key,
    required this.challenge,
  });

  @override
  State<ChallengeDetailsScreen> createState() => _ChallengeDetailsScreenState();
}

class _ChallengeDetailsScreenState extends State<ChallengeDetailsScreen> {
  bool isLoading = false;
  double progress = 0.0;
  bool isCompleted = false;
  int pointsEarned = 0;
  String timeRemaining = "4h 32m"; // Placeholder

  @override
  void initState() {
    super.initState();
    _loadChallengeProgress();
  }

  Future<void> _loadChallengeProgress() async {
    // TODO: Implement API call to get challenge progress
    // This would fetch the user's progress for this specific challenge
    setState(() {
      // Placeholder values - replace with actual API response
      progress = 0.7; // 70% complete
      pointsEarned = (widget.challenge['pointsAwarded']).round();
      isCompleted = progress >= 1.0;
    });
  }

  Future<void> _markAsComplete() async {
    try {
      setState(() {
        isLoading = true;
      });

      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.post(
        Uri.parse('https://bckn.bytespheredigital.com/api/challenges/${widget.challenge['challengeId']}/complete'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          isCompleted = true;
          progress = 1.0;
          pointsEarned = widget.challenge['pointsAwarded'];
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Challenge completed! You earned ${widget.challenge['pointsAwarded']} points!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to complete challenge');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  // TODO: Implement level system with API
  Future<void> _loadUserLevel() async {
    // This would fetch user's current level and XP from API
    // For now using placeholder values
  }

  // TODO: Implement achievements system with API
  Future<void> _loadAchievements() async {
    // This would fetch user's achievements from API
    // final response = await http.get(
    //   Uri.parse('https://bckn.bytespheredigital.com/api/user/achievements'),
    //   headers: {'Authorization': 'Bearer $accessToken'},
    // );
  }

  String _getChallengeTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'electricity':
        return '⚡';
      case 'digital':
        return '📱';
      case 'transport':
        return '🚲';
      case 'diet':
        return '🥗';
      default:
        return '🌱';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: context.signUpTextHeader,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Challenge Header
              Text(
                widget.challenge['name'] ?? 'Challenge',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: context.signUpTextHeader,
                ),
              ),
              
              SizedBox(height: MediaQuery.of(context).size.height * 0.03),

              // Challenge Description
              Text(
                widget.challenge['description'] ?? '',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  color: context.dashboardEcoTipText,
                ),
              ),

              SizedBox(height: MediaQuery.of(context).size.height * 0.02),

              // Progress Bar
              Container(
                height: 12,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: Colors.grey,
                ),
                child: FractionallySizedBox(
                  widthFactor: progress,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: context.startButtonChallengesPage ?? Colors.green,
                    ),
                  ),
                ),
              ),

              SizedBox(height: MediaQuery.of(context).size.height * 0.02),

              // Time Remaining
              Text(
                'Ends in $timeRemaining',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  color: context.dashboardEcoTipText,
                ),
              ),

              SizedBox(height: MediaQuery.of(context).size.height * 0.03),

              // Mark as Complete Button
              Center(
                child: ElevatedButton(
                  onPressed: isCompleted || isLoading ? null : _markAsComplete,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isCompleted 
                        ? Colors.grey 
                        : context.startButtonChallengesPage,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                    elevation: 0,
                  ),
                  child: isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          isCompleted ? 'Completed' : 'Mark as Complete',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),

              SizedBox(height: MediaQuery.of(context).size.height * 0.02),

              // Encouragement Text
              if (!isCompleted)
                Center(
                  child: Text(
                    "You're doing amazing!",
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      color: context.dashboardEcoTipText,
                    ),
                  ),
                ),

              SizedBox(height: MediaQuery.of(context).size.height * 0.08),

              // Wellness Score Section
              Text(
                'Your Wellness Score',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: context.signUpTextHeader,
                ),
              ),

              SizedBox(height: MediaQuery.of(context).size.height * 0.03),

              // Points Display
              Center(
                child: Text(
                  '$pointsEarned Points',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: context.signUpTextHeader,
                  ),
                ),
              ),

              SizedBox(height: MediaQuery.of(context).size.height * 0.02),

              // Points from this challenge
              Center(
                child: Text(
                  'From this challenge',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    color: context.dashboardEcoTipText,
                  ),
                ),
              ),

              SizedBox(height: MediaQuery.of(context).size.height * 0.04),

              // Level Section (Placeholder)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Level 1 → 2',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: context.signUpTextHeader,
                    ),
                  ),
                  Text(
                    '80/100 XP',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      color: context.dashboardEcoTipText,
                    ),
                  ),
                ],
              ),

              SizedBox(height: MediaQuery.of(context).size.height * 0.01),

              // Level Progress Bar
              Container(
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: Colors.grey,
                ),
                child: FractionallySizedBox(
                  widthFactor: 0.8, // 80/100
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: context.startButtonChallengesPage,
                    ),
                  ),
                ),
              ),

              SizedBox(height: MediaQuery.of(context).size.height * 0.08),

              // Achievements Section
              Text(
                'Your Achievements',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: context.signUpTextHeader,
                ),
              ),

              SizedBox(height: MediaQuery.of(context).size.height * 0.03),

              // Empty Achievements Placeholder
              Container(
                height: 120,
                decoration: BoxDecoration(
                  color: context.challengeCardBackground,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.emoji_events_outlined,
                        size: 48,
                        color: context.dashboardEcoTipText,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'No achievements yet',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 16,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                      Text(
                        'Complete challenges to earn achievements!',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}