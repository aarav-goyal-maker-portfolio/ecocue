import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_switch/flutter_switch.dart';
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

  static String _getCurrentDateIndia() {
    final now = DateTime.now().toUtc().add(Duration(hours: 5, minutes: 30));
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  static Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final currentDate = _getCurrentDateIndia();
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

    // Remove all related keys from persistent storage
    await prefs.remove(_carbonFootprintKey);
    await prefs.remove(_breakdownKey);
    await prefs.remove(_lastStoredDateKey);

    // Reset the static variables in memory to their initial state
    _carbonFootprint = null;
    _breakdown = null;

    debugPrint('Carbon footprint data cleared on sign-out.');
  }

  static Future<void> updateData(
    double footprint,
    Map<String, double> breakdownData,
  ) async {
    _carbonFootprint = footprint;
    _breakdown = breakdownData;

    final prefs = await SharedPreferences.getInstance();
    final currentDate = _getCurrentDateIndia();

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

  // Getters for immediate access
  static double? get carbonFootprint => _carbonFootprint;
  static Map<String, double>? get breakdown => _breakdown;
}

class DailyLogPage extends StatefulWidget {
  final int? steps; // 🔥 Pass steps from the previous screen here

  const DailyLogPage({super.key, required this.steps});

  @override
  State<DailyLogPage> createState() => _DailyLogPageState();
}

class _DailyLogPageState extends State<DailyLogPage> {
  String selectedDistance = '';
  String selectedTransportMode = '';
  final TextEditingController totalMealsController = TextEditingController();
  final TextEditingController mealsWithMeatController = TextEditingController();
  bool ateOutside = false;
  String selectedAcUsage = '';
  List<String> selectedAppliances = [];
  bool workedFromHome = false;
  String selectedScreenTime = '';
  bool placedOrders = false;
  bool segregatedWaste = false;
  bool isLoading = false;

  // New state for submission check
  bool _isCheckingSubmission = true;
  bool _hasSubmittedToday = false;
  DailyLog? _todayLog;

  @override
  void initState() {
    super.initState();
    _checkTodaySubmission();
  }

  String _getCurrentDateString() {
    final now = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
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

  String _formatDateForTitle(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  }

  // Distance options
  final List<String> distanceOptions = [
    'less_than_5km',
    '5_to_15km',
    '16_to_30km',
    'more_than_30km',
  ];

  final List<String> distanceLabels = [
    'Less than 5 km',
    '5-15 km',
    '16-30 km',
    'More than 30 km',
  ];

  // Transport modes - you can modify these
  final List<String> transportModes = [
    'car',
    'metro',
    'bus',
    'bike',
    'walk',
    'auto',
    'taxi',
  ];

  // AC usage options
  final List<String> acUsageOptions = [
    '0',
    'less_than_2',
    '2_to_4',
    '4_plus',
  ];

  final List<String> acUsageLabels = [
    '0 hours',
    '1-2 hours',
    '2-4 hours',
    'More than 4 hours',
  ];

  // Screen time options
  final List<String> screenTimeOptions = [
    'less_than_2_hours',
    '2_to_4_hours',
    '4_to_6_hours',
    'more_than_6_hours',
  ];

  final List<String> screenTimeLabels = [
    'Less than 2 hours',
    '2-4 hours',
    '4-6 hours',
    'More than 6 hours',
  ];

  // Appliances
  final List<String> appliances = [
    'geyser',
    'microwave',
    'washing_machine',
    'iron',
    'none',
  ];

  final List<String> applianceLabels = [
    'Geyser',
    'Microwave',
    'Washing Machine',
    'Iron',
    'None',
  ];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: Text(
          'Daily Log - ${_formatDateForTitle(now)}',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: context.communityPostContent,
          ),
        ),
      ),
      body: _isCheckingSubmission
          ? const Center(child: CircularProgressIndicator())
          : _hasSubmittedToday
              ? _buildSubmittedState()
              : _buildLogForm(),
    );
  }

  Widget _buildSubmittedState() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 24),

          // Success icon with gradient background (smaller)
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF4CAF50), Color(0xFF81C784)],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4CAF50).withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 40),
          ),

          const SizedBox(height: 20),

          // Main message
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

          // Sub message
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

          // Carbon footprint result card
          if (_todayLog != null) _buildTodayFootprintCard(),

          const Spacer(),

          // View History button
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
    final total = _todayLog!.calculatedDailyCarbonFootprint;
    final transport = _todayLog!.carbonBreakdown.transport;
    final diet = _todayLog!.carbonBreakdown.diet;
    final energy = _todayLog!.carbonBreakdown.electricity;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.trackCardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.trackCardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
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
                  ' kg CO₂',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    color: context.communityPostContent.withOpacity(0.7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Breakdown bars
          _buildBreakdownBar(
            icon: Icons.directions_car_rounded,
            label: 'Transport',
            value: transport,
            total: total,
            color: const Color(0xFF4CAF50),
          ),
          const SizedBox(height: 12),
          _buildBreakdownBar(
            icon: Icons.restaurant_rounded,
            label: 'Diet',
            value: diet,
            total: total,
            color: const Color(0xFFFF9800),
          ),
          const SizedBox(height: 12),
          _buildBreakdownBar(
            icon: Icons.bolt_rounded,
            label: 'Energy',
            value: energy,
            total: total,
            color: const Color(0xFF2196F3),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownBar({
    required IconData icon,
    required String label,
    required double value,
    required double total,
    required Color color,
  }) {
    final percentage = total > 0 ? (value / total * 100) : 0.0;

    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: context.communityPostContent.withOpacity(0.85),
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
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: percentage / 100,
                  backgroundColor: context.communityPostContent.withOpacity(0.08),
                  valueColor: AlwaysStoppedAnimation(color),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLogForm() {
    return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Travel & Transport Section
            _buildSectionTitle('Travel & Transport'),
            const SizedBox(height: 16),

            _buildIconRow(Icons.timeline, 'Distance Traveled'),
            const SizedBox(height: 12),
            _buildDistanceButtons(),
            const SizedBox(height: 20),

            _buildIconRow(Icons.directions_car, 'Mode of Transport'),
            const SizedBox(height: 12),
            _buildDropdown(
              value: selectedTransportMode,
              items: transportModes,
              labels: transportModes.map((e) => e.toUpperCase()).toList(),
              onChanged:
                  (value) => setState(() => selectedTransportMode = value!),
              hint: 'Select Mode',
            ),

            const SizedBox(height: 32),

            // Meals & Food Section
            _buildSectionTitle('Meals & Food'),
            const SizedBox(height: 16),

            _buildIconRow(Icons.restaurant, 'Total Meals'),
            const SizedBox(height: 12),
            _buildTextField(totalMealsController, '1-6'),

            const SizedBox(height: 20),

            _buildIconRow(Icons.food_bank, 'Meals with Meat'),
            const SizedBox(height: 12),
            _buildTextField(mealsWithMeatController, '0-Total Meals'),

            const SizedBox(height: 20),

            _buildIconRow(Icons.shopping_basket, 'Eat Outside/Order'),
            const SizedBox(height: 12),
            _buildSwitchRow('Did you eat outside or order food?', ateOutside, (
              value,
            ) {
              setState(() => ateOutside = value);
            }),

            const SizedBox(height: 32),

            // Energy & Appliance Use Section
            _buildSectionTitle('Energy & Appliance Use'),
            const SizedBox(height: 16),

            _buildIconRow(Icons.ac_unit, 'AC Usage'),
            const SizedBox(height: 12),
            _buildACButtons(),

            const SizedBox(height: 20),

            _buildIconRow(Icons.electrical_services, 'High-Power Appliances'),
            const SizedBox(height: 12),
            _buildApplianceCheckboxes(),

            const SizedBox(height: 40),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isLoading ? null : _submitLog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(
                    0xFF4CAF50,
                  ), // AppColors.signUpWithEmailButtonColor
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child:
                    isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                          'Submit Log',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
    );
  }

  Future<void> _submitLog() async {
    if (!_validateForm()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final now = DateTime.now();
      final dateString =
          "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      final requestBody = {
        "date": dateString,
        "totalDistanceTraveled": selectedDistance,
        "primaryTransportMode": selectedTransportMode,
        "totalMealsToday": int.parse(totalMealsController.text),
        "mealsWithMeat": int.parse(mealsWithMeatController.text),
        "ateOutsideOrOrdered": ateOutside,
        "acUsageHours": selectedAcUsage,
        "highPowerAppliances": selectedAppliances,
        "aiTipId": "tip_123_save_energy",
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
        debugPrint(requestBody.toString());
        
        // Safely convert breakdown data to Map<String, double>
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

        // Update EcoPoints from gamification response
        if (mounted && responseData['gamification'] != null) {
          context.read<EcoPointsProvider>().updateFromApiResponse(responseData);
        }

        if (!mounted) {
          return;
        }

        // Clear cache and refresh to show submitted state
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
      setState(() => isLoading = false);
    }
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: 'Lexend',
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: context.communityPostContent,
      ),
    );
  }

  Widget _buildIconRow(IconData icon, String title) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F2EB),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.black, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 16,
            color: context.communityPostContent,
          ),
        ),
      ],
    );
  }

  Widget _buildDistanceButtons() {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: List.generate(distanceOptions.length, (index) {
        final isSelected = selectedDistance == distanceOptions[index];
        return GestureDetector(
          onTap:
              () => setState(() => selectedDistance = distanceOptions[index]),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color:
                  isSelected
                      ? context.communityPostContent.withAlpha(50)
                      : Colors.transparent,
              border: Border.all(
                color: context.communityPostContent.withAlpha(150),
                width: 1,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              distanceLabels[index],
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.communityPostContent,
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildACButtons() {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: List.generate(acUsageOptions.length, (index) {
        final isSelected = selectedAcUsage == acUsageOptions[index];
        return GestureDetector(
          onTap: () => setState(() => selectedAcUsage = acUsageOptions[index]),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color:
                  isSelected
                      ? context.communityPostContent.withAlpha(50)
                      : Colors.transparent,
              border: Border.all(
                color: context.communityPostContent.withAlpha(150),
                width: 1,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              acUsageLabels[index],
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.communityPostContent,
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildApplianceCheckboxes() {
    return Column(
      children: List.generate(appliances.length, (index) {
        final appliance = appliances[index];
        final isSelected = selectedAppliances.contains(appliance);

        return CheckboxListTile(
          value: isSelected,
          onChanged: (value) {
            setState(() {
              if (appliance == 'none') {
                if (value == true) {
                  selectedAppliances.clear();
                  selectedAppliances.add('none');
                } else {
                  selectedAppliances.remove('none');
                }
              } else {
                selectedAppliances.remove('none');
                if (value == true) {
                  selectedAppliances.add(appliance);
                } else {
                  selectedAppliances.remove(appliance);
                }
              }
            });
          },
          title: Text(
            applianceLabels[index],
            style: TextStyle(
              fontFamily: 'Lexend',
              color: context.communityPostContent,
            ),
          ),
          checkColor: Colors.white,
          activeColor: context.communityPostContent,
          contentPadding: EdgeInsets.zero,
        );
      }),
    );
  }

  Widget _buildTextField(TextEditingController controller, String placeholder) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: TextStyle(
        fontFamily: 'Lexend',
        color: context.communityPostContent,
      ),
      decoration: InputDecoration(
        hintText: placeholder,
        hintStyle: TextStyle(
          fontFamily: 'Lexend',
          color: context.communityPostContent.withAlpha(150),
        ),
        filled: true,
        fillColor: context.dashboardBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: context.communityPostContent.withAlpha(150),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: context.communityPostContent.withAlpha(150),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required List<String> labels,
    required Function(String?) onChanged,
    required String hint,
  }) {
    return DropdownButtonFormField<String>(
      value: value.isEmpty ? null : value,
      items: List.generate(items.length, (index) {
        return DropdownMenuItem(
          value: items[index],
          child: Text(
            labels[index],
            style: TextStyle(
              fontFamily: 'Lexend',
              color: context.communityPostContent,
            ),
          ),
        );
      }),
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontFamily: 'Lexend',
          color: context.communityPostContent.withAlpha(150),
        ),
        filled: true,
        fillColor: context.dashboardBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: context.communityPostContent.withAlpha(150),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: context.communityPostContent.withAlpha(150),
          ),
        ),
      ),
      dropdownColor: context.dashboardBackground,
      style: TextStyle(
        fontFamily: 'Lexend',
        color: context.communityPostContent,
      ),
    );
  }

  Widget _buildSwitchRow(String question, bool value, Function(bool) onToggle) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            question,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.communityPostContent,
            ),
          ),
        ),
        FlutterSwitch(
          value: value,
          onToggle: onToggle,
          width: 50,
          height: 30,
          toggleSize: 26,
          activeColor: context.switchActiveColor,
          inactiveColor: context.switchInactiveColor,
          activeToggleColor: Colors.white,
          inactiveToggleColor: Colors.white,
          borderRadius: 15,
          padding: 2,
          duration: const Duration(milliseconds: 200),
        ),
      ],
    );
  }

  bool _validateForm() {
    return selectedDistance.isNotEmpty &&
        selectedTransportMode.isNotEmpty &&
        totalMealsController.text.isNotEmpty &&
        mealsWithMeatController.text.isNotEmpty &&
        selectedAcUsage.isNotEmpty;
        // selectedScreenTime.isNotEmpty;
  }

  @override
  void dispose() {
    totalMealsController.dispose();
    mealsWithMeatController.dispose();
    super.dispose();
  }
}
