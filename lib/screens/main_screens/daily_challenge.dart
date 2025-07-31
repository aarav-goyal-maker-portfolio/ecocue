// import 'package:ecohealth/constants/AppColors.dart';
// import 'package:flutter/material.dart';
// import 'package:ecohealth/core/theme/app_theme.dart';

// class ChallengesScreen extends StatelessWidget {
//   const ChallengesScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.only(top: 20.0, left: 20, right: 20),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Title

//           // Daily Challenges Section
//           Expanded(
//             child: SingleChildScrollView(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     'Daily Challenges',
//                     style: TextStyle(
//                       fontFamily: 'Lexend',
//                       fontSize: 28,
//                       fontWeight: FontWeight.bold,
//                       color: context.signUpTextHeader,
//                     ),
//                   ),
//                   SizedBox(height: MediaQuery.of(context).size.height * 0.031),
//                   // Eco Challenge
//                   _buildChallengeCard(
//                     context: context,
//                     title: 'Eco Challenge',
//                     subtitle: 'No Plastic Today',
//                     description: 'Avoid single-use plastics for a day.',
//                   ),
//                   SizedBox(height: MediaQuery.of(context).size.height * 0.02),

//                   // Health Challenge
//                   _buildChallengeCard(
//                     context: context,
//                     title: 'Health Challenge',
//                     subtitle: 'Walk 10,000 Steps',
//                     description: 'Reach your daily step goal.',
//                   ),
//                   SizedBox(height: MediaQuery.of(context).size.height * 0.028),

//                   // Weekly Goals Title
//                   Text(
//                     'My Challenges',
//                     style: TextStyle(
//                       fontFamily: 'Lexend',
//                       fontSize: 28,
//                       fontWeight: FontWeight.bold,
//                       color: context.signUpTextHeader,
//                     ),
//                   ),
//                   SizedBox(height: MediaQuery.of(context).size.height * 0.031),

//                   // Eco Goal
//                   _buildChallengeCard(
//                     context: context,
//                     title: 'Eco Goal',
//                     subtitle: 'Reduce Meat Consumption',
//                     description: 'Have at least 3 meat-free meals this week.',
//                   ),
//                   SizedBox(height: MediaQuery.of(context).size.height * 0.02),

//                   // Health Goal
//                   _buildChallengeCard(
//                     context: context,
//                     title: 'Health Goal',
//                     subtitle: 'Meditate 5 Times',
//                     description:
//                         'Practice mindfulness for 10 minutes each session.',
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildChallengeCard({
//     required BuildContext context,
//     required String title,
//     required String subtitle,
//     required String description,
//   }) {
//     return Container(
//       decoration: BoxDecoration(
//         color: context.challengeCardBackground,
//         borderRadius: BorderRadius.circular(16),
//       ),
//       child: Row(
//         children: [
//           // Left side with text content
//           Expanded(
//             flex: 1,
//             child: Padding(
//               padding: const EdgeInsets.all(5.0),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     title,
//                     style: TextStyle(
//                       fontFamily: 'Lexend',
//                       fontSize: 16,
//                       color: context.dashboardEcoTipText,
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     subtitle,
//                     style: TextStyle(
//                       fontFamily: 'Lexend',
//                       fontSize: 20,
//                       fontWeight: FontWeight.bold,
//                       color: context.signUpTextHeader,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     description,
//                     style: TextStyle(
//                       fontFamily: 'Lexend',
//                       fontSize: 16,
//                       color: context.dashboardEcoTipText,
//                     ),
//                   ),
//                   SizedBox(height: MediaQuery.of(context).size.height * 0.02),

//                   ElevatedButton(
//                     onPressed: () {},
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: context.startButtonChallengesPage,
//                       foregroundColor: Colors.white,
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 30,
//                         vertical: 12,
//                       ),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(25),
//                       ),
//                       elevation: 0,
//                     ),
//                     child: Text(
//                       'Start',
//                       style: TextStyle(
//                         fontFamily: 'Lexend',
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                         color: context.signUpTextHeader,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),

//           // Right side with image placeholder
//           Expanded(
//             flex: 1,
//             child: Container(
//               height: 150,
//               margin: const EdgeInsets.all(10),
//               decoration: BoxDecoration(
//                 borderRadius: BorderRadius.circular(12),
//                 color: context.imageFallbackGradientColor3,
//               ),
//               child: const Center(
//                 child: Icon(
//                   Icons.nature,
//                   size: 60,
//                   color: AppColors.challengeCardText,
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }


import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// Add this import for TokenManager
// import 'package:ecohealth/utils/token_manager.dart'; // Adjust path as needed

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  List<Map<String, dynamic>> availableChallenges = [];
  List<Map<String, dynamic>> myChallenges = [];
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadChallenges();
  }

  Future<void> _loadChallenges() async {
    try {
      setState(() {
        isLoading = true;
        error = null;
      });

      await Future.wait([
        _fetchAvailableChallenges(),
        _fetchMyChallenges(),
      ]);
    } catch (e) {
      setState(() {
        error = e.toString();
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _fetchAvailableChallenges() async {
    final accessToken = await TokenManager.getValidAccessToken();
    if (accessToken == null) {
      throw Exception('No valid access token available');
    }

    final response = await http.get(
      Uri.parse('https://bckn.bytespheredigital.com/api/challenges'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      setState(() {
        availableChallenges = List<Map<String, dynamic>>.from(data['challenges']);
      });
    } else {
      throw Exception('Failed to load available challenges');
    }
  }

  Future<void> _fetchMyChallenges() async {
    final accessToken = await TokenManager.getValidAccessToken();
    if (accessToken == null) {
      throw Exception('No valid access token available');
    }

    final response = await http.get(
      Uri.parse('https://bckn.bytespheredigital.com/api/challenges/my-challenges'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      setState(() {
        myChallenges = List<Map<String, dynamic>>.from(data['activeChallenges']);
      });
    } else {
      throw Exception('Failed to load my challenges');
    }
  }

  Future<void> _joinChallenge(String challengeId) async {
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.post(
        Uri.parse('https://bckn.bytespheredigital.com/api/challenges/$challengeId/join'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully joined challenge!'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Reload challenges to update the UI
        await _loadChallenges();
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to join challenge');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  bool _isChallengeJoined(String challengeId) {
    return myChallenges.any((challenge) => challenge['challengeId'] == challengeId);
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
    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: context.signUpTextHeader,
        ),
      );
    }

    if (error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            SizedBox(height: 16),
            Text(
              'Error loading challenges',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            SizedBox(height: 8),
            Text(
              error!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.dashboardEcoTipText,
              ),
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadChallenges,
              child: Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 20.0, left: 20, right: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Daily Challenges Section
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
                  
                  // Display available challenges
                  ...availableChallenges.map((challenge) => Column(
                    children: [
                      _buildChallengeCard(
                        context: context,
                        challenge: challenge,
                        isJoined: _isChallengeJoined(challenge['challengeId']),
                        onJoin: () => _joinChallenge(challenge['challengeId']),
                      ),
                      SizedBox(height: MediaQuery.of(context).size.height * 0.02),
                    ],
                  )).toList(),

                  SizedBox(height: MediaQuery.of(context).size.height * 0.028),

                  // My Challenges Section
                  Text(
                    'My Challenges',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: context.signUpTextHeader,
                    ),
                  ),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.031),

                  // Display joined challenges
                  if (myChallenges.isEmpty)
                    Container(
                      padding: EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: context.challengeCardBackground,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.flag_outlined,
                              size: 48,
                              color: context.dashboardEcoTipText,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No active challenges',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: context.signUpTextHeader,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Join challenges above to start your eco journey!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 14,
                                color: context.dashboardEcoTipText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...myChallenges.map((challenge) => Column(
                      children: [
                        _buildMyChallengeCard(
                          context: context,
                          challenge: challenge,
                        ),
                        SizedBox(height: MediaQuery.of(context).size.height * 0.02),
                      ],
                    )).toList(),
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
    required Map<String, dynamic> challenge,
    required bool isJoined,
    required VoidCallback onJoin,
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
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        _getChallengeTypeIcon(challenge['type'] ?? ''),
                        style: TextStyle(fontSize: 20),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          challenge['type']?.toString().toUpperCase() ?? 'CHALLENGE',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 14,
                            color: context.dashboardEcoTipText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    challenge['name'] ?? '',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: context.signUpTextHeader,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    challenge['description'] ?? '',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 14,
                      color: context.dashboardEcoTipText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.star,
                        size: 16,
                        color: Colors.amber,
                      ),
                      SizedBox(width: 4),
                      Text(
                        '${challenge['pointsAwarded']} points',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.02),

                  ElevatedButton(
                    onPressed: isJoined ? null : onJoin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isJoined 
                          ? Colors.grey 
                          : context.startButtonChallengesPage,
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
                      isJoined ? 'Joined' : 'Join',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isJoined ? Colors.white : context.signUpTextHeader,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Right side with icon
          Expanded(
            flex: 1,
            child: Container(
              height: 150,
              margin: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: context.imageFallbackGradientColor3,
              ),
              child: Center(
                child: Text(
                  _getChallengeTypeIcon(challenge['type'] ?? ''),
                  style: TextStyle(fontSize: 60),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyChallengeCard({
    required BuildContext context,
    required Map<String, dynamic> challenge,
  }) {
    final progress = (challenge['progress'] ?? 0).toDouble();
    final isCompleted = challenge['isCompleted'] ?? false;
    
    return Container(
      decoration: BoxDecoration(
        color: context.challengeCardBackground,
        borderRadius: BorderRadius.circular(16),
        border: isCompleted 
            ? Border.all(color: Colors.green, width: 2)
            : null,
      ),
      child: Row(
        children: [
          // Left side with text content
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        _getChallengeTypeIcon(challenge['challengeType'] ?? ''),
                        style: TextStyle(fontSize: 20),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          challenge['challengeType']?.toString().toUpperCase() ?? 'MY CHALLENGE',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 14,
                            color: context.dashboardEcoTipText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (isCompleted)
                        Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 20,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    challenge['challengeName'] ?? '',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: context.signUpTextHeader,
                    ),
                  ),
                  const SizedBox(height: 8),
                  
                  // Progress indicator
                  if (!isCompleted) ...[
                    Text(
                      'Progress: ${(progress * 100).toInt()}%',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 12,
                        color: context.dashboardEcoTipText,
                      ),
                    ),
                    SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.grey.shade300,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        context.startButtonChallengesPage ?? Colors.green,
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.star,
                        size: 16,
                        color: isCompleted ? Colors.amber : Colors.grey,
                      ),
                      SizedBox(width: 4),
                      Text(
                        '${challenge['pointsEarned'] ?? 0}/${challenge['pointsAwarded']} points',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Right side with icon
          Expanded(
            flex: 1,
            child: Container(
              height: 150,
              margin: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: isCompleted 
                    ? Colors.green.withOpacity(0.1)
                    : context.imageFallbackGradientColor3,
              ),
              child: Center(
                child: Text(
                  _getChallengeTypeIcon(challenge['challengeType'] ?? ''),
                  style: TextStyle(
                    fontSize: 60,
                    color: isCompleted ? Colors.green : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}