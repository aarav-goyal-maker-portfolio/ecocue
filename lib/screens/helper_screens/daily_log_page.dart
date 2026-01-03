import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CarbonFootprintData {
  static const String _carbonFootprintKey = 'daily_carbon_footprint';
  static const String _breakdownKey = 'daily_breakdown';
  static const String _lastStoredDateKey = 'last_stored_date';

  static double? _carbonFootprint;
  static Map<String, double>? _breakdown;

  static String _getCurrentDateLocal() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  static Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final currentDate = _getCurrentDateLocal();
    final lastStoredDate = prefs.getString(_lastStoredDateKey) ?? '';

    if (lastStoredDate != currentDate) {
      _carbonFootprint = 0.0;
      _breakdown = <String, double>{};
      await prefs.remove(_carbonFootprintKey);
      await prefs.remove(_breakdownKey);
      await prefs.setString(_lastStoredDateKey, currentDate);
      return;
    }

    _carbonFootprint = prefs.getDouble(_carbonFootprintKey) ?? 0.0;
    final breakdownJson = prefs.getString(_breakdownKey);
    if (breakdownJson != null && breakdownJson.isNotEmpty) {
      try {
        final decodedMap = json.decode(breakdownJson) as Map;
        _breakdown = decodedMap.map(
          (key, value) => MapEntry(key.toString(), (value as num).toDouble()),
        );
      } catch (e) {
        _breakdown = <String, double>{};
      }
    } else {
      _breakdown = <String, double>{};
    }
  }

  static Future<void> clearDataOnSignOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_carbonFootprintKey);
    await prefs.remove(_breakdownKey);
    await prefs.remove(_lastStoredDateKey);
    _carbonFootprint = null;
    _breakdown = null;
  }

  static Future<void> updateData(
    double footprint,
    Map<String, double> breakdownData,
  ) async {
    _carbonFootprint = footprint;
    _breakdown = breakdownData;

    final prefs = await SharedPreferences.getInstance();
    final currentDate = _getCurrentDateLocal();

    await prefs.setDouble(_carbonFootprintKey, footprint);
    await prefs.setString(_breakdownKey, json.encode(breakdownData));
    await prefs.setString(_lastStoredDateKey, currentDate);
  }

  static Future<double> getCurrentCarbonFootprint() async {
    await _loadData();
    return _carbonFootprint ?? 0.0;
  }

  static Future<Map<String, double>> getCurrentBreakdown() async {
    await _loadData();
    return _breakdown ?? <String, double>{};
  }

  static double? get carbonFootprint => _carbonFootprint;
  static Map<String, double>? get breakdown => _breakdown;
}

class DailyLogPage extends StatefulWidget {
  final int? steps;

  const DailyLogPage({super.key, required this.steps});

  @override
  State<DailyLogPage> createState() => _DailyLogPageState();
}

class _DailyLogPageState extends State<DailyLogPage> {
  // State
  bool isLoading = false;
  bool _isCheckingSubmission = true;
  bool _hasSubmittedToday = false;
  DailyLog? _todayLog;
  Map<String, dynamic>? _userProfile;

  // D1: Trips
  List<Map<String, dynamic>> trips = [];

  // D2: Electricity
  String electricityLevel = 'typical';
  bool showElectricityDetails = false;
  int acHours = 0;
  int acSizeTon = 2;
  int acSeer = 16;
  int washCycles = 0;
  int dishwasherCycles = 0;
  int dryerHeatPumpCycles = 0;
  int dryerVentedCycles = 0;

  // D3: Home fuels
  bool hasHomeFuels = false;
  Map<String, Map<String, dynamic>> homeFuels = {};

  // D4: Meals
  int mealsToday = 3;
  bool dietDifferentToday = false;
  String? dietOverride;

  // D5: Flights
  List<Map<String, dynamic>> flights = [];

  // D6: Hotels
  List<Map<String, dynamic>> hotels = [];

  // D7: Water
  String waterLevel = 'typical';

  // Transport modes
  final List<Map<String, dynamic>> transportModes = [
    {'value': 'car', 'label': 'Car', 'icon': Icons.directions_car_rounded},
    {'value': 'taxi', 'label': 'Taxi', 'icon': Icons.local_taxi_rounded},
    {'value': 'bus', 'label': 'Bus', 'icon': Icons.directions_bus_rounded},
    {'value': 'metro', 'label': 'Metro', 'icon': Icons.subway_rounded},
    {'value': 'train', 'label': 'Train', 'icon': Icons.train_rounded},
    {'value': 'tram', 'label': 'Tram', 'icon': Icons.tram_rounded},
    {'value': 'e_bike', 'label': 'E-Bike', 'icon': Icons.electric_bike_rounded},
    {'value': 'e_scooter', 'label': 'E-Scooter', 'icon': Icons.electric_scooter_rounded},
    {'value': 'bike', 'label': 'Bicycle', 'icon': Icons.pedal_bike_rounded},
    {'value': 'walk', 'label': 'Walk', 'icon': Icons.directions_walk_rounded},
  ];

  final List<Map<String, dynamic>> flightTypes = [
    {'value': 'short', 'label': 'Short (1-3 hrs)'},
    {'value': 'medium', 'label': 'Medium (4-7 hrs)'},
    {'value': 'long', 'label': 'Long (8+ hrs)'},
  ];

  final List<Map<String, dynamic>> cabinClasses = [
    {'value': 'economy', 'label': 'Economy'},
    {'value': 'premium_economy', 'label': 'Premium Economy'},
    {'value': 'business', 'label': 'Business'},
    {'value': 'first', 'label': 'First'},
  ];

  final List<Map<String, dynamic>> dietOptions = [
    {'value': 'vegan', 'label': 'Vegan'},
    {'value': 'vegetarian', 'label': 'Vegetarian'},
    {'value': 'pescetarian', 'label': 'Pescetarian'},
    {'value': 'low_meat', 'label': 'Low Meat'},
    {'value': 'high_meat', 'label': 'High Meat'},
  ];

  Color get accentColor {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
  }

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await Future.wait([
      _checkTodaySubmission(),
      _fetchUserProfile(),
    ]);
  }

  String _getCurrentDateString() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  Future<void> _checkTodaySubmission() async {
    try {
      final today = _getCurrentDateString();
      final log = await WeeklySummaryService.getDailyLog(today);
      if (mounted) {
        setState(() {
          _hasSubmittedToday = log != null;
          _todayLog = log;
          _isCheckingSubmission = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCheckingSubmission = false;
        });
      }
    }
  }

  Future<void> _fetchUserProfile() async {
    try {
      final token = await TokenManager.getValidAccessToken();
      if (token == null) return;

      final response = await http.get(
        Uri.parse('https://bckn.bytespheredigital.com/api/onboarding/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            _userProfile = data;
            // Check if user has home fuels enabled
            hasHomeFuels = data['homeFuels']?['enabled'] == true;
            // Set default diet from profile
            if (data['diet']?['category'] != null) {
              dietOverride = data['diet']['category'];
            }
            // Set default meals from profile
            if (data['diet']?['mealsPerDay'] != null) {
              mealsToday = data['diet']['mealsPerDay'];
            }
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching user profile: $e');
    }
  }

  String _formatDateForTitle(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.communityPostContent),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Daily Log - ${_formatDateForTitle(now)}',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: context.communityPostContent,
          ),
        ),
      ),
      body: _isCheckingSubmission
          ? const Center(child: CircularProgressIndicator())
          : _hasSubmittedToday
              ? _buildSubmittedState()
              : _buildLogForm(isDark),
    );
  }

  Widget _buildSubmittedState() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [accentColor, accentColor.withOpacity(0.7)],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: accentColor.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 40),
          ),
          const SizedBox(height: 20),
          Text(
            "Today's log submitted!",
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: context.communityPostContent,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Check back tomorrow to log your next day',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 15,
              color: context.communityPostContent.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 24),
          if (_todayLog != null) _buildTodayFootprintCard(),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: () => context.push('/daily-log-history'),
              icon: const Icon(Icons.history_rounded, size: 22),
              label: const Text(
                'View Previous Logs',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.communityPostContent,
                foregroundColor: context.dashboardBackground,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildTodayFootprintCard() {
    final log = _todayLog!;
    final total = log.calculatedDailyCarbonFootprint;
    final breakdown = log.carbonBreakdown;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.trackCardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.trackCardBorder),
      ),
      child: Column(
        children: [
          Text(
            "Today's Carbon Footprint",
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.communityPostContent.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                total.toStringAsFixed(1),
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 44,
                  fontWeight: FontWeight.bold,
                  color: context.communityPostContent,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  ' kg CO\u2082',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    color: context.communityPostContent.withOpacity(0.7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildBreakdownRow('Transport', breakdown.transport, total, Icons.directions_car_rounded, accentColor),
          _buildBreakdownRow('Food', breakdown.food > 0 ? breakdown.food : breakdown.diet, total, Icons.restaurant_rounded, Colors.orange),
          _buildBreakdownRow('Electricity', breakdown.electricity, total, Icons.bolt_rounded, Colors.blue),
          if (breakdown.flights > 0) _buildBreakdownRow('Flights', breakdown.flights, total, Icons.flight_rounded, Colors.purple),
          if (breakdown.hotels > 0) _buildBreakdownRow('Hotels', breakdown.hotels, total, Icons.hotel_rounded, Colors.teal),
          if (breakdown.water > 0) _buildBreakdownRow('Water', breakdown.water, total, Icons.water_drop_rounded, Colors.cyan),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow(String label, double value, double total, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 13,
                color: context.communityPostContent.withOpacity(0.8),
              ),
            ),
          ),
          Text(
            '${value.toStringAsFixed(1)} kg',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogForm(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // D1: Trips
          _buildSectionHeader('Trips Today', Icons.directions_rounded),
          const SizedBox(height: 12),
          _buildTripsSection(isDark),

          const SizedBox(height: 28),

          // D2: Electricity
          _buildSectionHeader('Home Electricity', Icons.bolt_rounded),
          const SizedBox(height: 12),
          _buildElectricitySection(isDark),

          // D3: Home Fuels (conditional)
          if (hasHomeFuels) ...[
            const SizedBox(height: 28),
            _buildSectionHeader('Home Fuels', Icons.local_fire_department_rounded),
            const SizedBox(height: 12),
            _buildHomeFuelsSection(isDark),
          ],

          const SizedBox(height: 28),

          // D4: Meals
          _buildSectionHeader('Meals', Icons.restaurant_rounded),
          const SizedBox(height: 12),
          _buildMealsSection(isDark),

          const SizedBox(height: 28),

          // D5: Flights
          _buildSectionHeader('Flights', Icons.flight_rounded, optional: true),
          const SizedBox(height: 12),
          _buildFlightsSection(isDark),

          const SizedBox(height: 28),

          // D6: Hotels
          _buildSectionHeader('Hotel Stays', Icons.hotel_rounded, optional: true),
          const SizedBox(height: 12),
          _buildHotelsSection(isDark),

          const SizedBox(height: 28),

          // D7: Water
          _buildSectionHeader('Water Usage', Icons.water_drop_rounded),
          const SizedBox(height: 12),
          _buildWaterSection(isDark),

          const SizedBox(height: 40),

          // Submit Button
          _buildSubmitButton(isDark),

          const SizedBox(height: 24),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildSectionHeader(String title, IconData icon, {bool optional = false}) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: accentColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: accentColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: context.communityPostContent,
            ),
          ),
        ),
        if (optional)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: context.communityPostContent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Optional',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 11,
                color: context.communityPostContent.withOpacity(0.6),
              ),
            ),
          ),
      ],
    );
  }

  // D1: Trips Section
  Widget _buildTripsSection(bool isDark) {
    return Column(
      children: [
        ...trips.asMap().entries.map((entry) => _buildTripCard(entry.key, entry.value, isDark)),
        const SizedBox(height: 12),
        _buildAddButton('Add Trip', () {
          HapticFeedback.lightImpact();
          setState(() {
            trips.add({'mode': '', 'distance_km': 0.0, 'occupancy': 1});
          });
        }, isDark),
      ],
    );
  }

  Widget _buildTripCard(int index, Map<String, dynamic> trip, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Trip ${index + 1}',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.communityPostContent,
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, size: 20, color: Colors.red.withOpacity(0.7)),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  setState(() => trips.removeAt(index));
                },
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Transport mode chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: transportModes.map((mode) {
              final isSelected = trip['mode'] == mode['value'];
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => trips[index]['mode'] = mode['value']);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? accentColor.withOpacity(0.15) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? accentColor : context.communityPostContent.withOpacity(0.2),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(mode['icon'] as IconData, size: 16, color: isSelected ? accentColor : context.communityPostContent.withOpacity(0.7)),
                      const SizedBox(width: 6),
                      Text(
                        mode['label'] as String,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 13,
                          color: isSelected ? accentColor : context.communityPostContent.withOpacity(0.8),
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          // Distance input
          Row(
            children: [
              Expanded(
                child: TextField(
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(fontFamily: 'Lexend', color: context.communityPostContent),
                  decoration: InputDecoration(
                    labelText: 'Distance (km)',
                    labelStyle: TextStyle(fontFamily: 'Lexend', fontSize: 14, color: context.communityPostContent.withOpacity(0.6)),
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.1),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  onChanged: (value) {
                    setState(() => trips[index]['distance_km'] = double.tryParse(value) ?? 0.0);
                  },
                ),
              ),
              // Show occupancy for car/taxi
              if (trip['mode'] == 'car' || trip['mode'] == 'taxi') ...[
                const SizedBox(width: 12),
                SizedBox(
                  width: 80,
                  child: TextField(
                    keyboardType: TextInputType.number,
                    style: TextStyle(fontFamily: 'Lexend', color: context.communityPostContent),
                    decoration: InputDecoration(
                      labelText: 'People',
                      labelStyle: TextStyle(fontFamily: 'Lexend', fontSize: 14, color: context.communityPostContent.withOpacity(0.6)),
                      filled: true,
                      fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.1),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    onChanged: (value) {
                      setState(() => trips[index]['occupancy'] = int.tryParse(value) ?? 1);
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // D2: Electricity Section
  Widget _buildElectricitySection(bool isDark) {
    return Column(
      children: [
        _buildLevelSelector(
          'Overall usage today',
          electricityLevel,
          (value) => setState(() => electricityLevel = value),
          isDark,
        ),
        const SizedBox(height: 12),
        // Collapsible details
        GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => showElectricityDetails = !showElectricityDetails);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Add details (AC, appliances)',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    color: context.communityPostContent.withOpacity(0.7),
                  ),
                ),
                Icon(
                  showElectricityDetails ? Icons.expand_less : Icons.expand_more,
                  color: context.communityPostContent.withOpacity(0.5),
                ),
              ],
            ),
          ),
        ),
        if (showElectricityDetails) ...[
          const SizedBox(height: 16),
          _buildElectricityDetails(isDark),
        ],
      ],
    );
  }

  Widget _buildElectricityDetails(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.03) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('AC Usage', style: TextStyle(fontFamily: 'Lexend', fontSize: 14, fontWeight: FontWeight.w600, color: context.communityPostContent)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildStepper('Hours', acHours, 0, 24, (v) => setState(() => acHours = v), isDark)),
              const SizedBox(width: 12),
              Expanded(child: _buildStepper('Size (ton)', acSizeTon, 1, 5, (v) => setState(() => acSizeTon = v), isDark)),
              const SizedBox(width: 12),
              Expanded(child: _buildStepper('SEER', acSeer, 14, 22, (v) => setState(() => acSeer = v), isDark)),
            ],
          ),
          const SizedBox(height: 20),
          Text('Appliance Cycles', style: TextStyle(fontFamily: 'Lexend', fontSize: 14, fontWeight: FontWeight.w600, color: context.communityPostContent)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildStepper('Wash', washCycles, 0, 10, (v) => setState(() => washCycles = v), isDark)),
              const SizedBox(width: 12),
              Expanded(child: _buildStepper('Dishwasher', dishwasherCycles, 0, 10, (v) => setState(() => dishwasherCycles = v), isDark)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildStepper('Dryer (HP)', dryerHeatPumpCycles, 0, 10, (v) => setState(() => dryerHeatPumpCycles = v), isDark)),
              const SizedBox(width: 12),
              Expanded(child: _buildStepper('Dryer (Vent)', dryerVentedCycles, 0, 10, (v) => setState(() => dryerVentedCycles = v), isDark)),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms).slideY(begin: -0.1);
  }

  // D3: Home Fuels Section
  Widget _buildHomeFuelsSection(bool isDark) {
    final selectedFuels = _userProfile?['homeFuels']?['selectedFuels'] as List? ?? [];
    return Column(
      children: selectedFuels.map<Widget>((fuel) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _formatFuelName(fuel.toString()),
                  style: TextStyle(fontFamily: 'Lexend', fontSize: 14, color: context.communityPostContent),
                ),
              ),
              SizedBox(
                width: 100,
                child: TextField(
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(fontFamily: 'Lexend', fontSize: 14, color: context.communityPostContent),
                  decoration: InputDecoration(
                    hintText: 'Amount',
                    hintStyle: TextStyle(color: context.communityPostContent.withOpacity(0.4)),
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.1),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  onChanged: (value) {
                    setState(() {
                      homeFuels[fuel.toString()] = {'amount': double.tryParse(value) ?? 0, 'unit': _getFuelUnit(fuel.toString())};
                    });
                  },
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  String _formatFuelName(String fuel) {
    return fuel.split('_').map((w) => w[0].toUpperCase() + w.substring(1)).join(' ');
  }

  String _getFuelUnit(String fuel) {
    switch (fuel) {
      case 'natural_gas': return 'kwh';
      case 'lpg': return 'litres';
      case 'heating_oil': return 'litres';
      default: return 'kwh';
    }
  }

  // D4: Meals Section
  Widget _buildMealsSection(bool isDark) {
    return Column(
      children: [
        _buildStepper('Meals today', mealsToday, 0, 10, (v) => setState(() => mealsToday = v), isDark),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => dietDifferentToday = !dietDifferentToday);
          },
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: dietDifferentToday ? accentColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: dietDifferentToday ? accentColor : context.communityPostContent.withOpacity(0.3)),
                ),
                child: dietDifferentToday ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
              ),
              const SizedBox(width: 12),
              Text(
                'Diet different from usual today?',
                style: TextStyle(fontFamily: 'Lexend', fontSize: 14, color: context.communityPostContent),
              ),
            ],
          ),
        ),
        if (dietDifferentToday) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: dietOptions.map((diet) {
              final isSelected = dietOverride == diet['value'];
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => dietOverride = diet['value'] as String);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? accentColor.withOpacity(0.15) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isSelected ? accentColor : context.communityPostContent.withOpacity(0.2)),
                  ),
                  child: Text(
                    diet['label'] as String,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 13,
                      color: isSelected ? accentColor : context.communityPostContent.withOpacity(0.8),
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  // D5: Flights Section
  Widget _buildFlightsSection(bool isDark) {
    return Column(
      children: [
        ...flights.asMap().entries.map((entry) => _buildFlightCard(entry.key, entry.value, isDark)),
        _buildAddButton('Add Flight', () {
          HapticFeedback.lightImpact();
          setState(() {
            flights.add({'flightType': 'short', 'cabinClass': 'economy', 'count': 1});
          });
        }, isDark),
      ],
    );
  }

  Widget _buildFlightCard(int index, Map<String, dynamic> flight, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Flight ${index + 1}', style: TextStyle(fontFamily: 'Lexend', fontSize: 14, fontWeight: FontWeight.w600, color: context.communityPostContent)),
              IconButton(
                icon: Icon(Icons.close, size: 18, color: Colors.red.withOpacity(0.7)),
                onPressed: () => setState(() => flights.removeAt(index)),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: flight['flightType'] as String,
                  items: flightTypes.map((t) => DropdownMenuItem(value: t['value'] as String, child: Text(t['label'] as String, style: TextStyle(fontFamily: 'Lexend', fontSize: 13, color: context.communityPostContent)))).toList(),
                  onChanged: (v) => setState(() => flights[index]['flightType'] = v),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.1),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  dropdownColor: context.dashboardBackground,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: flight['cabinClass'] as String,
                  items: cabinClasses.map((c) => DropdownMenuItem(value: c['value'] as String, child: Text(c['label'] as String, style: TextStyle(fontFamily: 'Lexend', fontSize: 13, color: context.communityPostContent)))).toList(),
                  onChanged: (v) => setState(() => flights[index]['cabinClass'] = v),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.1),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  dropdownColor: context.dashboardBackground,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 60,
                child: _buildStepper('', flight['count'] as int, 1, 10, (v) => setState(() => flights[index]['count'] = v), isDark, compact: true),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // D6: Hotels Section
  Widget _buildHotelsSection(bool isDark) {
    return Column(
      children: [
        ...hotels.asMap().entries.map((entry) => _buildHotelCard(entry.key, entry.value, isDark)),
        _buildAddButton('Add Hotel Stay', () {
          HapticFeedback.lightImpact();
          setState(() {
            hotels.add({'nights': 1, 'country': _userProfile?['profile']?['country'] ?? 'United Kingdom', 'peopleInRoom': 1});
          });
        }, isDark),
      ],
    );
  }

  Widget _buildHotelCard(int index, Map<String, dynamic> hotel, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Hotel ${index + 1}', style: TextStyle(fontFamily: 'Lexend', fontSize: 14, fontWeight: FontWeight.w600, color: context.communityPostContent)),
              IconButton(
                icon: Icon(Icons.close, size: 18, color: Colors.red.withOpacity(0.7)),
                onPressed: () => setState(() => hotels.removeAt(index)),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildStepper('Nights', hotel['nights'] as int, 1, 30, (v) => setState(() => hotels[index]['nights'] = v), isDark)),
              const SizedBox(width: 12),
              Expanded(child: _buildStepper('People', hotel['peopleInRoom'] as int, 1, 10, (v) => setState(() => hotels[index]['peopleInRoom'] = v), isDark)),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: hotel['country'] as String,
            style: TextStyle(fontFamily: 'Lexend', fontSize: 14, color: context.communityPostContent),
            decoration: InputDecoration(
              labelText: 'Country',
              labelStyle: TextStyle(fontFamily: 'Lexend', fontSize: 13, color: context.communityPostContent.withOpacity(0.5)),
              filled: true,
              fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.1),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onChanged: (v) => setState(() => hotels[index]['country'] = v),
          ),
        ],
      ),
    );
  }

  // D7: Water Section
  Widget _buildWaterSection(bool isDark) {
    return _buildLevelSelector(
      'Water usage today',
      waterLevel,
      (value) => setState(() => waterLevel = value),
      isDark,
    );
  }

  // Shared Widgets
  Widget _buildLevelSelector(String label, String value, Function(String) onChanged, bool isDark) {
    final levels = ['low', 'typical', 'high'];
    final labels = ['Low', 'Typical', 'High'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontFamily: 'Lexend', fontSize: 14, color: context.communityPostContent.withOpacity(0.7))),
        const SizedBox(height: 10),
        Row(
          children: List.generate(3, (index) {
            final isSelected = value == levels[index];
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(levels[index]);
                },
                child: Container(
                  margin: EdgeInsets.only(right: index < 2 ? 10 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: isSelected ? accentColor.withOpacity(0.15) : isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? accentColor : isDark ? Colors.white.withOpacity(0.1) : Colors.grey.withOpacity(0.2),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      labels[index],
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 14,
                        color: isSelected ? accentColor : context.communityPostContent.withOpacity(0.8),
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildStepper(String label, int value, int min, int max, Function(int) onChanged, bool isDark, {bool compact = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          Text(label, style: TextStyle(fontFamily: 'Lexend', fontSize: 12, color: context.communityPostContent.withOpacity(0.6))),
          const SizedBox(height: 6),
        ],
        Container(
          padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 8, vertical: compact ? 4 : 6),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: value > min ? () { HapticFeedback.selectionClick(); onChanged(value - 1); } : null,
                child: Container(
                  width: compact ? 24 : 32,
                  height: compact ? 24 : 32,
                  decoration: BoxDecoration(
                    color: value > min ? accentColor.withOpacity(0.15) : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.remove, size: compact ? 16 : 18, color: value > min ? accentColor : context.communityPostContent.withOpacity(0.3)),
                ),
              ),
              Text(
                '$value',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: compact ? 14 : 16,
                  fontWeight: FontWeight.w600,
                  color: context.communityPostContent,
                ),
              ),
              GestureDetector(
                onTap: value < max ? () { HapticFeedback.selectionClick(); onChanged(value + 1); } : null,
                child: Container(
                  width: compact ? 24 : 32,
                  height: compact ? 24 : 32,
                  decoration: BoxDecoration(
                    color: value < max ? accentColor.withOpacity(0.15) : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.add, size: compact ? 16 : 18, color: value < max ? accentColor : context.communityPostContent.withOpacity(0.3)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAddButton(String label, VoidCallback onPressed, bool isDark) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accentColor.withOpacity(0.5), style: BorderStyle.solid),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, size: 20, color: accentColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: accentColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton(bool isDark) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isLoading ? null : _submitLog,
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: isDark ? Colors.black : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: isLoading
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Text(
                'Submit Daily Log',
                style: TextStyle(fontFamily: 'Lexend', fontSize: 16, fontWeight: FontWeight.w600),
              ),
      ),
    );
  }

  Future<void> _submitLog() async {
    setState(() => isLoading = true);

    try {
      final now = DateTime.now();
      final dateString = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      // Build v2 request body
      final requestBody = {
        "date": dateString,
        "trips": trips.where((t) => (t['mode'] as String).isNotEmpty && (t['distance_km'] as num) > 0).toList(),
        "electricity": {
          "overallLevel": electricityLevel,
          if (acHours > 0) "ac": {"hours": acHours, "sizeTon": acSizeTon, "seer": acSeer},
          if (washCycles > 0 || dishwasherCycles > 0 || dryerHeatPumpCycles > 0 || dryerVentedCycles > 0)
            "appliances": {
              "washCycles": washCycles,
              "dishwasherCycles": dishwasherCycles,
              "dryerHeatPump": dryerHeatPumpCycles,
              "dryerVented": dryerVentedCycles,
            },
        },
        if (hasHomeFuels && homeFuels.isNotEmpty) "homeFuels": homeFuels,
        "meals": {
          "count": mealsToday,
          if (dietDifferentToday && dietOverride != null) "dietOverride": dietOverride,
        },
        if (flights.isNotEmpty) "flights": flights,
        if (hotels.isNotEmpty) "hotels": hotels,
        "water": {"level": waterLevel},
      };

      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.post(
        Uri.parse('https://bckn.bytespheredigital.com/api/daily-logs/submit'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        final Map<String, double> breakdownData = {};
        if (responseData['breakdown'] is Map) {
          final breakdown = responseData['breakdown'] as Map;
          breakdown.forEach((key, value) {
            breakdownData[key.toString()] = (value as num).toDouble();
          });
        }

        await CarbonFootprintData.updateData(
          (responseData['carbonFootprint'] as num).toDouble(),
          breakdownData,
        );

        if (mounted && responseData['gamification'] != null) {
          context.read<EcoPointsProvider>().updateFromApiResponse(responseData);
        }

        WeeklySummaryService.clearCache();
        await _checkTodaySubmission();
      } else {
        throw Exception('Failed to submit log: ${response.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
  }
}
