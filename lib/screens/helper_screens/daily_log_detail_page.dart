import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class DailyLogDetailPage extends StatelessWidget {
  final DailyLog log;

  const DailyLogDetailPage({super.key, required this.log});

  String _formatDate(String dateString) {
    try {
      final parts = dateString.split('-');
      final date = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
      return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  String _formatDistance(String distance) {
    switch (distance) {
      case 'less_than_5km':
        return 'Less than 5 km';
      case '5_to_15km':
        return '5-15 km';
      case '16_to_30km':
        return '16-30 km';
      case 'more_than_30km':
        return 'More than 30 km';
      default:
        return distance;
    }
  }

  String _formatTransportMode(String mode) {
    return mode.isNotEmpty ? mode[0].toUpperCase() + mode.substring(1) : mode;
  }

  String _formatAcUsage(String acHours) {
    switch (acHours) {
      case '0':
        return '0 hours';
      case 'less_than_2':
        return '1-2 hours';
      case '2_to_4':
        return '2-4 hours';
      case '4_plus':
        return 'More than 4 hours';
      default:
        return acHours;
    }
  }

  String _formatAppliances(List<String> appliances) {
    if (appliances.isEmpty || appliances.contains('none')) {
      return 'None';
    }
    return appliances.map((a) {
      switch (a) {
        case 'geyser':
          return 'Geyser';
        case 'microwave':
          return 'Microwave';
        case 'washing_machine':
          return 'Washing Machine';
        case 'iron':
          return 'Iron';
        default:
          return a;
      }
    }).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.communityPostContent),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Log Details',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: context.communityPostContent,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date header
            Text(
              _formatDate(log.date),
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 16,
                color: context.communityPostContent.withAlpha(150),
              ),
            ),

            const SizedBox(height: 20),

            // Carbon footprint card
            _buildFootprintCard(context),

            const SizedBox(height: 24),

            // Travel & Transport Section
            _buildSectionHeader(context, 'Travel & Transport', Icons.directions_car_rounded),
            const SizedBox(height: 12),
            _buildInfoCard(context, [
              _buildInfoRow(context, 'Distance Traveled', _formatDistance(log.dailyLogData.transport.totalDistance)),
              _buildInfoRow(context, 'Transport Mode', _formatTransportMode(log.dailyLogData.transport.primaryMode)),
            ]),

            const SizedBox(height: 24),

            // Meals & Food Section
            _buildSectionHeader(context, 'Meals & Food', Icons.restaurant_rounded),
            const SizedBox(height: 12),
            _buildInfoCard(context, [
              _buildInfoRow(context, 'Total Meals', '${log.dailyLogData.diet.mealsToday}'),
              _buildInfoRow(context, 'Meals with Meat', '${log.dailyLogData.diet.meatMeals}'),
              _buildInfoRow(context, 'Ate Outside/Ordered', log.dailyLogData.diet.ateOutside ? 'Yes' : 'No'),
            ]),

            const SizedBox(height: 24),

            // Energy & Appliances Section
            _buildSectionHeader(context, 'Energy & Appliances', Icons.bolt_rounded),
            const SizedBox(height: 12),
            _buildInfoCard(context, [
              _buildInfoRow(context, 'AC Usage', _formatAcUsage(log.dailyLogData.electricity.acHours)),
              _buildInfoRow(context, 'High-Power Appliances', _formatAppliances(log.dailyLogData.electricity.appliances)),
            ]),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildFootprintCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4CAF50), Color(0xFF81C784)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4CAF50).withAlpha(60),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Carbon Footprint',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                log.calculatedDailyCarbonFootprint.toStringAsFixed(1),
                style: const TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 52,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text(
                  ' kg CO₂',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 18,
                    color: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Breakdown
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildBreakdownItem('Transport', log.carbonBreakdown.transport),
              _buildBreakdownItem('Diet', log.carbonBreakdown.diet),
              _buildBreakdownItem('Energy', log.carbonBreakdown.electricity),
              _buildBreakdownItem('Lifestyle', log.carbonBreakdown.lifestyle),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownItem(String label, double value) {
    return Column(
      children: [
        Text(
          value.toStringAsFixed(1),
          style: const TextStyle(
            fontFamily: 'Lexend',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Lexend',
            fontSize: 11,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, IconData icon) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFF4CAF50).withAlpha(30),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 20,
            color: const Color(0xFF4CAF50),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: context.communityPostContent,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(BuildContext context, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.trackCardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.trackCardBorder),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.communityPostContent.withAlpha(150),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.communityPostContent,
            ),
          ),
        ],
      ),
    );
  }
}
