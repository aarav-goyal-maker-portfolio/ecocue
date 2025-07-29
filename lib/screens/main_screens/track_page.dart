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
                height:
                    MediaQuery.of(context).size.height *
                    0.35, // Fixed height instead of Expanded
                padding: const EdgeInsets.symmetric(
                  vertical: 15,
                  horizontal: 24,
                ),
                decoration: BoxDecoration(
                  color: context.trackCardBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.signUpTextHeader, width: 1),
                ),
                child: Column(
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
                      '250 kg CO2e',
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
                          'This Month ',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 16,
                            color: context.dashboardEcoTipText,
                          ),
                        ),
                        Text(
                          '-15%',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.postLikedColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Bar Chart
                    Expanded(
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: 300,
                          minY: 0,
                          gridData: const FlGridData(show: false),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 30,
                                getTitlesWidget: (value, meta) {
                                  final months = [
                                    'Jan',
                                    'Feb',
                                    'Mar',
                                    'Apr',
                                    'May',
                                    'Jun',
                                  ];
                                  if (value.toInt() >= 0 &&
                                      value.toInt() < months.length) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: Text(
                                        months[value.toInt()],
                                        style: TextStyle(
                                          fontFamily: 'Lexend',
                                          fontSize: 14,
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
                          barGroups: [
                            _buildBarGroup(context, 0, 220),
                            _buildBarGroup(context, 1, 280),
                            _buildBarGroup(context, 2, 260),
                            _buildBarGroup(context, 3, 240),
                            _buildBarGroup(context, 4, 270),
                            _buildBarGroup(context, 5, 250),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
