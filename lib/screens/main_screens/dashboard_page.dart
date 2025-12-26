import 'dart:async';
import 'dart:convert';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/models/climate_news_models.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/climate_news_service.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/widgets/climate_news_card.dart';
import 'package:ecohealth/widgets/custom_fab.dart';
import 'package:http/http.dart' as http;
import 'package:ecohealth/models/ai_tip_models.dart';
import 'package:ecohealth/screens/helper_screens/daily_log_page.dart';
import 'package:ecohealth/services/ai_tips_service.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:provider/provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Carbon footprint data
  double _carbonFootprint = 0.0;

  // Eco tips
  List<MapEntry<String, String>> tips = [];
  bool isLoadingTips = false;

  // User profile
  Map<String, dynamic>? userProfile;
  bool isLoading = false;

  // Weekly summary for chart
  WeeklySummary? _weeklySummary;
  bool _isLoadingWeeklySummary = false;

  // Global statistics
  Map<String, dynamic>? _globalStats;
  bool _isLoadingGlobalStats = false;

  // Chart time range selector
  int _selectedTimeRange = 7; // 7, 14, or 30 days

  // Climate news
  List<ClimateNewsArticle> _climateNews = [];
  bool _isLoadingNews = false;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    _loadTips();
    _loadInitialData();
    _loadWeeklySummary();
    _loadGlobalStats();
    _loadClimateNews();
  }

  Future<void> _loadWeeklySummary() async {
    setState(() {
      _isLoadingWeeklySummary = true;
    });

    try {
      final summary = await WeeklySummaryService.getWeeklySummary();
      if (mounted) {
        setState(() {
          _weeklySummary = summary;
          _isLoadingWeeklySummary = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _weeklySummary = null;
          _isLoadingWeeklySummary = false;
        });
      }
    }
  }

  Future<void> _refreshChartData() async {
    await _loadWeeklySummary();
    await _loadInitialData();
  }

  Future<void> _loadGlobalStats() async {
    setState(() {
      _isLoadingGlobalStats = true;
    });

    try {
      String? accessToken = await TokenManager.getAccessToken();
      if (accessToken == null) return;

      final response = await http.get(
        Uri.parse('https://bckn.bytespheredigital.com/api/onboarding/carbon-data'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            _globalStats = data;
            _isLoadingGlobalStats = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _globalStats = null;
            _isLoadingGlobalStats = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading global stats: $e');
      if (mounted) {
        setState(() {
          _globalStats = null;
          _isLoadingGlobalStats = false;
        });
      }
    }
  }

  Future<void> _loadInitialData() async {
    final loadedFootprint =
        await CarbonFootprintData.getCurrentCarbonFootprint();

    if (mounted) {
      setState(() {
        _carbonFootprint = loadedFootprint;
      });
    }
  }

  Future<void> _loadTips() async {
    try {
      setState(() {
        isLoadingTips = true;
      });

      final tipResponse = await AiTipsService.getTodaysTip();

      if (tipResponse != null && tipResponse.success) {
        final tipEntries = tipResponse.tips.entries.toList();

        setState(() {
          tips = tipEntries;
          isLoadingTips = false;
        });
      } else {
        setState(() {
          tips = [];
          isLoadingTips = false;
        });
      }
    } catch (e) {
      setState(() {
        tips = [];
        isLoadingTips = false;
      });
    }
  }

  Future<void> _loadClimateNews() async {
    setState(() {
      _isLoadingNews = true;
    });

    try {
      final articles = await ClimateNewsService.getClimateNews();
      if (mounted) {
        setState(() {
          _climateNews = articles;
          _isLoadingNews = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading climate news: $e');
      if (mounted) {
        setState(() {
          _climateNews = [];
          _isLoadingNews = false;
        });
      }
    }
  }

  Future<void> _loadUserProfile() async {
    try {
      setState(() {
        isLoading = true;
      });

      final cachedUserData = await TokenManager.getUserData();
      if (cachedUserData != null) {
        setState(() {
          userProfile = cachedUserData;
          isLoading = false;
        });
      }

      final freshProfile = await ApiService.getUserProfile();
      if (freshProfile != null) {
        setState(() {
          userProfile = freshProfile;
          isLoading = false;
        });

        await TokenManager.saveTokens(
          accessToken: await TokenManager.getAccessToken() ?? '',
          refreshToken: await TokenManager.getRefreshToken() ?? '',
          userData: freshProfile,
        );
      } else {
        if (cachedUserData == null) {
          setState(() {
            isLoading = false;
          });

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
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: InfoFAB(),
      backgroundColor: context.dashboardBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Spacer for global EcoPoints widget overlay
              const SizedBox(height: 50),

              // 1. EcoPoints Banner Section (NEW)
              _buildEcoPointsBanner(context),
              const SizedBox(height: 30),

              // 2. Carbon Footprint Progress Bars
              _buildCarbonFootprintSection(context, _carbonFootprint),
              const SizedBox(height: 30),

              // 3. Line Chart with Time Range Selector
              _buildChartSection(context),
              const SizedBox(height: 30),

              // 4. Eco Tips Cards (Redesigned)
              _buildEcoTipsSection(context),
              const SizedBox(height: 30),

              // 5. Climate News Section (NEW)
              _buildClimateNewsSection(context),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // 1. EcoPoints Banner Section
  // =====================================================
  Widget _buildEcoPointsBanner(BuildContext context) {
    return Consumer<EcoPointsProvider>(
      builder: (context, provider, child) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.ecoPointsGradientStart,
                context.ecoPointsGradientEnd,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: context.ecoPointsGlow.withOpacity(0.3),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: context.ecoPointsGlow.withOpacity(0.15),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Large Points Display
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [
                        context.ecoPointsGold,
                        context.ecoPointsGlow,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ).createShader(bounds),
                    child: const Icon(
                      Icons.eco_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  const SizedBox(width: 12),
                  provider.isLoading
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: context.signUpTextHeader,
                          ),
                        )
                      : Text(
                          '${provider.currentPoints}',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                            color: context.signUpTextHeader,
                          ),
                        ),
                  const SizedBox(width: 8),
                  Text(
                    'points',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: context.dashboardEcoTipText,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Streak Badges Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildStreakBadge(
                    context: context,
                    icon: Icons.calendar_today_rounded,
                    label: 'Daily Log',
                    value: provider.dailyLogStreak,
                    color: context.postLikedColor,
                  ),
                  Container(
                    width: 1,
                    height: 40,
                    color: context.dashboardEcoTipText.withOpacity(0.2),
                  ),
                  _buildStreakBadge(
                    context: context,
                    icon: Icons.forum_rounded,
                    label: 'Posts',
                    value: provider.communityPostStreak,
                    color: context.startButtonChallengesPage,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStreakBadge({
    required BuildContext context,
    required IconData icon,
    required String label,
    required int value,
    required Color color,
  }) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 6),
            Text(
              '$value',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '$label Streak',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: context.dashboardEcoTipText,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // 2. Carbon Footprint Progress Section
  // =====================================================
  Widget _buildCarbonFootprintSection(
    BuildContext context,
    double currentFootprint,
  ) {
    final double globalAverage = _globalStats != null
        ? (_globalStats!['summary']?['averageCarbonFootprint'] ?? 22.04).toDouble()
        : 22.04;
    final double userFootprint = currentFootprint;

    final double maxScale = 50.0;
    final double globalProgress = (globalAverage / maxScale).clamp(0.0, 1.0);
    final double userProgress = (userFootprint / maxScale).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Global Emission Section
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Global Average',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.signUpTextHeader.withOpacity(0.7),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${globalAverage.toStringAsFixed(1)} kg CO2e',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.dashboardEcoTipText,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              height: 10,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                color: context.dashboardProgressBarBg,
              ),
              child: Stack(
                children: [
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: globalProgress,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        color: const Color(0xFF4CAF50),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Your Emission Section
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Your Emission',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.signUpTextHeader.withOpacity(0.7),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${userFootprint.toStringAsFixed(1)} kg CO2e',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.dashboardEcoTipText,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              height: 10,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                color: context.dashboardProgressBarBg,
              ),
              child: Stack(
                children: [
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: userProgress,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        color: userFootprint <= globalAverage
                            ? const Color(0xFF4CAF50)
                            : Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =====================================================
  // 3. Line Chart Section with Time Range Selector
  // =====================================================
  Widget _buildChartSection(BuildContext context) {
    return Container(
      width: double.infinity,
      height: MediaQuery.of(context).size.height * 0.42,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      decoration: BoxDecoration(
        color: context.trackCardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.trackCardBorder, width: 1),
      ),
      child: _isLoadingWeeklySummary
          ? const Center(child: CircularProgressIndicator())
          : _buildLineChart(context),
    );
  }

  Widget _buildLineChart(BuildContext context) {
    // Generate days based on selected time range
    final List<DateTime> days = List.generate(_selectedTimeRange, (index) {
      return DateTime.now().subtract(Duration(days: _selectedTimeRange - 1 - index));
    });

    // Calculate chart data
    double totalFootprint = 0.0;
    List<FlSpot> spots = [];

    for (int i = 0; i < days.length; i++) {
      final currentDate = days[i];
      final dateString =
          "${currentDate.year}-${currentDate.month.toString().padLeft(2, '0')}-${currentDate.day.toString().padLeft(2, '0')}";

      double carbonFootprint = 0.0;

      if (_weeklySummary != null) {
        try {
          final matchingLog = _weeklySummary!.dailyLogsSorted
              .firstWhere((log) => log.date == dateString);
          carbonFootprint = matchingLog.calculatedDailyCarbonFootprint;
        } catch (e) {
          // No matching log found
        }
      }

      spots.add(FlSpot(i.toDouble(), carbonFootprint));
      totalFootprint += carbonFootprint;
    }

    // Calculate percentage change
    final previousPeriodTotal = 280.0; // Placeholder
    final percentageChange = totalFootprint > 0
        ? ((totalFootprint - previousPeriodTotal) / previousPeriodTotal * 100)
        : -100.0;
    final isPositive = percentageChange >= 0;

    // Calculate max Y value
    double maxY = spots.isNotEmpty
        ? spots.map((s) => s.y).reduce((a, b) => a > b ? a : b) + 10
        : 50;
    maxY = maxY.clamp(30.0, double.infinity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with title and time range selector
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Carbon Footprint',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: context.signUpTextHeader,
              ),
            ),
            _buildTimeRangeSelector(context),
          ],
        ),
        const SizedBox(height: 12),

        // Total and percentage change
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${totalFootprint.toStringAsFixed(1)}',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(width: 4),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'kg CO2e',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  color: context.dashboardEcoTipText,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: (isPositive ? Colors.red : context.postLikedColor)
                    .withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                    size: 14,
                    color: isPositive ? Colors.red : context.postLikedColor,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '${percentageChange.abs().toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isPositive ? Colors.red : context.postLikedColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Line Chart
        Expanded(
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 4,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: context.trackCardBorder.withOpacity(0.5),
                  strokeWidth: 1,
                  dashArray: [5, 5],
                ),
              ),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    interval: _getBottomTitleInterval(),
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index >= 0 && index < days.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            _getDateLabel(days[index]),
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 10,
                              color: context.dashboardEcoTipText,
                            ),
                          ),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                leftTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              borderData: FlBorderData(show: false),
              minX: 0,
              maxX: (_selectedTimeRange - 1).toDouble(),
              minY: 0,
              maxY: maxY,
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  curveSmoothness: 0.3,
                  color: context.trackPageGraphColor,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, barData, index) {
                      return FlDotCirclePainter(
                        radius: 4,
                        color: context.trackPageGraphColor,
                        strokeWidth: 2,
                        strokeColor: context.trackCardBackground,
                      );
                    },
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        context.trackPageGraphColor.withOpacity(0.3),
                        context.trackPageGraphColor.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ],
              lineTouchData: LineTouchData(
                enabled: true,
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (spot) => context.trackCardBackground,
                  tooltipBorder: BorderSide(color: context.trackCardBorder),
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final index = spot.x.toInt();
                      final date = index < days.length ? days[index] : DateTime.now();
                      return LineTooltipItem(
                        '${_getFullDateLabel(date)}\n${spot.y.toStringAsFixed(1)} kg',
                        TextStyle(
                          fontFamily: 'Lexend',
                          color: context.signUpTextHeader,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      );
                    }).toList();
                  },
                ),
                handleBuiltInTouches: true,
              ),
            ),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          ),
        ),
      ],
    );
  }

  Widget _buildTimeRangeSelector(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.dashboardProgressBarBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [7, 14, 30].map((days) {
          final isSelected = _selectedTimeRange == days;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedTimeRange = days;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? context.startButtonChallengesPage
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${days}D',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? Colors.white
                      : context.dashboardEcoTipText,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  double _getBottomTitleInterval() {
    if (_selectedTimeRange <= 7) return 1;
    if (_selectedTimeRange <= 14) return 2;
    return 5;
  }

  String _getDateLabel(DateTime date) {
    if (_selectedTimeRange <= 7) {
      return _getDayName(date.weekday);
    } else {
      return '${date.day}/${date.month}';
    }
  }

  String _getFullDateLabel(DateTime date) {
    return '${_getDayName(date.weekday)}, ${date.day}/${date.month}';
  }

  String _getDayName(int weekday) {
    switch (weekday) {
      case 1: return 'Mon';
      case 2: return 'Tue';
      case 3: return 'Wed';
      case 4: return 'Thu';
      case 5: return 'Fri';
      case 6: return 'Sat';
      case 7: return 'Sun';
      default: return '';
    }
  }

  // =====================================================
  // 4. Eco Tips Section (Redesigned - Vertical Cards)
  // =====================================================
  Widget _buildEcoTipsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Eco Tips of the Day',
          style: TextStyle(
            fontFamily: 'Lexend',
            color: context.signUpTextHeader,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),

        if (isLoadingTips)
          _buildLoadingTipCard(context)
        else if (tips.isEmpty)
          _buildEmptyTipCard(context)
        else
          Column(
            children: tips.take(3).map((tipEntry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildEcoTipCard(context, tipEntry),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildLoadingTipCard(BuildContext context) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: context.trackCardBackground,
        borderRadius: BorderRadius.circular(16),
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
        color: context.trackCardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.trackCardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: context.dashboardEcoTipIconBg.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.eco,
              color: context.dashboardEcoTipIconBg,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No tips available',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.signUpTextHeader,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Check back later for personalized eco tips!',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.dashboardEcoTipText,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEcoTipCard(BuildContext context, MapEntry<String, String> tipEntry) {
    final category = tipEntry.key;
    final tipMessage = tipEntry.value;
    final categoryColor = _getImpactColor(context, category);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.trackCardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: categoryColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category icon container
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: categoryColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _getCategoryIcon(category),
              color: categoryColor,
              size: 24,
            ),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category label
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: categoryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    category.toUpperCase(),
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: categoryColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // Tip message
                Text(
                  tipMessage,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: context.signUpTextHeader,
                    height: 1.4,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'transport':
      case 'transportation':
        return Icons.directions_car_rounded;
      case 'lifestyle':
        return Icons.eco_rounded;
      case 'energy':
        return Icons.flash_on_rounded;
      case 'food':
        return Icons.restaurant_rounded;
      case 'water':
        return Icons.water_drop_rounded;
      case 'waste':
        return Icons.recycling_rounded;
      default:
        return Icons.lightbulb_rounded;
    }
  }

  Color _getImpactColor(BuildContext context, String category) {
    switch (category.toLowerCase()) {
      case 'transport':
      case 'transportation':
        return Colors.red;
      case 'energy':
        return Colors.orange;
      case 'food':
      case 'water':
      case 'waste':
        return const Color(0xFF4CAF50);
      case 'lifestyle':
      default:
        return Colors.blue;
    }
  }

  // =====================================================
  // 5. Climate News Section (NEW)
  // =====================================================
  Widget _buildClimateNewsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Climate News',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.signUpTextHeader,
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_climateNews.isNotEmpty)
              TextButton(
                onPressed: () {
                  // TODO: Navigate to full news page
                },
                child: Text(
                  'See All',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    color: context.dashboardEcoTipText,
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(height: 16),

        if (_isLoadingNews)
          const SizedBox(
            height: 180,
            child: Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
              ),
            ),
          )
        else if (_climateNews.isEmpty)
          _buildNewsPlaceholder(context)
        else
          SizedBox(
            height: 260,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _climateNews.length.clamp(0, 5),
              itemBuilder: (context, index) {
                return ClimateNewsCard(article: _climateNews[index]);
              },
            ),
          ),
      ],
    );
  }

  Widget _buildNewsPlaceholder(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.trackCardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.trackCardBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.newspaper_rounded,
            size: 48,
            color: context.dashboardEcoTipText.withOpacity(0.5),
          ),
          const SizedBox(height: 12),
          Text(
            'Climate news coming soon',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.dashboardEcoTipText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Stay tuned for the latest environmental updates',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              color: context.dashboardEcoTipText.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
