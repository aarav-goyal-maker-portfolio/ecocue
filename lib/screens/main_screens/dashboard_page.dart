// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:http/http.dart' as http;
import 'package:ecohealth/constants/globals.dart';
import 'package:ecohealth/models/ai_tip_models.dart';
import 'package:ecohealth/screens/helper_screens/daily_log_page.dart';
import 'package:ecohealth/services/ai_tips_service.dart';
import 'package:ecohealth/services/steps_service2.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Initialize the state variable to 0.0 directly.
  // This ensures the UI builds immediately with a zero value.
  double _carbonFootprint = 0.0;
  List<Map<String, dynamic>> myChallenges = [];
  List<Map<String, dynamic>> availableChallenges = [];
  bool isChallengesLoading = false;
  List<MapEntry<String, String>> tips = [];
  bool isLoadingTips = false;
  int _currentTipIndex = 0;
  Timer? _autoScrollTimer;
  Map<String, dynamic>? userProfile;
  bool isLoading = false;

  static const Map<String, int> countryTimezoneOffsets = {
    'India': 330, // UTC+5:30 (in minutes)
    'United States': -300, // UTC-5 (EST, in minutes)
    'United Kingdom': 0, // UTC+0 (GMT, in minutes)
    'United Arab Emirates': 240, // UTC+4 (in minutes)
    'Canada': -300, // UTC-5 (EST, in minutes)
    'Australia': 600, // UTC+10 (AEST, in minutes)
    'Germany': 60, // UTC+1 (CET, in minutes)
    'France': 60, // UTC+1 (CET, in minutes)
    'Netherlands': 60, // UTC+1 (CET, in minutes)
    'Singapore': 480, // UTC+8 (in minutes)
  };

  PageController _tipCarouselController = PageController();

  final TextEditingController _hydrationController = TextEditingController();
  String _hydrationValue = '1.8';

  @override
  void initState() {
    super.initState();
    // Load the data in the background.
    // The UI will already be visible with '0.0'.
    _loadTips();
    _loadDashboardChallenges();
    _loadInitialData();
  }

  Future<void> _fetchMyChallenges() async {
    final accessToken = await TokenManager.getValidAccessToken();
    if (accessToken == null) return;

    try {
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
        setState(() {
          myChallenges = List<Map<String, dynamic>>.from(
            data['activeChallenges'] ?? data['challenges'] ?? [],
          );
        });
      }
    } catch (e) {
      // Handle error silently for dashboard
    }
  }

  Future<void> _fetchAvailableChallenges() async {
    final accessToken = await TokenManager.getValidAccessToken();
    if (accessToken == null) return;

    try {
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
          availableChallenges = List<Map<String, dynamic>>.from(
            data['challenges'] ?? [],
          );
        });
      }
    } catch (e) {
      // Handle error silently for dashboard
    }
  }

  Future<void> _loadDashboardChallenges() async {
    setState(() {
      isChallengesLoading = true;
    });

    await Future.wait([_fetchMyChallenges(), _fetchAvailableChallenges()]);

    setState(() {
      isChallengesLoading = false;
    });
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

  bool _isChallengeJoined(String challengeId) {
    return myChallenges.any(
      (challenge) =>
          challenge['challengeId'] == challengeId ||
          challenge['id'] == challengeId,
    );
  }

  List<Map<String, dynamic>> _getDisplayChallenges() {
    List<Map<String, dynamic>> displayChallenges = [];

    // Add active challenges first
    displayChallenges.addAll(myChallenges);

    // Fill remaining slots with available challenges (not joined)
    final availableNotJoined =
        availableChallenges.where((challenge) {
          final challengeId = challenge['challengeId'] ?? challenge['id'];
          return !_isChallengeJoined(challengeId.toString());
        }).toList();

    // Shuffle and take up to 4 total challenges
    final remainingSlots = 4 - displayChallenges.length;
    if (remainingSlots > 0 && availableNotJoined.isNotEmpty) {
      availableNotJoined.shuffle(); // This randomizes the list
      displayChallenges.addAll(availableNotJoined.take(remainingSlots));
    }

    return displayChallenges;
  }

  // This method runs in the background and updates the UI when it's done.
  Future<void> _loadInitialData() async {
    // Load carbon footprint data
    final loadedFootprint =
        await CarbonFootprintData.getCurrentCarbonFootprint();

    // Load hydration value
    final prefs = await SharedPreferences.getInstance();
    final loadedHydration = prefs.getString('hydration') ?? '1.8';

    // Use setState once after all data is loaded to trigger a single UI rebuild.
    if (mounted) {
      // Check if the widget is still in the widget tree
      setState(() {
        _carbonFootprint = loadedFootprint;
        _hydrationValue = loadedHydration;
        _hydrationController.text = _hydrationValue;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground, // Assuming theme extension
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pass the current state variable to the build methods
              _buildCarbonFootprintSection(context, _carbonFootprint),
              const SizedBox(height: 30),

              _buildChartSection(context),
              const SizedBox(height: 30),

              _buildHealthSummarySection(context),
              const SizedBox(height: 30),

              _buildEcoTipsSection(context),
              const SizedBox(height: 30),

              _buildQuickAccessSection(context),
              const SizedBox(height: 30),

              _buildChallengesSection(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _loadTips() async {
    try {
      setState(() {
        isLoadingTips = true;
      });

      // Get today's tips from the service
      final tipResponse = await AiTipsService.getTodaysTip();

      if (tipResponse != null && tipResponse.success) {
        // Convert the tips map to a list of tip entries
        final tipEntries = tipResponse.tips.entries.toList();

        setState(() {
          tips = tipEntries; // Store as list of MapEntry<String, String>
          isLoadingTips = false;
        });

        // Enable carousel if we have multiple tips
        if (tips.length > 1) {
          _startAutoScroll();
        }
      } else {
        setState(() {
          tips = [];
          isLoadingTips = false;
        });
      }
    } catch (e) {
      print('Error loading tips: $e');
      setState(() {
        tips = [];
        isLoadingTips = false;
      });
    }
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_tipCarouselController.hasClients && tips.length > 1) {
        _currentTipIndex = (_currentTipIndex + 1) % tips.length;
        _tipCarouselController.animateToPage(
          _currentTipIndex,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'transport':
      case 'transportation':
        return Icons.directions_car;
      case 'lifestyle':
        return Icons.eco;
      case 'energy':
        return Icons.flash_on;
      case 'food':
        return Icons.restaurant;
      case 'water':
        return Icons.water_drop;
      case 'waste':
        return Icons.recycling;
      default:
        return Icons.lightbulb;
    }
  }

  Color _getImpactColor(BuildContext context, String category) {
    // Since we don't have impact levels anymore, we'll use category-based colors
    switch (category.toLowerCase()) {
      case 'transport':
      case 'transportation':
        return Colors.red; // High impact category
      case 'energy':
        return Colors.orange; // Medium impact category
      case 'food':
      case 'water':
      case 'waste':
        return Colors.green; // Lower impact categories
      case 'lifestyle':
      default:
        return Colors.blue; // Default color
    }
  }

  // Updated _buildEcoTipsSection method
  Widget _buildEcoTipsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Eco Tips of the Day',
          style: TextStyle(
            fontFamily: 'Lexend',
            color: context.signUpTextHeader,
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 20),

        if (isLoadingTips)
          _buildLoadingTipCard(context)
        else if (tips.isEmpty)
          _buildEmptyTipCard(context)
        else if (tips.length == 1)
          _buildSingleTipCard(context, tips.first)
        else
          _buildCarouselTipCards(context),
      ],
    );
  }

  Widget _buildLoadingTipCard(BuildContext context) {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: context.dashboardEcoTipCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
        ),
      ),
    );
  }

  Widget _buildEmptyTipCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.dashboardEcoTipCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No tips available',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.signUpTextHeader,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Check back later for personalized eco tips!',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.dashboardEcoTipText,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: context.dashboardEcoTipIconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.eco, color: Colors.white, size: 40),
          ),
        ],
      ),
    );
  }

  Widget _buildSingleTipCard(
    BuildContext context,
    MapEntry<String, String> tipEntry,
  ) {
    final category = tipEntry.key;
    final tipMessage = tipEntry.value;

    return Container(
      padding: const EdgeInsets.only(left: 12, right: 12, top: 16),
      decoration: BoxDecoration(
        color: context.dashboardEcoTipCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getImpactColor(context, category).withAlpha(26),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _getImpactColor(
                            context,
                            category,
                          ).withAlpha(80),
                        ),
                      ),
                      child: Text(
                        category.toUpperCase(),
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          color: _getImpactColor(context, category),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  tipMessage,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.signUpTextHeader,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.eco, size: 16, color: Colors.green),
                    const SizedBox(width: 4),
                    Text(
                      'Eco-friendly tip',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        color: Colors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: context.dashboardEcoTipIconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _getCategoryIcon(category),
              color: Colors.white,
              size: 40,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarouselTipCards(BuildContext context) {
    return Column(
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: 250, // adapt this if needed
          ),
          child: GestureDetector(
            onPanDown: (details) => _stopAutoScroll(),
            onPanCancel: () => _startAutoScroll(),
            child: PageView.builder(
              controller: _tipCarouselController,
              onPageChanged: (index) {
                setState(() {
                  _currentTipIndex = index;
                });
              },
              itemCount: tips.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _buildSingleTipCard(context, tips[index]),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (tips.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children:
                tips.asMap().entries.map((entry) {
                  return Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          _currentTipIndex == entry.key
                              ? Colors.green
                              : Colors.grey.shade300,
                    ),
                  );
                }).toList(),
          ),
      ],
    );
  }

  Widget _buildCarbonFootprintSection(
    BuildContext context,
    double currentFootprint,
  ) {
    // Calculate widthX here, right before you need it.
    final double widthX = (currentFootprint / 10.0).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Daily Carbon\nFootprint',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.signUpTextHeader, // Assuming theme extension
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              // Use the passed-in value, formatted to 2 decimal places
              '${currentFootprint.toStringAsFixed(2)} kg / 10 kg CO2e',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.signUpTextHeader, // Assuming theme extension
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          height: 8,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: context.dashboardProgressBarBg, // Assuming theme extension
          ),
          child: Stack(
            children: [
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                // Use the calculated widthX
                widthFactor: widthX,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color:
                        context
                            .dashboardProgressBarFg, // Assuming theme extension
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

Widget _buildChartSection(BuildContext context) {
  return SizedBox(
    height: 200,
    child: FutureBuilder<WeeklySummary?>(
      future: WeeklySummaryService.getWeeklySummary(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        // Generate past 7 days ending with today
        final List<DateTime> past7Days = List.generate(7, (index) {
          return DateTime.now().subtract(Duration(days: 6 - index));
        });

        List<FlSpot> spots = [];
        List<String> dayLabels = [];

        // Create chart data for all 7 days
        for (int i = 0; i < past7Days.length; i++) {
          final currentDate = past7Days[i];
          final dateString = "${currentDate.year}-${currentDate.month.toString().padLeft(2, '0')}-${currentDate.day.toString().padLeft(2, '0')}";
          
          double carbonFootprint = 0.0;
          
          // Find matching log data if available
          if (snapshot.hasData && snapshot.data != null) {
            final weeklySummary = snapshot.data!;
            try {
              final matchingLog = weeklySummary.dailyLogsSorted.firstWhere(
                (log) => log.date == dateString,
              );
              carbonFootprint = matchingLog.calculatedDailyCarbonFootprint;
            } catch (e) {
              // No matching log found, keep carbonFootprint as 0.0
            }
          }
          
          spots.add(FlSpot(i.toDouble(), carbonFootprint));
          dayLabels.add(_getDayName(currentDate.weekday));
        }

        // Calculate maxY based on actual data, with minimum of 50
        final maxFootprint = spots.map((e) => e.y).reduce((a, b) => a > b ? a : b);
        final chartMaxY = maxFootprint > 0 ? (maxFootprint * 1.2).ceilToDouble() : 50.0;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: SizedBox(
            width: MediaQuery.of(context).size.width * 1.5,
            child: LineChart(
              LineChartData(
                backgroundColor: Colors.transparent,
                gridData: const FlGridData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= 0 && value.toInt() < dayLabels.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              dayLabels[value.toInt()],
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                color: context.dashboardChartLine,
                                fontSize: 14,
                              ),
                            ),
                          );
                        }
                        return const Text('');
                      },
                      reservedSize: 30,
                      interval: 1,
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.5,
                    color: context.dashboardChartLine,
                    barWidth: 3,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          context.dashboardChartLine.withValues(alpha: 0.3),
                          context.dashboardChartLine.withValues(alpha: 0.1),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ],
                minX: 0,
                maxX: 6, // Always 7 days (0-6)
                minY: 0,
                maxY: chartMaxY,
              ),
            ),
          ),
        );
      },
    ),
  );
}

  // Widget _buildChartSection(BuildContext context) {
  //   return SizedBox(
  //     height: 200,
  //     child: FutureBuilder<WeeklySummary?>(
  //       future: WeeklySummaryService.getWeeklySummary(),
  //       builder: (context, snapshot) {
  //         if (snapshot.connectionState == ConnectionState.waiting) {
  //           return const Center(child: CircularProgressIndicator());
  //         }

  //         if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
  //           return Center(
  //             child: Column(
  //               mainAxisAlignment: MainAxisAlignment.center,
  //               children: [
  //                 Icon(
  //                   Icons.show_chart,
  //                   size: 48,
  //                   color: context.dashboardEcoTipText.withOpacity(0.3),
  //                 ),
  //                 const SizedBox(height: 16),
  //                 Text(
  //                   'No chart data available',
  //                   style: TextStyle(
  //                     fontFamily: 'Lexend',
  //                     fontSize: 16,
  //                     color: context.dashboardEcoTipText,
  //                   ),
  //                 ),
  //                 const SizedBox(height: 8),
  //                 Text(
  //                   'Start logging to see your trends',
  //                   style: TextStyle(
  //                     fontFamily: 'Lexend',
  //                     fontSize: 14,
  //                     color: context.dashboardEcoTipText.withOpacity(0.7),
  //                   ),
  //                 ),
  //               ],
  //             ),
  //           );
  //         }

  //         final weeklySummary = snapshot.data!;
  //         final past7Days = weeklySummary.dailyLogsSorted.take(7).toList();

  //         // Handle case where there are no daily logs
  //         if (past7Days.isEmpty) {
  //           return Center(
  //             child: Column(
  //               mainAxisAlignment: MainAxisAlignment.center,
  //               children: [
  //                 Icon(
  //                   Icons.show_chart,
  //                   size: 48,
  //                   color: context.dashboardEcoTipText.withOpacity(0.3),
  //                 ),
  //                 const SizedBox(height: 16),
  //                 Text(
  //                   'No data to display',
  //                   style: TextStyle(
  //                     fontFamily: 'Lexend',
  //                     fontSize: 16,
  //                     color: context.dashboardEcoTipText,
  //                   ),
  //                 ),
  //                 const SizedBox(height: 8),
  //                 Text(
  //                   'Log your daily activities to see trends',
  //                   style: TextStyle(
  //                     fontFamily: 'Lexend',
  //                     fontSize: 14,
  //                     color: context.dashboardEcoTipText.withOpacity(0.7),
  //                   ),
  //                 ),
  //               ],
  //             ),
  //           );
  //         }

  //         // Create spots from past 7 days data
  //         List<FlSpot> spots = [];
  //         List<String> dayLabels = [];

  //         for (int i = 0; i < past7Days.length; i++) {
  //           final log = past7Days[i];
  //           spots.add(FlSpot(i.toDouble(), log.calculatedDailyCarbonFootprint));

  //           // Get day name for labels
  //           final date = DateTime.parse(log.date);
  //           dayLabels.add(_getDayName(date.weekday));
  //         }

  //         // Calculate maxY based on actual data
  //         final maxFootprint =
  //             spots.isEmpty
  //                 ? 50.0
  //                 : spots.map((e) => e.y).reduce((a, b) => a > b ? a : b);
  //         final chartMaxY =
  //             (maxFootprint * 1.2).ceilToDouble(); // Add 20% padding

  //         return SingleChildScrollView(
  //           scrollDirection: Axis.horizontal,
  //           padding: const EdgeInsets.symmetric(horizontal: 10),
  //           child: SizedBox(
  //             width: MediaQuery.of(context).size.width * 1.5, // Adjusted width
  //             child: LineChart(
  //               LineChartData(
  //                 backgroundColor: Colors.transparent,
  //                 gridData: const FlGridData(show: false),
  //                 titlesData: FlTitlesData(
  //                   leftTitles: const AxisTitles(
  //                     sideTitles: SideTitles(showTitles: false),
  //                   ),
  //                   rightTitles: const AxisTitles(
  //                     sideTitles: SideTitles(showTitles: false),
  //                   ),
  //                   topTitles: const AxisTitles(
  //                     sideTitles: SideTitles(showTitles: false),
  //                   ),
  //                   bottomTitles: AxisTitles(
  //                     sideTitles: SideTitles(
  //                       showTitles: true,
  //                       getTitlesWidget: (value, meta) {
  //                         if (value.toInt() >= 0 &&
  //                             value.toInt() < dayLabels.length) {
  //                           return Padding(
  //                             padding: const EdgeInsets.symmetric(
  //                               horizontal: 8,
  //                             ),
  //                             child: Text(
  //                               dayLabels[value.toInt()],
  //                               style: TextStyle(
  //                                 fontFamily: 'Lexend',
  //                                 color: context.dashboardChartLine,
  //                                 fontSize: 14,
  //                               ),
  //                             ),
  //                           );
  //                         }
  //                         return const Text('');
  //                       },
  //                       reservedSize: 30,
  //                       interval: 1,
  //                     ),
  //                   ),
  //                 ),
  //                 borderData: FlBorderData(show: false),
  //                 lineBarsData: [
  //                   LineChartBarData(
  //                     spots: spots,
  //                     isCurved: true,
  //                     curveSmoothness: 0.5,
  //                     color: context.dashboardChartLine,
  //                     barWidth: 3,
  //                     dotData: const FlDotData(show: false),
  //                     belowBarData: BarAreaData(
  //                       show: true,
  //                       gradient: LinearGradient(
  //                         begin: Alignment.topCenter,
  //                         end: Alignment.bottomCenter,
  //                         colors: [
  //                           context.dashboardChartLine.withValues(alpha: 0.3),
  //                           context.dashboardChartLine.withValues(alpha: 0.1),
  //                           Colors.transparent,
  //                         ],
  //                       ),
  //                     ),
  //                   ),
  //                 ],
  //                 minX: 0,
  //                 maxX: (past7Days.length - 1).toDouble(),
  //                 minY: 0,
  //                 maxY: chartMaxY,
  //               ),
  //             ),
  //           ),
  //         );
  //       },
  //     ),
  //   );
  // }

  // Helper function to get day name
  String _getDayName(int weekday) {
    switch (weekday) {
      case 1:
        return 'Mon';
      case 2:
        return 'Tue';
      case 3:
        return 'Wed';
      case 4:
        return 'Thu';
      case 5:
        return 'Fri';
      case 6:
        return 'Sat';
      case 7:
        return 'Sun';
      default:
        return '';
    }
  }

  Widget _buildHealthSummarySection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Health Summary',
          style: TextStyle(
            fontFamily: 'Lexend',
            color: context.signUpTextHeader,
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: StepsWidget()),
            const SizedBox(width: 16),
            Expanded(
              child: _buildHealthCard(
                context,
                'Hydration',
                _buildEditableHydrationValue(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEditableHydrationValue(BuildContext context) {
    return FutureBuilder<SharedPreferences>(
      future: SharedPreferences.getInstance(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return SizedBox.shrink();

        final prefs = snapshot.data!;
        final now = DateTime.now().toUtc().add(Duration(hours: 5, minutes: 30));
        final todayKey = '${now.year}-${now.month}-${now.day}';

        final savedDate = prefs.getString('hydration_date') ?? '';
        final savedValue = prefs.getString('hydration_value') ?? '0';

        final isToday = savedDate == todayKey;
        final controller = TextEditingController(
          text: isToday ? savedValue : '0',
        );
        final focusNode = FocusNode();

        focusNode.addListener(() {
          if (!focusNode.hasFocus) {
            final text =
                controller.text.trim().isEmpty ? '0' : controller.text.trim();
            prefs.setString('hydration_value', text);
            prefs.setString('hydration_date', todayKey);
          }
        });

        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IntrinsicWidth(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: context.signUpTextHeader,
                  fontSize: 32,
                  fontWeight: FontWeight.w600,
                ),
                decoration: const InputDecoration.collapsed(hintText: ''),
                onSubmitted: (val) {
                  prefs.setString(
                    'hydration_value',
                    val.trim().isEmpty ? '0' : val.trim(),
                  );
                  prefs.setString('hydration_date', todayKey);
                },
              ),
            ),
            const SizedBox(width: 2),
            Text(
              'L',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.signUpTextHeader,
                fontSize: 32,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHealthCard(
    BuildContext context,
    String title,
    Widget valueWidget,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFF406633), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Lexend',
              color: context.signUpTextHeader,
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 8),
          valueWidget,
        ],
      ),
    );
  }

  Widget _buildQuickAccessSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Access',
          style: TextStyle(
            fontFamily: 'Lexend',
            color: context.signUpTextHeader,
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: () => _handleDailyLogTap(context),
              child: _buildQuickAccessButton(context, 'Daily Log'),
            ),
          ],
        ),
      ],
    );
  }

  void _handleDailyLogTap(BuildContext context) {
    // Get user's country
    final userCountry = userProfile?['country'] ?? "India";

    // Get the timezone offset for the user's country
    final timezoneOffsetMinutes =
        countryTimezoneOffsets[userCountry] ??
        330; // Default to India if country not found

    // Get current time in user's timezone
    final now = DateTime.now().toUtc().add(
      Duration(minutes: timezoneOffsetMinutes),
    );
    final currentHour = now.hour;

    debugPrint('User country: $userCountry');
    debugPrint('Timezone offset: $timezoneOffsetMinutes minutes');
    debugPrint('Current local time: $now');
    debugPrint('Current hour: $currentHour');

    if (currentHour >= 21) {
      // 9 PM or later in user's local time
      // Direct navigation without popup
      debugPrint('Navigating to daily log with steps: $globalStepCount');
      context.push('/daily-log', extra: globalStepCount ?? 0);
    } else {
      // Show restriction dialog
      _showTimeRestrictionDialog(context, userCountry);
    }
  }

  // Updated restriction dialog to show user's local time
  void _showTimeRestrictionDialog(BuildContext context, String userCountry) {
    final timezoneOffsetMinutes = countryTimezoneOffsets[userCountry] ?? 330;
    final localTime = DateTime.now().toUtc().add(
      Duration(minutes: timezoneOffsetMinutes),
    );
    final localTimeString =
        "${localTime.hour.toString().padLeft(2, '0')}:${localTime.minute.toString().padLeft(2, '0')}";

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Daily Log Restricted'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily log is only available from 9:00 PM onwards in your local time.',
              ),
              SizedBox(height: 8),
              Text('Your current local time: $localTimeString'),
              Text('Country: $userCountry'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickAccessButton(BuildContext context, String title) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(
        color: context.bgColor,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: context.borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: context.shadowColor,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.eco, color: context.iconColor, size: 22),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: context.textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChallengesSection() {
    if (isChallengesLoading) {
      return Container(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final displayChallenges = _getDisplayChallenges();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              myChallenges.isNotEmpty
                  ? 'Your Challenges'
                  : 'Available Challenges',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            InkWell(
              onTap: () {
                context.go('/challenges');
              },
              child: Text(
                'View More...',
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
        const SizedBox(height: 16),
        if (displayChallenges.isEmpty)
          Container(
            height: 100,
            child: Center(
              child: Text(
                'No challenges available',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: context.dashboardEcoTipText,
                ),
              ),
            ),
          )
        else
          ...displayChallenges.map((challenge) {
            final isJoined = _isChallengeJoined(
              (challenge['challengeId'] ?? challenge['id']).toString(),
            );

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildDashboardChallengeCard(
                context: context,
                challenge: challenge,
                isJoined: isJoined,
              ),
            );
          }).toList(),
      ],
    );
  }

  Widget _buildDashboardChallengeCard({
    required BuildContext context,
    required Map<String, dynamic> challenge,
    required bool isJoined,
  }) {
    return GestureDetector(
      onTap: () {
        if (isJoined) {
          context.push('/challenge-details', extra: challenge);
        } else {
          context.go('/challenges');
        }
      },
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          color: context.challengeCardBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Icon section
            Container(
              width: 80,
              height: 80,
              margin: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: context.imageFallbackGradientColor3,
              ),
              child: Center(
                child: Text(
                  _getChallengeTypeIcon(
                    challenge['challengeType'] ?? challenge['type'] ?? '',
                  ),
                  style: TextStyle(fontSize: 30),
                ),
              ),
            ),

            // Content section
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      challenge['challengeName'] ?? challenge['name'] ?? '',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: context.signUpTextHeader,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    if (isJoined) ...[
                      Text(
                        'Progress: ${((challenge['progress'] ?? 0)).toInt()}%',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                    ] else ...[
                      Text(
                        '${challenge['pointsAwarded'] ?? 0} points • ${challenge['duration'] ?? 0} days',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12,
                          color: context.dashboardEcoTipText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Arrow icon
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: context.dashboardEcoTipText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadUserProfile() async {
    try {
      // Set loading state
      setState(() {
        isLoading = true;
      });

      // First try to get cached user data
      final cachedUserData = await TokenManager.getUserData();
      if (cachedUserData != null) {
        setState(() {
          userProfile = cachedUserData;
          isLoading = false;
        });
      }

      // Then fetch fresh data from API
      final freshProfile = await ApiService.getUserProfile();
      if (freshProfile != null) {
        setState(() {
          userProfile = freshProfile;
          isLoading = false;
        });

        // Update cached data
        await TokenManager.saveTokens(
          accessToken: await TokenManager.getAccessToken() ?? '',
          refreshToken: await TokenManager.getRefreshToken() ?? '',
          userData: freshProfile,
        );
      } else {
        // If API call fails but we have cached data, that's ok
        if (cachedUserData == null) {
          setState(() {
            isLoading = false;
          });

          // Check mounted before using context
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to load profile data'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      print('Error loading profile: $e');

      // Check mounted before using context
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading profile: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _tipCarouselController.dispose();
    super.dispose();
    _loadUserProfile();
  }
}
