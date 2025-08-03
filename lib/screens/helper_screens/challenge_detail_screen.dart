// ignore_for_file: avoid_print

import 'package:ecohealth/constants/AppColors.dart';
import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:ecohealth/services/token_manager.dart';

class ChallengeDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> challenge;

  const ChallengeDetailsScreen({super.key, required this.challenge});

  @override
  State<ChallengeDetailsScreen> createState() => _ChallengeDetailsScreenState();
}

class _ChallengeDetailsScreenState extends State<ChallengeDetailsScreen> {
  bool isLoading = false;
  double progress = 0.0;
  bool isCompleted = false;
  int pointsEarned = 0;
  int startDate = 0;
  int endDate = 0;
  String timeRemaining = "4h 32m"; // Placeholder
  String badgeAwarded = "";
  String type = "";
  String id = "";
  String description = "";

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
      pointsEarned = (widget.challenge['pointsAwarded'] as num?)?.round() ?? 0;
      isCompleted = progress >= 1.0;
      badgeAwarded = widget.challenge['badgeAwarded'] as String? ?? "";
      
      // Handle both 'id' and 'challengeId' fields
      id = (widget.challenge['id'] ?? widget.challenge['challengeId']) as String? ?? "";
      
      description = widget.challenge['description'] as String? ?? "";
      
      // Safe access to nested timestamp objects
      startDate = (widget.challenge['startDate'] as Map<String, dynamic>?)
          ?['_seconds'] as int? ?? 0;
      endDate = (widget.challenge['endDate'] as Map<String, dynamic>?)
          ?['_seconds'] as int? ?? 0;
          
      type = widget.challenge['type'] as String? ?? "";
    });
  }

  Future<void> leaveChallenge(String challengeId) async {
    try {
      // Get the access token
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      // Make the DELETE request to leave the challenge
      final response = await http.delete(
        Uri.parse(
          'https://bckn.bytespheredigital.com/api/challenges/$challengeId/leave',
        ),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      // Handle the response
      if (response.statusCode == 200) {
        // Successfully left the challenge
        final responseData = json.decode(response.body);
        print('Successfully left challenge: ${responseData['message']}');

        // You can add additional success handling here
        // For example, navigate back or show a success message
      } else {
        // Handle error response
        throw Exception(
          'Failed to leave challenge: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      // Handle any errors that occurred during the request
      print('Error leaving challenge: $e');

      // You might want to show an error dialog or snackbar here
      throw Exception('Failed to leave challenge: $e');
    }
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

      // Use the consistent ID field
      final challengeId = id.isNotEmpty ? id : (widget.challenge['challengeId'] as String? ?? "");
      
      if (challengeId.isEmpty) {
        throw Exception('Challenge ID not found');
      }

      final response = await http.post(
        Uri.parse(
          'https://bckn.bytespheredigital.com/api/challenges/$challengeId/complete',
        ),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          isCompleted = true;
          progress = 1.0;
          pointsEarned = (widget.challenge['pointsAwarded'] as num?)?.round() ?? 0;
        });

        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Challenge completed! You earned ${(widget.challenge['pointsAwarded'] as num?)?.round() ?? 0} points!',
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to complete challenge');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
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
          icon: Icon(Icons.arrow_back, color: context.signUpTextHeader),
          onPressed: () => context.pop(),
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
                widget.challenge['name'] as String? ?? 'Challenge',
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
                widget.challenge['description'] as String? ?? '',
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
                      color: context.startButtonChallengesPage,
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
                    backgroundColor:
                        isCompleted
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
                  child:
                      isLoading
                          ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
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

              SizedBox(height: MediaQuery.of(context).size.height * 0.05),

              Center(
                child: LeaveChallengeButton(
                  onLeave: () async {
                    try {
                      if (id.isNotEmpty) {
                        await leaveChallenge(id);
                        if (!mounted) return;
                        context.pop(true);
                      } else {
                        throw Exception('Challenge ID not found');
                      }
                    } catch (e) {
                      debugPrint('$e');
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error leaving challenge'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LeaveChallengeButton extends StatelessWidget {
  final VoidCallback onLeave;

  const LeaveChallengeButton({super.key, required this.onLeave});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width / 2,
      child: ElevatedButton(
        onPressed: onLeave,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.postLikedColor,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: Text(
          'Leave Challenge',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFamily: 'Lexend',
          ),
        ),
      ),
    );
  }
}