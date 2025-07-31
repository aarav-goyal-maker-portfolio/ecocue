import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:go_router/go_router.dart';

class DailyLogPage extends StatefulWidget {
  const DailyLogPage({super.key});

  @override
  State<DailyLogPage> createState() => _DailyLogPageState();
}

class _DailyLogPageState extends State<DailyLogPage>
    with TickerProviderStateMixin {
  // Tab controllers for transport modes
  late TabController _walkController;
  late TabController _bikeController;
  late TabController _publicTransportController;
  late TabController _carController;

  // Current selected transport mode
  int _selectedTransportIndex = 0;

  // Distance values for each transport mode
  double _walkDistance = 2;
  double _bikeDistance = 2;
  double _publicTransportDistance = 2;
  double _carDistance = 2;

  // Other values
  double _waterUse = 50;
  double _showerTime = 10;

  // Text controllers
  final TextEditingController _mealsEatenController = TextEditingController();
  final TextEditingController _dietTypeController = TextEditingController();
  final TextEditingController _electricityController = TextEditingController();
  final TextEditingController _distanceController = TextEditingController();
  final TextEditingController _waterController = TextEditingController();
  final TextEditingController _showerController = TextEditingController();

  // Toggle states
  bool _recycledToday = false;
  bool _composted = false;
  bool _usedRenewableEnergy = false;

  // Slider interaction states
  bool _isDistanceSliderActive = false;
  bool _isWaterSliderActive = false;
  bool _isShowerSliderActive = false;

  @override
  void initState() {
    super.initState();
    _walkController = TabController(length: 4, vsync: this);
    _bikeController = TabController(length: 4, vsync: this);
    _publicTransportController = TabController(length: 4, vsync: this);
    _carController = TabController(length: 4, vsync: this);

    // Initialize text controllers
    _distanceController.text = _getCurrentDistance().toString();
    _waterController.text = _waterUse.toString();
    _showerController.text = _showerTime.toString();
  }

  @override
  void dispose() {
    _walkController.dispose();
    _bikeController.dispose();
    _publicTransportController.dispose();
    _carController.dispose();
    _mealsEatenController.dispose();
    _dietTypeController.dispose();
    _electricityController.dispose();
    _distanceController.dispose();
    _waterController.dispose();
    _showerController.dispose();
    super.dispose();
  }

  double _getCurrentDistance() {
    switch (_selectedTransportIndex) {
      case 0:
        return _walkDistance;
      case 1:
        return _bikeDistance;
      case 2:
        return _publicTransportDistance;
      case 3:
        return _carDistance;
      default:
        return 0;
    }
  }

  void _setCurrentDistance(double value) {
    switch (_selectedTransportIndex) {
      case 0:
        _walkDistance = value;
        break;
      case 1:
        _bikeDistance = value;
        break;
      case 2:
        _publicTransportDistance = value;
        break;
      case 3:
        _carDistance = value;
        break;
    }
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
          'Log your daily eco-actions to earn points!',
          style: TextStyle(
            fontFamily: 'Lexend',
            color: context.communityPostContent,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Transport Section
            CustomSubtitle(text: 'Transport'),
            const SizedBox(height: 16),

            // Transport Tab Bar
            Container(
              decoration: BoxDecoration(
                color: context.tabBarColors,
                borderRadius: BorderRadius.circular(25),
              ),
              child: TabBar(
                controller: TabController(
                  length: 4,
                  vsync: this,
                  initialIndex: _selectedTransportIndex,
                ),
                onTap: (index) {
                  setState(() {
                    _selectedTransportIndex = index;
                    _distanceController.text = _getCurrentDistance().toString();
                  });
                },
                indicator: BoxDecoration(
                  color: context.dashboardBackground,
                  borderRadius: BorderRadius.circular(20),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                indicatorPadding: const EdgeInsets.all(5.0),
                labelColor: context.communityPostContent,
                unselectedLabelColor: context.tabBarInactiveColor,
                labelStyle: const TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                isScrollable: false,
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(text: 'Walk'),
                  Tab(text: 'Bike'),
                  Tab(text: '   Public\nTransport'),
                  Tab(text: 'Car'),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Distance Traveled
            Text(
              'Distance Traveled (km)',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.communityPostContent,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      thumbShape:
                          _isDistanceSliderActive
                              ? const RoundSliderThumbShape(
                                enabledThumbRadius: 4,
                              )
                              : const RoundSliderThumbShape(
                                enabledThumbRadius: 0,
                              ),
                      overlayShape: SliderComponentShape.noOverlay,
                      activeTrackColor: context.communityPostContent,
                      inactiveTrackColor: const Color(0xFF64AE50),
                      thumbColor: context.communityPostContent,
                    ),
                    child: Slider(
                      value: _getCurrentDistance(),
                      min: 0,
                      max: 100,
                      divisions: 100,
                      onChangeStart: (value) {
                        setState(() {
                          _isDistanceSliderActive = true;
                        });
                      },
                      onChangeEnd: (value) {
                        setState(() {
                          _isDistanceSliderActive = false;
                        });
                      },
                      onChanged: (value) {
                        setState(() {
                          _setCurrentDistance(value);
                          _distanceController.text = value.round().toString();
                        });
                      },
                    ),
                  ),
                ),
                SizedBox(
                  width: 60,
                  child: TextField(
                    controller: _distanceController,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      color: context.communityPostContent,
                    ),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.transparent,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (value) {
                      final distance = double.tryParse(value) ?? 0;
                      setState(() {
                        _setCurrentDistance(distance);
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Diet Section
            CustomSubtitle(text: 'Diet'),
            const SizedBox(height: 16),

            Text(
              'Meals Eaten',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.communityPostContent,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _mealsEatenController,
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.communityPostContent,
              ),
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: context.dailyLogTextField,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'Diet Type',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.communityPostContent,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _dietTypeController,
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.communityPostContent,
              ),
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: context.dailyLogTextField,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Electricity Section
            CustomSubtitle(text: 'Electricity'),
            const SizedBox(height: 16),

            Text(
              'Water Use (liters)',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.communityPostContent,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      thumbShape:
                          _isWaterSliderActive
                              ? const RoundSliderThumbShape(
                                enabledThumbRadius: 4,
                              )
                              : const RoundSliderThumbShape(
                                enabledThumbRadius: 0,
                              ),
                      overlayShape: SliderComponentShape.noOverlay,
                      activeTrackColor: context.communityPostContent,
                      inactiveTrackColor: AppColors.challengeCardText,
                      thumbColor: context.communityPostContent,
                    ),
                    child: Slider(
                      value: _waterUse,
                      min: 0,
                      max: 200,
                      divisions: 200,
                      onChangeStart: (value) {
                        setState(() {
                          _isWaterSliderActive = true;
                        });
                      },
                      onChangeEnd: (value) {
                        setState(() {
                          _isWaterSliderActive = false;
                        });
                      },
                      onChanged: (value) {
                        setState(() {
                          _waterUse = value;
                          _waterController.text = value.round().toString();
                        });
                      },
                    ),
                  ),
                ),
                SizedBox(
                  width: 60,
                  child: TextField(
                    controller: _waterController,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      color: context.communityPostContent,
                    ),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.transparent,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (value) {
                      final water = double.tryParse(value) ?? 0;
                      setState(() {
                        _waterUse = water;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Text(
              'Shower Time (minutes)',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.communityPostContent,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      thumbShape:
                          _isShowerSliderActive
                              ? const RoundSliderThumbShape(
                                enabledThumbRadius: 4,
                              )
                              : const RoundSliderThumbShape(
                                enabledThumbRadius: 0,
                              ),
                      overlayShape: SliderComponentShape.noOverlay,
                      activeTrackColor: context.communityPostContent,
                      inactiveTrackColor: AppColors.challengeCardText,
                      thumbColor: context.communityPostContent,
                    ),
                    child: Slider(
                      value: _showerTime,
                      min: 0,
                      max: 60,
                      divisions: 60,
                      onChangeStart: (value) {
                        setState(() {
                          _isShowerSliderActive = true;
                        });
                      },
                      onChangeEnd: (value) {
                        setState(() {
                          _isShowerSliderActive = false;
                        });
                      },
                      onChanged: (value) {
                        setState(() {
                          _showerTime = value;
                          _showerController.text = value.round().toString();
                        });
                      },
                    ),
                  ),
                ),
                SizedBox(
                  width: 60,
                  child: TextField(
                    controller: _showerController,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      color: context.communityPostContent,
                    ),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.transparent,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (value) {
                      final shower = double.tryParse(value) ?? 0;
                      setState(() {
                        _showerTime = shower;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Text(
              'Electricity Meter (kWh)',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.communityPostContent,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _electricityController,
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.communityPostContent,
              ),
              decoration: InputDecoration(
                hintText: 'Optional',
                hintStyle: TextStyle(
                  fontFamily: 'Lexend',
                  color: AppColors.continueWithSocialButtonColor.withAlpha(200),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: context.dailyLogTextField,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Other Section
            Text(
              'Other',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.communityPostContent,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            // Custom Flip Switches
            BuildFlipSwitch(context: context, title: 'Recycled Today', value: _recycledToday, onChanged: (value) {
              setState(() {
                _recycledToday = value;
              });
            }),
            const SizedBox(height: 16),

            BuildFlipSwitch(context: context, title: 'Composted', value: _composted, onChanged: (value) {
              setState(() {
                _composted = value;
              });
            }),
            const SizedBox(height: 16),

            BuildFlipSwitch(context: context, title: 'Used Renewable Energy', value: _usedRenewableEnergy, onChanged: (
              value,
            ) {
              setState(() {
                _usedRenewableEnergy = value;
              });
            }),
            const SizedBox(height: 32),

            // Submit Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // Handle submit
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.signUpWithEmailButtonColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Submit',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class BuildFlipSwitch extends StatelessWidget {
  const BuildFlipSwitch({
    super.key,
    required this.context,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final BuildContext context;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Lexend',
            color: context.communityPostContent,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        FlutterSwitch(
          value: value,
          onToggle: onChanged,
          width: 50,
          height: 30,
          toggleSize: 26,
          activeColor: context.switchActiveColor,
          inactiveColor: context.switchInactiveColor,
          activeToggleColor: Colors.white,
          inactiveToggleColor: Colors.white,
          borderRadius: 15,
          padding: 2,
          duration: Duration(milliseconds: 200),
        ),
      ],
    );
  }
}

class CustomSubtitle extends StatelessWidget {
  final String text;
  const CustomSubtitle({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Lexend',
        color: context.communityPostContent,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
