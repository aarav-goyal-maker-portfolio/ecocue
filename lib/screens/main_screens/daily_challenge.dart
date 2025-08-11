import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/screens/helper_screens/challenge_detail_screen.dart';
import 'package:ecohealth/widgets/points_widget.dart';
import 'package:flutter/material.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:ecohealth/services/token_manager.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  // Cache storage - static to persist across widget rebuilds
  static List<Map<String, dynamic>>? _cachedAvailableChallenges;
  static List<Map<String, dynamic>>? _cachedMyChallenges;
  static DateTime? _lastCacheTime;

  // Instance variables
  List<Map<String, dynamic>> availableChallenges = [];
  List<Map<String, dynamic>> myChallenges = [];
  bool isLoading = true;
  String? error;

  // Cache duration - adjust as needed
  static const Duration cacheValidDuration = Duration(minutes: 5);

  @override
  void initState() {
    super.initState();
    _loadChallenges();
  }

  bool get _hasCachedData =>
      _cachedAvailableChallenges != null && _cachedMyChallenges != null;

  bool get _isCacheValid =>
      _lastCacheTime != null &&
      DateTime.now().difference(_lastCacheTime!) < cacheValidDuration;

  Future<void> _loadChallenges() async {
    // If we have cached data, use it immediately to avoid loading state
    if (_hasCachedData) {
      setState(() {
        availableChallenges = List.from(_cachedAvailableChallenges!);
        myChallenges = List.from(_cachedMyChallenges!);
        isLoading = false;
        error = null;
      });

      // If cache is still valid, no need to refresh from API
      if (_isCacheValid) {
        return;
      }

      // Cache exists but is stale, refresh in background
      _refreshChallengesInBackground();
    } else {
      // No cache, show loading and fetch from API
      await _fetchChallengesWithLoading();
    }
  }

  Future<void> _fetchChallengesWithLoading() async {
    try {
      setState(() {
        isLoading = true;
        error = null;
      });

      await Future.wait([_fetchAvailableChallenges(), _fetchMyChallenges()]);

      // Update cache
      _updateCache();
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

  Future<void> _refreshChallengesInBackground() async {
    try {
      // Fetch new data silently
      final List<Map<String, dynamic>> newAvailableChallenges = [];
      final List<Map<String, dynamic>> newMyChallenges = [];

      // Store current state to compare later
      final List<Map<String, dynamic>> currentAvailable = List.from(
        availableChallenges,
      );
      final List<Map<String, dynamic>> currentMy = List.from(myChallenges);

      // Temporarily store in local variables
      await Future.wait([
        _fetchAvailableChallenges(
          updateState: false,
          targetList: newAvailableChallenges,
        ),
        _fetchMyChallenges(updateState: false, targetList: newMyChallenges),
      ]);

      // Only update UI if data has changed
      if (_hasDataChanged(currentAvailable, newAvailableChallenges) ||
          _hasDataChanged(currentMy, newMyChallenges)) {
        setState(() {
          availableChallenges = newAvailableChallenges;
          myChallenges = newMyChallenges;
        });
      }

      // Update cache with new data
      _cachedAvailableChallenges = newAvailableChallenges;
      _cachedMyChallenges = newMyChallenges;
      _lastCacheTime = DateTime.now();
    } catch (e) {
      // Silent failure for background refresh
      debugPrint('Background refresh failed: $e');
    }
  }

  bool _hasDataChanged(
    List<Map<String, dynamic>> oldData,
    List<Map<String, dynamic>> newData,
  ) {
    if (oldData.length != newData.length) return true;

    // Simple comparison - you might want to implement a more sophisticated comparison
    for (int i = 0; i < oldData.length; i++) {
      if (oldData[i].toString() != newData[i].toString()) {
        return true;
      }
    }
    return false;
  }

  void _updateCache() {
    _cachedAvailableChallenges = List.from(availableChallenges);
    _cachedMyChallenges = List.from(myChallenges);
    _lastCacheTime = DateTime.now();
  }

  Future<void> _fetchAvailableChallenges({
    bool updateState = true,
    List<Map<String, dynamic>>? targetList,
  }) async {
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
      final challenges = List<Map<String, dynamic>>.from(data['challenges']);

      if (targetList != null) {
        targetList.clear();
        targetList.addAll(challenges);
      } else if (updateState) {
        setState(() {
          availableChallenges = challenges;
        });
      }
    } else {
      throw Exception('Failed to load available challenges');
    }
  }

  Future<void> _fetchMyChallenges({
    bool updateState = true,
    List<Map<String, dynamic>>? targetList,
  }) async {
    final accessToken = await TokenManager.getValidAccessToken();
    if (accessToken == null) {
      throw Exception('No valid access token available');
    }

    final response = await http.get(
      Uri.parse(
        'https://bckn.bytespheredigital.com/api/challenges/my-challenges',
      ),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final challenges = List<Map<String, dynamic>>.from(
        data['activeChallenges'] ?? data['challenges'] ?? [],
      );

      if (targetList != null) {
        targetList.clear();
        targetList.addAll(challenges);
      } else if (updateState) {
        setState(() {
          myChallenges = challenges;
        });
      }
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
        Uri.parse(
          'https://bckn.bytespheredigital.com/api/challenges/$challengeId/join',
        ),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Show success message
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Successfully joined challenge!'),
            backgroundColor: Colors.green,
          ),
        );

        // Navigate to challenge details page
        final challenge = availableChallenges.firstWhere(
          (c) => c['challengeId'] == challengeId || c['id'] == challengeId,
        );
        if (mounted) {
          context.push('/challenge-details', extra: challenge);
        }

        // Clear cache to force fresh data on next load
        _cachedAvailableChallenges = null;
        _cachedMyChallenges = null;
        _lastCacheTime = null;

        // Reload challenges to update the UI
        await _loadChallenges();
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to join challenge');
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Optional: Method to manually refresh data (e.g., pull-to-refresh)
  Future<void> refreshData() async {
    // Clear cache to force fresh data
    _cachedAvailableChallenges = null;
    _cachedMyChallenges = null;
    _lastCacheTime = null;

    await _fetchChallengesWithLoading();
  }

  void _navigateToDetails(Map<String, dynamic> challenge) async {
    await context.push('/challenge-details', extra: challenge);
    setState(() {
      _fetchMyChallenges();
    });
  }

  bool _isChallengeJoined(String challengeId) {
    return myChallenges.any(
      (challenge) =>
          challenge['challengeId'] == challengeId ||
          challenge['id'] == challengeId,
    );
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
      case 'lifestyle':
        return '🌱';
      default:
        return '🌱';
    }
  }

  // Helper method to format Firestore timestamp
  String _formatDate(Map<String, dynamic>? timestamp) {
    if (timestamp == null) return '';

    try {
      final seconds = timestamp['_seconds'] ?? 0;
      final date = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(color: context.signUpTextHeader),
      );
    }

    if (error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red),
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
            ElevatedButton(onPressed: _loadChallenges, child: Text('Retry')),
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
                  PointsWidget(),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.031),

                  // Display available challenges
                  ...availableChallenges
                      .map(
                        (challenge) => Column(
                          children: [
                            _buildChallengeCard(
                              context: context,
                              challenge: challenge,
                              isJoined: _isChallengeJoined(
                                challenge['challengeId'] ??
                                    challenge['id'] ??
                                    '',
                              ),
                              onJoin:
                                  () => _joinChallenge(
                                    challenge['challengeId'] ??
                                        challenge['id'] ??
                                        '',
                                  ),
                              onView: () => _navigateToDetails(challenge),
                            ),
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.02,
                            ),
                          ],
                        ),
                      )
                      .toList(),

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
                    ...myChallenges
                        .map(
                          (challenge) => Column(
                            children: [
                              _buildMyChallengeCard(
                                context: context,
                                challenge: challenge,
                                onTap: () => _navigateToDetails(challenge),
                              ),
                              SizedBox(
                                height:
                                    MediaQuery.of(context).size.height * 0.02,
                              ),
                            ],
                          ),
                        )
                        .toList(),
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
    required VoidCallback onView,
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
                  Text(
                    challenge['name'] ?? '',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: context.signUpTextHeader,
                    ),
                  ),
                  Text(
                    challenge['description'] ?? '',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 14,
                      color: context.dashboardEcoTipText,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Duration and difficulty info
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 14,
                        color: context.dashboardEcoTipText,
                      ),
                      SizedBox(width: 4),
                      Text(
                        '${challenge['duration'] ?? 0} days',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                      SizedBox(width: 12),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _getDifficultyColor(
                            challenge['difficulty'] ?? '',
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          challenge['difficulty']?.toString().toUpperCase() ??
                              '',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.star, size: 16, color: Colors.amber),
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
                    onPressed: isJoined ? onView : onJoin,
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
                      isJoined ? 'View' : 'Start',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color:
                            isJoined ? Colors.white : context.signUpTextHeader,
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

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'beginner':
        return Colors.green;
      case 'intermediate':
        return Colors.orange;
      case 'expert':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _buildMyChallengeCard({
    required BuildContext context,
    required Map<String, dynamic> challenge,
    required VoidCallback onTap,
  }) {
    final progress = (challenge['progress'] ?? 0).toDouble();
    final isCompleted = challenge['isCompleted'] ?? false;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: context.challengeCardBackground,
          borderRadius: BorderRadius.circular(16),
          border:
              isCompleted ? Border.all(color: Colors.green, width: 2) : null,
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
                    Text(
                      challenge['name'] ?? challenge['challengeName'] ?? '',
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
                        'Progress: ${(progress).toInt()}%',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                      SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: progress / 100,
                        backgroundColor: Colors.grey.shade300,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          context.startButtonChallengesPage,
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
                          '${challenge['pointsEarned'] ?? 0}/${challenge['pointsAwarded'] ?? 0} points',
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
                  color:
                      isCompleted
                          ? Colors.green.withAlpha(26)
                          : context.imageFallbackGradientColor3,
                ),
                child: Center(
                  child: Text(
                    _getChallengeTypeIcon(
                      challenge['challengeType'] ?? challenge['type'] ?? '',
                    ),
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
      ),
    );
  }
}
