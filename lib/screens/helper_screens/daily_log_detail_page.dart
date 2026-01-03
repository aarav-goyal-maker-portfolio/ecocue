import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class DailyLogDetailPage extends StatelessWidget {
  final DailyLog log;

  const DailyLogDetailPage({super.key, required this.log});

  // Theme-aware accent color
  Color _accentColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
  }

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

  // V1 format helpers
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
    return mode.isNotEmpty ? mode[0].toUpperCase() + mode.substring(1).replaceAll('_', ' ') : mode;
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
    final isV2 = log.isV2Format;

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.communityPostContent),
          onPressed: () {
            HapticFeedback.lightImpact();
            context.pop();
          },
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
            // Date header with version badge
            Row(
              children: [
                Expanded(
                  child: Text(
                    _formatDate(log.date),
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      color: context.communityPostContent.withAlpha(150),
                    ),
                  ),
                ),
                if (isV2)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _accentColor(context).withAlpha(30),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Enhanced Log',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _accentColor(context),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 20),

            // Carbon footprint card
            _buildFootprintCard(context),

            const SizedBox(height: 24),

            // Show different sections based on version
            if (isV2)
              ..._buildV2Sections(context)
            else
              ..._buildV1Sections(context),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildV1Sections(BuildContext context) {
    return [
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
    ];
  }

  List<Widget> _buildV2Sections(BuildContext context) {
    final v2Data = log.dailyLogDataV2;
    if (v2Data == null) return _buildV1Sections(context);

    final sections = <Widget>[];

    // Trips Section
    if (v2Data.trips.isNotEmpty) {
      sections.addAll([
        _buildSectionHeader(context, 'Trips Today', Icons.directions_car_rounded),
        const SizedBox(height: 12),
        _buildInfoCard(context, [
          for (int i = 0; i < v2Data.trips.length; i++) ...[
            if (i > 0) Divider(color: context.trackCardBorder, height: 24),
            _buildTripRow(context, v2Data.trips[i], i + 1),
          ],
        ]),
        const SizedBox(height: 24),
      ]);
    }

    // Home Electricity Section
    sections.addAll([
      _buildSectionHeader(context, 'Home Electricity', Icons.bolt_rounded),
      const SizedBox(height: 12),
      _buildInfoCard(context, [
        _buildInfoRow(context, 'Usage Level', _formatLevel(v2Data.electricity.overallLevel)),
        if (v2Data.electricity.ac != null) ...[
          Divider(color: context.trackCardBorder, height: 24),
          _buildSubHeader(context, 'AC Usage'),
          _buildInfoRow(context, 'Hours', '${v2Data.electricity.ac!.hours} hrs'),
          _buildInfoRow(context, 'Size', '${v2Data.electricity.ac!.sizeTon} ton'),
          _buildInfoRow(context, 'SEER Rating', '${v2Data.electricity.ac!.seer}'),
        ],
        if (v2Data.electricity.appliances != null) ...[
          Divider(color: context.trackCardBorder, height: 24),
          _buildSubHeader(context, 'Appliance Cycles'),
          if (v2Data.electricity.appliances!.washCycles > 0)
            _buildInfoRow(context, 'Washing Machine', '${v2Data.electricity.appliances!.washCycles} cycles'),
          if (v2Data.electricity.appliances!.dishwasherCycles > 0)
            _buildInfoRow(context, 'Dishwasher', '${v2Data.electricity.appliances!.dishwasherCycles} cycles'),
          if (v2Data.electricity.appliances!.dryerHeatPump > 0)
            _buildInfoRow(context, 'Dryer (Heat Pump)', '${v2Data.electricity.appliances!.dryerHeatPump} cycles'),
          if (v2Data.electricity.appliances!.dryerVented > 0)
            _buildInfoRow(context, 'Dryer (Vented)', '${v2Data.electricity.appliances!.dryerVented} cycles'),
        ],
      ]),
      const SizedBox(height: 24),
    ]);

    // Home Fuels Section (if present)
    if (v2Data.homeFuels != null && v2Data.homeFuels!.isNotEmpty) {
      sections.addAll([
        _buildSectionHeader(context, 'Home Fuels', Icons.local_fire_department_rounded),
        const SizedBox(height: 12),
        _buildInfoCard(context, [
          for (final entry in v2Data.homeFuels!.entries)
            _buildInfoRow(context, _formatFuelType(entry.key), '${entry.value.amount} ${entry.value.unit}'),
        ]),
        const SizedBox(height: 24),
      ]);
    }

    // Meals Section
    sections.addAll([
      _buildSectionHeader(context, 'Meals', Icons.restaurant_rounded),
      const SizedBox(height: 12),
      _buildInfoCard(context, [
        _buildInfoRow(context, 'Meals Today', '${v2Data.meals.count}'),
        if (v2Data.meals.dietOverride != null)
          _buildInfoRow(context, 'Diet Today', _formatDiet(v2Data.meals.dietOverride!)),
      ]),
      const SizedBox(height: 24),
    ]);

    // Flights Section (if present)
    if (v2Data.flights.isNotEmpty) {
      sections.addAll([
        _buildSectionHeader(context, 'Flights', Icons.flight_rounded),
        const SizedBox(height: 12),
        _buildInfoCard(context, [
          for (int i = 0; i < v2Data.flights.length; i++) ...[
            if (i > 0) Divider(color: context.trackCardBorder, height: 24),
            _buildFlightRow(context, v2Data.flights[i], i + 1),
          ],
        ]),
        const SizedBox(height: 24),
      ]);
    }

    // Hotels Section (if present)
    if (v2Data.hotels.isNotEmpty) {
      sections.addAll([
        _buildSectionHeader(context, 'Hotel Stays', Icons.hotel_rounded),
        const SizedBox(height: 12),
        _buildInfoCard(context, [
          for (int i = 0; i < v2Data.hotels.length; i++) ...[
            if (i > 0) Divider(color: context.trackCardBorder, height: 24),
            _buildHotelRow(context, v2Data.hotels[i], i + 1),
          ],
        ]),
        const SizedBox(height: 24),
      ]);
    }

    // Water Section
    sections.addAll([
      _buildSectionHeader(context, 'Water Usage', Icons.water_drop_rounded),
      const SizedBox(height: 12),
      _buildInfoCard(context, [
        _buildInfoRow(context, 'Usage Level', _formatLevel(v2Data.water.level)),
      ]),
    ]);

    return sections;
  }

  Widget _buildTripRow(BuildContext context, TripData trip, int index) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Trip $index',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _accentColor(context),
          ),
        ),
        const SizedBox(height: 8),
        _buildInfoRow(context, 'Mode', _formatTransportMode(trip.mode)),
        _buildInfoRow(context, 'Distance', '${trip.distanceKm.toStringAsFixed(1)} km'),
        if (trip.occupancy != null && trip.occupancy! > 1)
          _buildInfoRow(context, 'Occupancy', '${trip.occupancy} people'),
      ],
    );
  }

  Widget _buildFlightRow(BuildContext context, FlightData flight, int index) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Flight $index',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _accentColor(context),
          ),
        ),
        const SizedBox(height: 8),
        _buildInfoRow(context, 'Type', _formatFlightType(flight.flightType)),
        _buildInfoRow(context, 'Class', _formatCabinClass(flight.cabinClass)),
        if (flight.count > 1)
          _buildInfoRow(context, 'Flights', '${flight.count}'),
      ],
    );
  }

  Widget _buildHotelRow(BuildContext context, HotelData hotel, int index) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Stay $index',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _accentColor(context),
          ),
        ),
        const SizedBox(height: 8),
        _buildInfoRow(context, 'Nights', '${hotel.nights}'),
        _buildInfoRow(context, 'Country', hotel.country),
        if (hotel.peopleInRoom > 1)
          _buildInfoRow(context, 'People in Room', '${hotel.peopleInRoom}'),
      ],
    );
  }

  String _formatLevel(String level) {
    switch (level.toLowerCase()) {
      case 'low':
        return 'Low';
      case 'typical':
        return 'Typical';
      case 'high':
        return 'High';
      default:
        return level;
    }
  }

  String _formatFuelType(String fuelType) {
    return fuelType
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() + w.substring(1) : w)
        .join(' ');
  }

  String _formatDiet(String diet) {
    switch (diet.toLowerCase()) {
      case 'vegan':
        return 'Vegan';
      case 'vegetarian':
        return 'Vegetarian';
      case 'pescatarian':
        return 'Pescatarian';
      case 'low_meat':
        return 'Low Meat';
      case 'medium_meat':
        return 'Medium Meat';
      case 'high_meat':
        return 'High Meat';
      default:
        return diet;
    }
  }

  String _formatFlightType(String type) {
    switch (type.toLowerCase()) {
      case 'short':
        return 'Short Haul';
      case 'medium':
        return 'Medium Haul';
      case 'long':
        return 'Long Haul';
      default:
        return type;
    }
  }

  String _formatCabinClass(String cabinClass) {
    switch (cabinClass.toLowerCase()) {
      case 'economy':
        return 'Economy';
      case 'premium':
        return 'Premium Economy';
      case 'business':
        return 'Business';
      case 'first':
        return 'First Class';
      default:
        return cabinClass;
    }
  }

  Widget _buildSubHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: context.communityPostContent.withAlpha(180),
        ),
      ),
    );
  }

  Widget _buildFootprintCard(BuildContext context) {
    final breakdown = log.carbonBreakdown;
    final isV2 = log.isV2Format;
    final accent = _accentColor(context);

    // Build breakdown items based on version
    final breakdownItems = <_BreakdownDisplayItem>[];

    if (isV2) {
      // V2 - show all 8 categories
      if (breakdown.transport > 0) {
        breakdownItems.add(_BreakdownDisplayItem('Transport', breakdown.transport, Icons.directions_car_rounded, const Color(0xFF2196F3)));
      }
      if (breakdown.electricity > 0) {
        breakdownItems.add(_BreakdownDisplayItem('Electricity', breakdown.electricity, Icons.bolt_rounded, const Color(0xFFFF9800)));
      }
      if (breakdown.homeFuels > 0) {
        breakdownItems.add(_BreakdownDisplayItem('Home Fuels', breakdown.homeFuels, Icons.local_fire_department_rounded, const Color(0xFFE91E63)));
      }
      if (breakdown.food > 0) {
        breakdownItems.add(_BreakdownDisplayItem('Food', breakdown.food, Icons.restaurant_rounded, const Color(0xFF4CAF50)));
      }
      if (breakdown.flights > 0) {
        breakdownItems.add(_BreakdownDisplayItem('Flights', breakdown.flights, Icons.flight_rounded, const Color(0xFF9C27B0)));
      }
      if (breakdown.hotels > 0) {
        breakdownItems.add(_BreakdownDisplayItem('Hotels', breakdown.hotels, Icons.hotel_rounded, const Color(0xFF00BCD4)));
      }
      if (breakdown.water > 0) {
        breakdownItems.add(_BreakdownDisplayItem('Water', breakdown.water, Icons.water_drop_rounded, const Color(0xFF03A9F4)));
      }
      if (breakdown.lifestyle > 0) {
        breakdownItems.add(_BreakdownDisplayItem('Lifestyle', breakdown.lifestyle, Icons.devices_rounded, const Color(0xFF795548)));
      }
    } else {
      // V1 - show legacy categories
      breakdownItems.add(_BreakdownDisplayItem('Transport', breakdown.transport, Icons.directions_car_rounded, const Color(0xFF2196F3)));
      breakdownItems.add(_BreakdownDisplayItem('Diet', breakdown.diet, Icons.restaurant_rounded, const Color(0xFF4CAF50)));
      breakdownItems.add(_BreakdownDisplayItem('Energy', breakdown.electricity, Icons.bolt_rounded, const Color(0xFFFF9800)));
      breakdownItems.add(_BreakdownDisplayItem('Lifestyle', breakdown.lifestyle, Icons.home_rounded, const Color(0xFF795548)));
    }

    // Sort by value descending
    breakdownItems.sort((a, b) => b.value.compareTo(a.value));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent, accent.withAlpha(180)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: accent.withAlpha(60),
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
          // Breakdown grid
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: breakdownItems.map((item) => _buildBreakdownChip(item)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownChip(_BreakdownDisplayItem item) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(30),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            item.icon,
            size: 16,
            color: Colors.white,
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                item.value.toStringAsFixed(1),
                style: const TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              Text(
                item.label,
                style: const TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 10,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, IconData icon) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _accentColor(context).withAlpha(30),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 20,
            color: _accentColor(context),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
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

class _BreakdownDisplayItem {
  final String label;
  final double value;
  final IconData icon;
  final Color color;

  _BreakdownDisplayItem(this.label, this.value, this.icon, this.color);
}
