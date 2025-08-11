import 'package:ecohealth/services/footprint_service.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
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
        
                // Impact Visualization Section
                Text(
                  'Impact Visualization',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: context.signUpTextHeader,
                  ),
                ),
                const SizedBox(height: 24),
        
                // Carbon Footprint Card
                Container(
                  width: double.infinity,
                  height: MediaQuery.of(context).size.height * 0.35,
                  padding: const EdgeInsets.symmetric(
                    vertical: 15,
                    horizontal: 24,
                  ),
                  decoration: BoxDecoration(
                    color: context.trackCardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.signUpTextHeader, width: 1),
                  ),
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
        
                      // Calculate total weekly carbon footprint and prepare chart data
                      double totalWeekly = 0.0;
                      List<double> dailyValues = [];
        
                      for (int i = 0; i < past7Days.length; i++) {
                        final currentDate = past7Days[i];
                        final dateString =
                            "${currentDate.year}-${currentDate.month.toString().padLeft(2, '0')}-${currentDate.day.toString().padLeft(2, '0')}";
        
                        double carbonFootprint = 0.0;
        
                        // Find matching log data if available
                        if (snapshot.hasData && snapshot.data != null) {
                          final weeklySummary = snapshot.data!;
                          try {
                            final matchingLog = weeklySummary.dailyLogsSorted
                                .firstWhere((log) => log.date == dateString);
                            carbonFootprint =
                                matchingLog.calculatedDailyCarbonFootprint;
                          } catch (e) {
                            // No matching log found, keep carbonFootprint as 0.0
                          }
                        }
        
                        dailyValues.add(carbonFootprint);
                        totalWeekly += carbonFootprint;
                      }
        
                      // Calculate percentage change (using dummy previous week data for now)
                      final previousWeekTotal =
                          280.0; // You can implement this based on your needs
                      final percentageChange =
                          totalWeekly > 0
                              ? ((totalWeekly - previousWeekTotal) /
                                  previousWeekTotal *
                                  100)
                              : -100.0; // If current week is 0 and previous had data, it's -100%
                      final isPositive = percentageChange >= 0;
        
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                          const SizedBox(height: 12),
                          Text(
                            '${totalWeekly.toStringAsFixed(1)} kg CO2e',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: context.signUpTextHeader,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                'Past 7 Days ',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 16,
                                  color: context.dashboardEcoTipText,
                                ),
                              ),
                              Text(
                                '${isPositive ? '+' : ''}${percentageChange.toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      isPositive
                                          ? Colors.red
                                          : context.postLikedColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 32),
        
                          // Bar Chart with past 7 days data
                          Expanded(
                            child: BarChart(
                              BarChartData(
                                alignment: BarChartAlignment.spaceAround,
                                maxY:
                                    dailyValues.isEmpty
                                        ? 50
                                        : (dailyValues.reduce(
                                                  (a, b) => a > b ? a : b,
                                                ) +
                                                10)
                                            .clamp(50.0, double.infinity),
                                minY: 0,
                                gridData: const FlGridData(show: false),
                                titlesData: FlTitlesData(
                                  show: true,
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 30,
                                      getTitlesWidget: (value, meta) {
                                        if (value.toInt() >= 0 &&
                                            value.toInt() < past7Days.length) {
                                          final date = past7Days[value.toInt()];
                                          final dayName = _getDayName(
                                            date.weekday,
                                          );
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              top: 8.0,
                                            ),
                                            child: Text(
                                              dayName,
                                              style: TextStyle(
                                                fontFamily: 'Lexend',
                                                fontSize: 12,
                                                color: context.challengeCardText,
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
                                barGroups:
                                    dailyValues.asMap().entries.map((entry) {
                                      return _buildBarGroup(
                                        context,
                                        entry.key,
                                        entry.value,
                                      );
                                    }).toList(),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                      ],
            ),
          ),
        ),
      ),
    );
  }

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

  BarChartGroupData _buildBarGroup(BuildContext context, int x, double value) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: value,
          color: context.trackPageGraphColor,
          // color: context.signUpTextHeader,
          width: 24,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(4),
          ),
        ),
      ],
    );
  }
}
