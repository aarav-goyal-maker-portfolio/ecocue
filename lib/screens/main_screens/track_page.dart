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
      body: SafeArea(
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

                    if (snapshot.hasError ||
                        !snapshot.hasData ||
                        snapshot.data == null) {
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
                            '0.0 kg CO2e',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: context.signUpTextHeader,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No data available yet',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 16,
                              color: context.dashboardEcoTipText,
                            ),
                          ),
                          const SizedBox(height: 32),
                          Expanded(
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.eco,
                                    size: 48,
                                    color: context.dashboardEcoTipText
                                        .withOpacity(0.3),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Start logging your daily activities\nto see your carbon footprint',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Lexend',
                                      fontSize: 14,
                                      color: context.dashboardEcoTipText
                                          .withOpacity(0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    final weeklySummary = snapshot.data!;
                    final past7Days =
                        weeklySummary.dailyLogsSorted.take(7).toList();

                    // Handle case where there are no daily logs
                    if (past7Days.isEmpty) {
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
                            '0.0 kg CO2e',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: context.signUpTextHeader,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No logs this week',
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 16,
                              color: context.dashboardEcoTipText,
                            ),
                          ),
                          const SizedBox(height: 32),
                          Expanded(
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.eco,
                                    size: 48,
                                    color: context.dashboardEcoTipText
                                        .withOpacity(0.3),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Start logging your daily activities\nto see your carbon footprint',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Lexend',
                                      fontSize: 14,
                                      color: context.dashboardEcoTipText
                                          .withOpacity(0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                    final totalWeekly =
                        weeklySummary.totalWeeklyCarbonFootprint;

                    // Calculate percentage change (using dummy previous week data for now)
                    final previousWeekTotal =
                        280.0; // You can implement this based on your needs
                    final percentageChange =
                        ((totalWeekly - previousWeekTotal) /
                            previousWeekTotal *
                            100);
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
                                  past7Days.isEmpty
                                      ? 50
                                      : past7Days
                                              .map(
                                                (e) =>
                                                    e.calculatedDailyCarbonFootprint,
                                              )
                                              .reduce((a, b) => a > b ? a : b) +
                                          10,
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
                                        final date = DateTime.parse(
                                          past7Days[value.toInt()].date,
                                        );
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
                                  past7Days.asMap().entries.map((entry) {
                                    return _buildBarGroup(
                                      context,
                                      entry.key,
                                      entry
                                          .value
                                          .calculatedDailyCarbonFootprint,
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
