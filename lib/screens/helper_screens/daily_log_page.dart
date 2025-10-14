import 'package:ecohealth/constants/globals.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:go_router/go_router.dart';
import 'package:health/health.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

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
        final Map<String, dynamic> decodedMap = json.decode(breakdownJson);
        _breakdown = decodedMap.map(
          (key, value) => MapEntry(key, value.toDouble()),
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
  late int currentSteps; // ADD THIS LINE
  final health = Health();
  int _steps = 0;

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


Future<void> loadSteps() async {
  try {
    debugPrint('Starting step loading process...');
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);

    // Method 1: Try getTotalStepsInInterval
    int? steps = await health.getTotalStepsInInterval(startOfDay, now);
    steps = globalStepCount;
    debugPrint('getTotalStepsInInterval: $steps');

    // Method 2: Raw data approach
    if (steps == null || steps == 0) {
      final raw = await health.getHealthDataFromTypes(
        startTime: startOfDay,
        endTime: now,
        types: [HealthDataType.STEPS],
      );

      debugPrint('Raw data points: ${raw.length}');
      
      int totalSteps = 0;
      for (var dp in raw) {
        if (dp.value is NumericHealthValue) {
          totalSteps += (dp.value as NumericHealthValue).numericValue.toInt();
        }
      }
      
      if (totalSteps > 0) {
        steps = totalSteps;
      }
    }

    final finalSteps = steps ?? 0;
    debugPrint('Final step count: $finalSteps');

    if (mounted) {
      setState(() {
        _steps = finalSteps;
      });
      
      // CRITICAL: Update global step count
      globalStepCount = finalSteps;
      debugPrint('✅ Global step count updated: $globalStepCount');
    }
  } catch (e) {
    debugPrint('loadSteps error: $e');
    if (mounted) {
      setState(() => _steps = 0);
    }
    globalStepCount = 0;
  }
}

  @override
  void initState() {
    super.initState();
    // ADD THESE LINES
    loadSteps();
    currentSteps = widget.steps ?? globalStepCount ?? 0;

    debugPrint('DailyLogPage initialized with steps: $currentSteps');
    debugPrint(
      'Widget.steps: ${widget.steps}, globalStepCount: $globalStepCount',
    );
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
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.communityPostContent),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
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

            const SizedBox(height: 20),

            _buildIconRow(Icons.home, 'Work from Home'),
            const SizedBox(height: 12),
            _buildSwitchRow('Did you work from home today?', workedFromHome, (
              value,
            ) {
              setState(() => workedFromHome = value);
            }),

            const SizedBox(height: 32),

            // Screen Time & Orders Section
            _buildSectionTitle('Screen Time & Orders'),
            const SizedBox(height: 16),

            _buildIconRow(Icons.computer, 'Screen Time'),
            const SizedBox(height: 12),
            _buildScreenTimeButtons(),

            const SizedBox(height: 20),

            _buildIconRow(Icons.shopping_cart, 'Online Orders'),
            const SizedBox(height: 12),
            _buildSwitchRow(
              'Did you place any online orders today?',
              placedOrders,
              (value) {
                setState(() => placedOrders = value);
              },
            ),

            const SizedBox(height: 32),

            // Waste Management Section
            _buildSectionTitle('Waste Management'),
            const SizedBox(height: 16),

            _buildIconRow(Icons.recycling, 'Waste Segregation'),
            const SizedBox(height: 12),
            _buildSwitchRow(
              'Did you segregate your waste today?',
              segregatedWaste,
              (value) {
                setState(() => segregatedWaste = value);
              },
            ),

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

      final calories = (globalStepCount! * 0.05).round();
      final distance = globalStepCount! * 0.0008; // Approximate distance in km

      debugPrint('Submitting with steps: $globalStepCount');
      debugPrint('Calculated calories: $calories');
      debugPrint('Calculated distance: $distance');

      final requestBody = {
        "date": dateString,
        "totalDistanceTraveled": selectedDistance,
        "primaryTransportMode": selectedTransportMode,
        "totalMealsToday": int.parse(totalMealsController.text),
        "mealsWithMeat": int.parse(mealsWithMeatController.text),
        "ateOutsideOrOrdered": ateOutside,
        "acUsageHours": selectedAcUsage,
        "highPowerAppliances": selectedAppliances,
        "workedFromHome": workedFromHome,
        "placedOnlineOrders": placedOrders,
        "screenTimeHours": selectedScreenTime,
        "segregatedWaste": segregatedWaste,
        "steps": globalStepCount,
        "distance": distance,
        "caloriesBurned": calories,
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
          (responseData['breakdown'] as Map<String, dynamic>).forEach((key, value) {
            breakdownData[key] = (value as num).toDouble();
          });
        }
        
        await CarbonFootprintData.updateData(
          (responseData['carbonFootprint'] as num).toDouble(),
          breakdownData,
        );

        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Log submitted successfully! Carbon footprint: ${(responseData['carbonFootprint'] as num).toDouble().toStringAsFixed(2)} kg CO2',
            ),
            backgroundColor: Colors.green,
          ),
        );

        context.pop();
      } else {
        throw Exception('Failed to submit log: ${response.statusCode}');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  // Future<void> _submitLog() async {
  //   if (!_validateForm()) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(content: Text('Please fill all required fields')),
  //     );
  //     return;
  //   }

  //   setState(() => isLoading = true);

  //   try {
  //     final now = DateTime.now();
  //     final dateString = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

  //     final calories = (widget.steps! * 0.05).round();
  //     final distance = widget.steps! * 0.0008; // Approximate distance in km

  //     final requestBody = {
  //       "date": dateString,
  //       "totalDistanceTraveled": selectedDistance,
  //       "primaryTransportMode": selectedTransportMode,
  //       "totalMealsToday": int.parse(totalMealsController.text),
  //       "mealsWithMeat": int.parse(mealsWithMeatController.text),
  //       "ateOutsideOrOrdered": ateOutside,
  //       "acUsageHours": selectedAcUsage,
  //       "highPowerAppliances": selectedAppliances,
  //       "workedFromHome": workedFromHome,
  //       "placedOnlineOrders": placedOrders,
  //       "screenTimeHours": selectedScreenTime,
  //       "segregatedWaste": segregatedWaste,
  //       "steps": widget.steps,
  //       "distance": distance,
  //       "caloriesBurned": calories,
  //       "aiTipId": "tip_123_save_energy"
  //     };

  //     final accessToken = await TokenManager.getValidAccessToken();
  //     if (accessToken == null) {
  //       throw Exception('No valid access token available');
  //     }

  //     final response = await http.post(
  //       Uri.parse('https://bckn.bytespheredigital.com/api/daily-logs/submit'),
  //       headers: {
  //         'Authorization': 'Bearer $accessToken',
  //         'Content-Type': 'application/json',
  //       },
  //       body: json.encode(requestBody),
  //     );

  //     if (response.statusCode == 200) {
  //       final responseData = json.decode(response.body);
  //       debugPrint(requestBody.toString());
  //       // Store carbon footprint data globally
  //       CarbonFootprintData.updateData(
  //         responseData['carbonFootprint'].toDouble(),
  //         Map<String, double>.from(responseData['breakdown']),
  //       );

  //       if (!mounted) {
  //         return;
  //       }
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text('Log submitted successfully! Carbon footprint: ${responseData['carbonFootprint']} kg CO2'),
  //           backgroundColor: Colors.green,
  //         ),
  //       );

  //       context.pop();
  //     } else {
  //       throw Exception('Failed to submit log: ${response.statusCode}');
  //     }
  //   } catch (e) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text('Error: $e'),
  //         backgroundColor: Colors.red,
  //       ),
  //     );
  //   } finally {
  //     setState(() => isLoading = false);
  //   }
  // }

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

  Widget _buildScreenTimeButtons() {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: List.generate(screenTimeOptions.length, (index) {
        final isSelected = selectedScreenTime == screenTimeOptions[index];
        return GestureDetector(
          onTap:
              () =>
                  setState(() => selectedScreenTime = screenTimeOptions[index]),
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
              screenTimeLabels[index],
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
        selectedAcUsage.isNotEmpty &&
        selectedScreenTime.isNotEmpty;
  }

  @override
  void dispose() {
    totalMealsController.dispose();
    mealsWithMeatController.dispose();
    super.dispose();
  }
}
