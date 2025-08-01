import 'package:ecohealth/services/steps_service2.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:go_router/go_router.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Daily Carbon Footprint Section
              _buildCarbonFootprintSection(context),
              const SizedBox(height: 30),

              // Chart Section
              _buildChartSection(context),
              const SizedBox(height: 30),

              // Health Summary Section
              _buildHealthSummarySection(context),
              const SizedBox(height: 30),

              // Eco Tips Section
              _buildEcoTipsSection(context),
              const SizedBox(height: 30),

              // Quick Access Section
              _buildQuickAccessSection(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCarbonFootprintSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Daily Carbon\nFootprint',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.signUpTextHeader,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            Spacer(),
            Text(
              '6.5 kg CO2e / 10 kg CO2e',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.signUpTextHeader,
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
            color: context.dashboardProgressBarBg,
          ),
          child: Stack(
            children: [
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: 0.65, // This can be made dynamic later
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: context.dashboardProgressBarFg,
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
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: SizedBox(
          width:
              MediaQuery.of(context).size.width *
              2, // Make it wider for scrolling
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
                      const months = [
                        'Jan',
                        'Feb',
                        'Mar',
                        'Apr',
                        'May',
                        'Jun',
                        'Jul',
                        'Aug',
                        'Sep',
                        'Oct',
                        'Nov',
                        'Dec',
                      ];
                      if (value.toInt() >= 0 && value.toInt() < months.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            months[value.toInt()],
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
                  spots: const [
                    FlSpot(0, 3),
                    FlSpot(1, 1),
                    FlSpot(2, 2.5),
                    FlSpot(3, 1.5),
                    FlSpot(4, 4),
                    FlSpot(5, 3.5),
                    FlSpot(6, 2.8),
                    FlSpot(7, 3.2),
                    FlSpot(8, 2.1),
                    FlSpot(9, 3.8),
                    FlSpot(10, 2.9),
                    FlSpot(11, 3.1),
                  ],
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
              maxX: 11,
              minY: 0,
              maxY: 5,
            ),
          ),
        ),
      ),
    );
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
            Expanded(child: _buildHealthCard(context, 'Hydration', '1.8L')),
          ],
        ),
      ],
    );
  }

  Widget _buildHealthCard(BuildContext context, String title, String value) {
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
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Lexend',
              color: context.signUpTextHeader,
              fontSize: 32,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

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
        Container(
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
                      'Tip 1',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        color: context.dashboardEcoTipText,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Reduce Meat Consumption',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        color: context.signUpTextHeader,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Opt for plant-based meals to significantly lower your carbon footprint.',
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
              const SizedBox(width: 16),
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: context.dashboardEcoTipIconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.restaurant,
                  color: Colors.white,
                  size: 0,
                ),
              ),
            ],
          ),
        ),
      ],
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
              onTap: () {
                context.push('/daily-log');
              },
              child: _buildQuickAccessButton(context, 'Challenges')),
            const SizedBox(width: 16),
            _buildQuickAccessButton(context, 'Daily Log'),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickAccessButton(BuildContext context, String title) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(
        color: context.dashboardQuickAccessButton,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Center(
        child: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Lexend',
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
