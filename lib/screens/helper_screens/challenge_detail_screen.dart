// ignore_for_file: avoid_print

import 'package:ecohealth/constants/AppColors.dart';
import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:ecohealth/services/token_manager.dart';

// Updated Badge Model to handle earned badges
class EarnedBadge {
  final String name;
  final String challengeName;
  final String challengeType;
  final int pointsEarned;
  final DateTime earnedAt;

  EarnedBadge({
    required this.name,
    required this.challengeName,
    required this.challengeType,
    required this.pointsEarned,
    required this.earnedAt,
  });

  factory EarnedBadge.fromJson(Map<String, dynamic> json) {
    // Handle the timestamp conversion
    DateTime earnedDateTime;
    if (json['earnedAt'] != null) {
      var earnedAtData = json['earnedAt'];
      if (earnedAtData['_seconds'] != null) {
        earnedDateTime = DateTime.fromMillisecondsSinceEpoch(
          earnedAtData['_seconds'] * 1000,
        );
      } else {
        earnedDateTime = DateTime.now();
      }
    } else {
      earnedDateTime = DateTime.now();
    }

    return EarnedBadge(
      name: json['name'] ?? '',
      challengeName: json['challengeName'] ?? '',
      challengeType: json['challengeType'] ?? '',
      pointsEarned: json['pointsEarned'] ?? 0,
      earnedAt: earnedDateTime,
    );
  }
}

class AchievementsService {
  static const String baseUrl = 'https://bckn.bytespheredigital.com/api';

  static Future<AchievementsResponse?> loadAchievements() async {
    try {
      // Get the access token
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/challenges/badges'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        return AchievementsResponse.fromJson(jsonData);
      } else {
        throw Exception('Failed to load achievements: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading achievements: $e');
      return null;
    }
  }
}

// Updated Achievements Response Model
class AchievementsResponse {
  final String message;
  final int totalAvailableBadges;
  final int earnedBadges;
  final String completionRate;
  final List<EarnedBadge> earnedBadgesList;

  AchievementsResponse({
    required this.message,
    required this.totalAvailableBadges,
    required this.earnedBadges,
    required this.completionRate,
    required this.earnedBadgesList,
  });

  factory AchievementsResponse.fromJson(Map<String, dynamic> json) {
    var earnedBadgesJson = json['earnedBadges'] as List<dynamic>? ?? [];
    List<EarnedBadge> earnedBadges =
        earnedBadgesJson
            .map(
              (badgeJson) =>
                  EarnedBadge.fromJson(badgeJson as Map<String, dynamic>),
            )
            .toList();

    return AchievementsResponse(
      message: json['message'] ?? '',
      totalAvailableBadges: json['summary']?['totalAvailableBadges'] ?? 0,
      earnedBadges: json['summary']?['earnedBadges'] ?? 0,
      completionRate: json['summary']?['completionRate'] ?? '0.0%',
      earnedBadgesList: earnedBadges,
    );
  }
}

// Widget to display earned badges
class EarnedBadgesWidget extends StatefulWidget {
  @override
  _EarnedBadgesWidgetState createState() => _EarnedBadgesWidgetState();
}

class _EarnedBadgesWidgetState extends State<EarnedBadgesWidget> {
  List<EarnedBadge> earnedBadges = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadEarnedBadges();
  }

  Future<void> loadEarnedBadges() async {
    try {
      final response = await AchievementsService.loadAchievements();
      if (response != null && mounted) {
        setState(() {
          earnedBadges = response.earnedBadgesList;
          isLoading = false;
        });
      } else if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
      print('Error loading earned badges: $e');
      // Optionally show a snackbar or toast to user
      // ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(content: Text('Failed to load achievements')),
      // );
    }
  }

  IconData getBadgeIcon(String challengeType) {
    switch (challengeType.toLowerCase()) {
      case 'electricity':
        return Icons.flash_on;
      case 'diet':
        return Icons.restaurant;
      case 'transport':
        return Icons.directions_car;
      case 'lifestyle':
        return Icons.eco;
      default:
        return Icons.emoji_events;
    }
  }

  Color getBadgeColor(String challengeType) {
    switch (challengeType.toLowerCase()) {
      case 'electricity':
        return Colors.amber;
      case 'diet':
        return Colors.green;
      case 'transport':
        return Colors.blue;
      case 'lifestyle':
        return Colors.purple;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: context.challengeCardBackground,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (earnedBadges.isEmpty) {
      return Container(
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
      );
    }

    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: context.challengeCardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16),
              itemCount: earnedBadges.length,
              itemBuilder: (context, index) {
                final badge = earnedBadges[index];
                return IntrinsicWidth(
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: 80,
                      maxWidth: MediaQuery.of(context).size.width * 0.4,
                    ),
                    margin: EdgeInsets.only(right: 12, bottom: 8),
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: context.dashboardBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: context.communityPostContent,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            badge.name,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: context.communityPostContent,
                            ),
                          ),
                        ),
                        SizedBox(height: 4),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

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
  List<Badge> earnedBadges = [];
  String? errorMessage;
  String challengeId = "";

  @override
  void initState() {
    super.initState();
    _loadChallengeProgress();
  }

  Future<void> _loadChallengeProgress() async {
    try {
      // Get the access token
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      // Get challengeId from widget
      final challengeId =
          widget.challenge['id'] as String? ??
          widget.challenge['challengeId'] as String? ??
          "";

      if (challengeId.isEmpty) {
        throw Exception('Challenge ID not found');
      }

      // Make API call to get challenge progress
      final response = await http.get(
        Uri.parse(
          'https://bckn.bytespheredigital.com/api/challenges/$challengeId/progress',
        ),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        setState(() {
          // Set data from API response
          this.challengeId = data['challenge']['id'] as String? ?? "";

          // Get progress as number (current value)
          progress = (data['progress']['current'] as num?)?.toDouble() ?? 0.0;
          // progress = 10.0;

          // Points that will be awarded upon completion
          pointsEarned = data['rewards']['pointsAwarded'] as int? ?? 0;

          // Check if challenge is completed
          isCompleted = data['challenge']['isCompleted'] as bool? ?? false;

          // Badge information
          badgeAwarded = data['rewards']['badgeAwarded'] as String? ?? "";

          // Challenge details
          id = data['challenge']['id'] as String? ?? "";
          description = widget.challenge['description'] as String? ?? "";
          type = data['challenge']['type'] as String? ?? "";

          // Handle timestamp objects for dates
          final joinedAtData =
              data['challenge']['joinedAt'] as Map<String, dynamic>?;
          startDate = joinedAtData?['_seconds'] as int? ?? 0;

          final endDateData =
              data['challenge']['endDate'] as Map<String, dynamic>?;
          endDate = endDateData?['_seconds'] as int? ?? 0;
        });
      } else {
        throw Exception(
          'Failed to load challenge progress: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error loading challenge progress: $e');
      // Fallback to widget data if API call fails
      setState(() {
        challengeId = widget.challenge['id'] as String? ?? "";
        progress = widget.challenge['progress'] as double? ?? 0.0;
        // progress = 10.0;
        pointsEarned =
            (widget.challenge['pointsAwarded'] as num?)?.round() ?? 0;
        isCompleted = progress >= 100.0;
        badgeAwarded = widget.challenge['badgeAwarded'] as String? ?? "";
        id =
            (widget.challenge['id'] ?? widget.challenge['challengeId'])
                as String? ??
            "";
        description = widget.challenge['description'] as String? ?? "";
        startDate =
            (widget.challenge['startDate']
                    as Map<String, dynamic>?)?['_seconds']
                as int? ??
            0;
        endDate =
            (widget.challenge['endDate'] as Map<String, dynamic>?)?['_seconds']
                as int? ??
            0;
        type = widget.challenge['type'] as String? ?? "";
      });
    }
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

  // ignore: unused_element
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
                widget.challenge['name'] as String? ??
                    widget.challenge['challengeName'] as String? ??
                    'Challenge',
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
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: Color(0xFF455C3D).withAlpha(150),
                ),
                child: Stack(
                  children: [
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress / 100,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          color: context.startButtonChallengesPage,
                        ),
                      ),
                    ),
                  ],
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
              // Center(
              //   child: ElevatedButton(
              //     onPressed: isCompleted || isLoading ? null : _markAsComplete,
              //     style: ElevatedButton.styleFrom(
              //       backgroundColor:
              //           isCompleted
              //               ? Colors.grey
              //               : context.startButtonChallengesPage,
              //       foregroundColor: Colors.white,
              //       padding: const EdgeInsets.symmetric(
              //         horizontal: 40,
              //         vertical: 16,
              //       ),
              //       shape: RoundedRectangleBorder(
              //         borderRadius: BorderRadius.circular(25),
              //       ),
              //       elevation: 0,
              //     ),
              //     child:
              //         isLoading
              //             ? SizedBox(
              //               width: 20,
              //               height: 20,
              //               child: CircularProgressIndicator(
              //                 strokeWidth: 2,
              //                 valueColor: AlwaysStoppedAnimation<Color>(
              //                   Colors.white,
              //                 ),
              //               ),
              //             )
              //             : Text(
              //               isCompleted ? 'Completed' : 'Mark as Complete',
              //               style: TextStyle(
              //                 fontFamily: 'Lexend',
              //                 fontSize: 16,
              //                 fontWeight: FontWeight.w600,
              //                 color: Colors.white,
              //               ),
              //             ),
              //   ),
              // ),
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
              EarnedBadgesWidget(),

              SizedBox(height: MediaQuery.of(context).size.height * 0.05),

              Center(
                child: LeaveChallengeButton(
                  onLeave: () async {
                    try {
                      if (id.isNotEmpty) {
                        await leaveChallenge(id);
                        if (mounted) return;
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
