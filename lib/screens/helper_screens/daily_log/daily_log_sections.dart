import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'daily_log_form_state.dart';
import 'daily_log_widgets.dart';

/// The seven daily-log sections (D1–D7), split out of the old 1800-line
/// page. Each section renders from [DailyLogFormState], mutates it, and
/// calls [onChanged] so the page can setState + autosave the draft.
///
/// Text fields use `initialValue` + a key derived from [epoch]: the page
/// bumps the epoch whenever the form is prefilled (draft restore, edit,
/// same-as-yesterday), forcing fields to rebuild with the new values.

const dailyLogTransportModes = [
  {'value': 'car', 'label': 'Car', 'icon': Icons.directions_car_rounded},
  {'value': 'taxi', 'label': 'Taxi', 'icon': Icons.local_taxi_rounded},
  {'value': 'bus', 'label': 'Bus', 'icon': Icons.directions_bus_rounded},
  {'value': 'metro', 'label': 'Metro', 'icon': Icons.subway_rounded},
  {'value': 'train', 'label': 'Train', 'icon': Icons.train_rounded},
  {'value': 'tram', 'label': 'Tram', 'icon': Icons.tram_rounded},
  // two_wheeler existed in onboarding but was missing from daily logging,
  // so motorbike commuters couldn't log their actual mode.
  {'value': 'two_wheeler', 'label': 'Motorbike', 'icon': Icons.two_wheeler_rounded},
  {'value': 'e_bike', 'label': 'E-Bike', 'icon': Icons.electric_bike_rounded},
  {'value': 'e_scooter', 'label': 'E-Scooter', 'icon': Icons.electric_scooter_rounded},
  {'value': 'bike', 'label': 'Bicycle', 'icon': Icons.pedal_bike_rounded},
  {'value': 'walk', 'label': 'Walk', 'icon': Icons.directions_walk_rounded},
];

const dailyLogFlightTypes = [
  {'value': 'short', 'label': 'Short (1-3 hrs)'},
  {'value': 'medium', 'label': 'Medium (4-7 hrs)'},
  {'value': 'long', 'label': 'Long (8+ hrs)'},
];

const dailyLogCabinClasses = [
  {'value': 'economy', 'label': 'Economy'},
  {'value': 'premium_economy', 'label': 'Premium Economy'},
  {'value': 'business', 'label': 'Business'},
  {'value': 'first', 'label': 'First'},
];

const dailyLogDietOptions = [
  {'value': 'vegan', 'label': 'Vegan'},
  {'value': 'vegetarian', 'label': 'Vegetarian'},
  {'value': 'pescetarian', 'label': 'Pescetarian'},
  {'value': 'low_meat', 'label': 'Low Meat'},
  {'value': 'high_meat', 'label': 'High Meat'},
];

const dailyLogHotelCountries = [
  'Other (Global Average)',
  'Argentina', 'Australia', 'Austria', 'Belgium', 'Brazil', 'Canada', 'Chile',
  'China', 'Colombia', 'Czech Republic', 'Denmark', 'Egypt', 'Finland', 'France',
  'Germany', 'Greece', 'Hong Kong', 'Hungary', 'India', 'Indonesia', 'Ireland',
  'Israel', 'Italy', 'Japan', 'Malaysia', 'Mexico', 'Morocco', 'Netherlands',
  'New Zealand', 'Norway', 'Philippines', 'Poland', 'Portugal', 'Qatar', 'Romania',
  'Russia', 'Saudi Arabia', 'Singapore', 'South Africa', 'South Korea', 'Spain',
  'Sweden', 'Switzerland', 'Thailand', 'Turkey', 'UAE', 'Ukraine', 'United Kingdom',
  'United States', 'Vietnam',
];

/// Onboarding primaryMode → daily-log trip mode (for the commute template).
String? commuteTripMode(String? primaryMode) {
  const mapping = {
    'car': 'car',
    'two_wheeler': 'two_wheeler',
    'bus': 'bus',
    'metro_train': 'metro',
    'bicycle': 'bike',
    'walking': 'walk',
  };
  return mapping[primaryMode];
}

// ---------------------------------------------------------------------------
// D1: Trips
// ---------------------------------------------------------------------------

class TripsSection extends StatelessWidget {
  final DailyLogFormState state;
  final VoidCallback onChanged;
  final bool isDark;
  final int epoch;

  /// Usual commute from the onboarding profile, or null.
  final Map<String, dynamic>? commuteTemplate;

  const TripsSection({
    super.key,
    required this.state,
    required this.onChanged,
    required this.isDark,
    required this.epoch,
    this.commuteTemplate,
  });

  @override
  Widget build(BuildContext context) {
    final accent = context.eco.glow;
    return Column(
      children: [
        ...state.trips.asMap().entries.map(
            (entry) => _buildTripCard(context, entry.key, entry.value)),
        const SizedBox(height: 12),
        if (commuteTemplate != null && state.trips.isEmpty) ...[
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              state.trips.add(Map<String, dynamic>.from(commuteTemplate!));
              onChanged();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bolt_rounded, size: 16, color: accent),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Add my usual commute (${commuteTemplate!['label']})',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ).animate().fadeIn(delay: 80.ms),
          const SizedBox(height: 10),
        ],
        AddTileButton(
          label: 'Add Trip',
          onPressed: () {
            HapticFeedback.lightImpact();
            state.trips.add({'mode': '', 'distance_km': 0.0, 'occupancy': 1});
            onChanged();
          },
        ),
      ],
    );
  }

  Widget _buildTripCard(BuildContext context, int index, Map<String, dynamic> trip) {
    final accent = context.eco.glow;
    final distance = (trip['distance_km'] as num?)?.toDouble() ?? 0.0;
    final occupancy = (trip['occupancy'] as num?)?.toInt() ?? 1;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: dailyLogCardDecoration(context, isDark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Trip ${index + 1}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.eco.textBody,
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, size: 20, color: Colors.red.withValues(alpha: 0.7)),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  state.trips.removeAt(index);
                  onChanged();
                },
                padding: EdgeInsets.zero,
                tooltip: 'Remove',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: dailyLogTransportModes.map((mode) {
              final isSelected = trip['mode'] == mode['value'];
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  state.trips[index]['mode'] = mode['value'];
                  onChanged();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? accent.withValues(alpha: 0.15) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? accent
                          : context.eco.textBody.withValues(alpha: 0.2),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        mode['icon'] as IconData,
                        size: 16,
                        color: isSelected
                            ? accent
                            : context.eco.textBody.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        mode['label'] as String,
                        style: TextStyle(
                          fontSize: 13,
                          color: isSelected
                              ? accent
                              : context.eco.textBody.withValues(alpha: 0.8),
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: ValueKey('trip_${index}_dist_$epoch'),
                  initialValue: distance > 0 ? _fmtKm(distance) : '',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(
                       color: context.eco.textBody),
                  decoration: dailyLogFieldDecoration(context,
                      label: 'Distance (km)', isDark: isDark),
                  onChanged: (value) {
                    state.trips[index]['distance_km'] =
                        double.tryParse(value) ?? 0.0;
                    onChanged();
                  },
                ),
              ).animate().fadeIn(delay: 100.ms).slideX(begin: -0.1),
              if (trip['mode'] == 'car' || trip['mode'] == 'taxi') ...[
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: ValueKey('trip_${index}_occ_$epoch'),
                    initialValue: occupancy > 1 ? '$occupancy' : '',
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                        color: context.eco.textBody),
                    decoration: dailyLogFieldDecoration(context,
                        label: 'People in vehicle', isDark: isDark),
                    onChanged: (value) {
                      state.trips[index]['occupancy'] =
                          int.tryParse(value) ?? 1;
                      onChanged();
                    },
                  ),
                ).animate().fadeIn(delay: 150.ms).slideX(begin: 0.1),
              ],
            ],
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 200.ms)
        .slideY(begin: 0.1)
        .scale(begin: const Offset(0.98, 0.98));
  }

  static String _fmtKm(double km) =>
      km == km.roundToDouble() ? km.toStringAsFixed(0) : km.toString();
}

// ---------------------------------------------------------------------------
// D2: Electricity
// ---------------------------------------------------------------------------

class ElectricitySection extends StatelessWidget {
  final DailyLogFormState state;
  final VoidCallback onChanged;
  final bool isDark;
  final bool showDetails;
  final VoidCallback onToggleDetails;

  /// U9: opens the bill scanner to update the monthly kWh prior.
  final VoidCallback? onScanBill;

  const ElectricitySection({
    super.key,
    required this.state,
    required this.onChanged,
    required this.isDark,
    required this.showDetails,
    required this.onToggleDetails,
    this.onScanBill,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LevelSelector(
          label: 'Overall usage today',
          value: state.electricityLevel,
          onChanged: (value) {
            state.electricityLevel = value;
            onChanged();
          },
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onToggleDetails();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.grey.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Add details (AC, appliances)',
                  style: TextStyle(
                    fontSize: 14,
                    color: context.eco.textBody.withValues(alpha: 0.7),
                  ),
                ),
                Icon(
                  showDetails ? Icons.expand_less : Icons.expand_more,
                  color: context.eco.textBody.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
        ),
        if (showDetails) ...[
          const SizedBox(height: 16),
          _buildDetails(context),
        ],
        if (onScanBill != null) ...[
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onScanBill,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: context.eco.glow.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: context.eco.glow.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.receipt_long_rounded,
                      size: 18, color: context.eco.glow),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Scan a bill to update your monthly usage',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: context.eco.glow,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      size: 18, color: context.eco.glow.withValues(alpha: 0.7)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDetails(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('AC Usage',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.eco.textBody)),
              if (state.acHours > 0 || state.acSizeTon != 2 || state.acSeer != 16)
                _ResetChip(onTap: () {
                  state.acHours = 0;
                  state.acSizeTon = 2;
                  state.acSeer = 16;
                  onChanged();
                }),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: EcoStepper(
                  label: 'Hours',
                  value: state.acHours,
                  min: 0,
                  max: 24,
                  onChanged: (v) {
                    state.acHours = v;
                    onChanged();
                  },
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: EcoStepper(
                  label: 'Size (ton)',
                  value: state.acSizeTon,
                  min: 1,
                  max: 5,
                  onChanged: (v) {
                    state.acSizeTon = v;
                    onChanged();
                  },
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: EcoStepper(
                  label: 'SEER',
                  value: state.acSeer,
                  min: 14,
                  max: 22,
                  onChanged: (v) {
                    state.acSeer = v;
                    onChanged();
                  },
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Appliance Cycles',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.eco.textBody)),
              if (state.washCycles > 0 ||
                  state.dishwasherCycles > 0 ||
                  state.dryerHeatPumpCycles > 0 ||
                  state.dryerVentedCycles > 0)
                _ResetChip(onTap: () {
                  state.washCycles = 0;
                  state.dishwasherCycles = 0;
                  state.dryerHeatPumpCycles = 0;
                  state.dryerVentedCycles = 0;
                  onChanged();
                }),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: EcoStepper(
                  label: 'Wash',
                  value: state.washCycles,
                  min: 0,
                  max: 10,
                  onChanged: (v) {
                    state.washCycles = v;
                    onChanged();
                  },
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: EcoStepper(
                  label: 'Dishwasher',
                  value: state.dishwasherCycles,
                  min: 0,
                  max: 10,
                  onChanged: (v) {
                    state.dishwasherCycles = v;
                    onChanged();
                  },
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: EcoStepper(
                  label: 'Dryer (HP)',
                  value: state.dryerHeatPumpCycles,
                  min: 0,
                  max: 10,
                  onChanged: (v) {
                    state.dryerHeatPumpCycles = v;
                    onChanged();
                  },
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: EcoStepper(
                  label: 'Dryer (Vent)',
                  value: state.dryerVentedCycles,
                  min: 0,
                  max: 10,
                  onChanged: (v) {
                    state.dryerVentedCycles = v;
                    onChanged();
                  },
                  isDark: isDark,
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms).slideY(begin: -0.1);
  }
}

class _ResetChip extends StatelessWidget {
  final VoidCallback onTap;
  const _ResetChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.refresh_rounded, size: 14, color: Colors.red.shade400),
            const SizedBox(width: 4),
            Text(
              'Reset',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.red.shade400,
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 200.ms);
  }
}

// ---------------------------------------------------------------------------
// D3: Home fuels
// ---------------------------------------------------------------------------

class HomeFuelsSection extends StatelessWidget {
  final DailyLogFormState state;
  final VoidCallback onChanged;
  final bool isDark;
  final int epoch;
  final List<dynamic> selectedFuels;

  const HomeFuelsSection({
    super.key,
    required this.state,
    required this.onChanged,
    required this.isDark,
    required this.epoch,
    required this.selectedFuels,
  });

  static String _formatFuelName(String fuel) => fuel
      .split('_')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');

  static String _fuelUnit(String fuel) {
    switch (fuel) {
      case 'natural_gas':
        return 'kwh';
      case 'lpg':
      case 'heating_oil':
        return 'litres';
      default:
        return 'kwh';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: selectedFuels.map<Widget>((fuel) {
        final key = fuel.toString();
        final existing = (state.homeFuels[key]?['amount'] as num?)?.toDouble();
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.grey.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _formatFuelName(key),
                  style: TextStyle(
                      fontSize: 14,
                      color: context.eco.textBody),
                ),
              ),
              SizedBox(
                width: 100,
                child: TextFormField(
                  key: ValueKey('fuel_${key}_$epoch'),
                  initialValue:
                      existing != null && existing > 0 ? '$existing' : '',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(
                      fontSize: 14,
                      color: context.eco.textBody),
                  decoration: dailyLogFieldDecoration(context,
                      hint: 'Amount', isDark: isDark),
                  onChanged: (value) {
                    final amount = double.tryParse(value) ?? 0;
                    if (amount > 0) {
                      state.homeFuels[key] = {
                        'amount': amount,
                        'unit': _fuelUnit(key),
                      };
                    } else {
                      state.homeFuels.remove(key);
                    }
                    onChanged();
                  },
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

// ---------------------------------------------------------------------------
// D4: Meals
// ---------------------------------------------------------------------------

class MealsSection extends StatelessWidget {
  final DailyLogFormState state;
  final VoidCallback onChanged;
  final bool isDark;

  const MealsSection({
    super.key,
    required this.state,
    required this.onChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final accent = context.eco.glow;
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            state.dietDifferentToday = !state.dietDifferentToday;
            onChanged();
          },
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: state.dietDifferentToday ? accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: state.dietDifferentToday
                        ? accent
                        : context.eco.textBody.withValues(alpha: 0.3),
                    width: state.dietDifferentToday ? 2 : 1,
                  ),
                  boxShadow: state.dietDifferentToday
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: AnimatedScale(
                  scale: state.dietDifferentToday ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.elasticOut,
                  child: const Icon(Icons.check, size: 16, color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Diet different from usual today?',
                style: TextStyle(
                    fontSize: 14,
                    color: context.eco.textBody),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          child: state.dietDifferentToday
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: dailyLogDietOptions.asMap().entries.map((entry) {
                      final index = entry.key;
                      final diet = entry.value;
                      final isSelected = state.dietOverride == diet['value'];
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          state.dietOverride = diet['value'] as String;
                          onChanged();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? accent.withValues(alpha: 0.15)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected
                                  ? accent
                                  : context.eco.textBody
                                      .withValues(alpha: 0.2),
                              width: isSelected ? 2 : 1,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: accent.withValues(alpha: 0.2),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(
                              fontSize: 13,
                              color: isSelected
                                  ? accent
                                  : context.eco.textBody
                                      .withValues(alpha: 0.8),
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                            child: Text(diet['label'] as String),
                          ),
                        ),
                      )
                          .animate()
                          .fadeIn(delay: (50 * index).ms)
                          .scale(begin: const Offset(0.9, 0.9), duration: 200.ms);
                    }).toList(),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// D5: Flights
// ---------------------------------------------------------------------------

class FlightsSection extends StatelessWidget {
  final DailyLogFormState state;
  final VoidCallback onChanged;
  final bool isDark;

  const FlightsSection({
    super.key,
    required this.state,
    required this.onChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ...state.flights.asMap().entries.map(
            (entry) => _buildFlightCard(context, entry.key, entry.value)),
        AddTileButton(
          label: 'Add Flight',
          onPressed: () {
            HapticFeedback.lightImpact();
            state.flights.add(
                {'flightType': 'short', 'cabinClass': 'economy', 'count': 1});
            onChanged();
          },
        ),
      ],
    );
  }

  Widget _buildFlightCard(
      BuildContext context, int index, Map<String, dynamic> flight) {
    final accent = context.eco.glow;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.flight_takeoff_rounded, size: 18, color: accent),
                  const SizedBox(width: 8),
                  Text('Flight ${index + 1}',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: context.eco.textBody)),
                ],
              ),
              IconButton(
                icon: Icon(Icons.close,
                    size: 18, color: Colors.red.withValues(alpha: 0.7)),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  state.flights.removeAt(index);
                  onChanged();
                },
                padding: EdgeInsets.zero,
                tooltip: 'Remove',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _dropdown(
                  context,
                  label: 'Duration',
                  value: flight['flightType'] as String,
                  items: dailyLogFlightTypes,
                  onChanged: (v) {
                    state.flights[index]['flightType'] = v;
                    onChanged();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _dropdown(
                  context,
                  label: 'Cabin Class',
                  value: flight['cabinClass'] as String,
                  items: dailyLogCabinClasses,
                  onChanged: (v) {
                    state.flights[index]['cabinClass'] = v;
                    onChanged();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // The model always supported a count; it just had no control.
          EcoStepper(
            label: 'Flights of this type',
            value: (flight['count'] as num?)?.toInt() ?? 1,
            min: 1,
            max: 10,
            onChanged: (v) {
              state.flights[index]['count'] = v;
              onChanged();
            },
            isDark: isDark,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.1);
  }

  Widget _dropdown(
    BuildContext context, {
    required String label,
    required String value,
    required List<Map<String, dynamic>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 11,
                color: context.eco.textBody.withValues(alpha: 0.5))),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          value: value,
          items: items
              .map((t) => DropdownMenuItem(
                    value: t['value'] as String,
                    child: Text(t['label'] as String,
                        style: TextStyle(
                            fontSize: 13,
                            color: context.eco.textBody)),
                  ))
              .toList(),
          onChanged: onChanged,
          decoration: InputDecoration(
            filled: true,
            fillColor: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.grey.withValues(alpha: 0.1),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
          dropdownColor: context.eco.background,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// D6: Hotels
// ---------------------------------------------------------------------------

class HotelsSection extends StatelessWidget {
  final DailyLogFormState state;
  final VoidCallback onChanged;
  final bool isDark;
  final String defaultCountry;

  const HotelsSection({
    super.key,
    required this.state,
    required this.onChanged,
    required this.isDark,
    required this.defaultCountry,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ...state.hotels.asMap().entries.map(
            (entry) => _buildHotelCard(context, entry.key, entry.value)),
        AddTileButton(
          label: 'Add Hotel Stay',
          onPressed: () {
            HapticFeedback.lightImpact();
            state.hotels.add({
              'country': dailyLogHotelCountries.contains(defaultCountry)
                  ? defaultCountry
                  : dailyLogHotelCountries.first,
              'peopleInRoom': 1,
              'nights': 1,
            });
            onChanged();
          },
        ),
      ],
    );
  }

  Widget _buildHotelCard(
      BuildContext context, int index, Map<String, dynamic> hotel) {
    final accent = context.eco.glow;
    final currentCountry = (hotel['country'] as String?) ?? defaultCountry;
    final validCountry = dailyLogHotelCountries.contains(currentCountry)
        ? currentCountry
        : dailyLogHotelCountries.first;
    if (validCountry != currentCountry) {
      hotel['country'] = validCountry;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.hotel_rounded, size: 18, color: accent),
                  const SizedBox(width: 8),
                  Text('Hotel Stay',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: context.eco.textBody)),
                ],
              ),
              IconButton(
                icon: Icon(Icons.close,
                    size: 18, color: Colors.red.withValues(alpha: 0.7)),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  state.hotels.removeAt(index);
                  onChanged();
                },
                padding: EdgeInsets.zero,
                tooltip: 'Remove',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Country',
                        style: TextStyle(
                            fontSize: 12,
                            color:
                                context.eco.textBody.withValues(alpha: 0.6))),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: validCountry,
                      isExpanded: true,
                      items: dailyLogHotelCountries
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(c,
                                    style: TextStyle(
                                        fontSize: 14,
                                        color: context.eco.textBody)),
                              ))
                          .toList(),
                      onChanged: (v) {
                        HapticFeedback.selectionClick();
                        state.hotels[index]['country'] = v;
                        onChanged();
                      },
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: isDark
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.grey.withValues(alpha: 0.1),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                      ),
                      dropdownColor: context.eco.background,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: EcoStepper(
                  label: 'People',
                  value: (hotel['peopleInRoom'] as num?)?.toInt() ?? 1,
                  min: 1,
                  max: 10,
                  onChanged: (v) {
                    state.hotels[index]['peopleInRoom'] = v;
                    onChanged();
                  },
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Nights was hardcoded to 1 with no control; the model and the
          // server already multiply by it.
          EcoStepper(
            label: 'Nights',
            value: (hotel['nights'] as num?)?.toInt() ?? 1,
            min: 1,
            max: 30,
            onChanged: (v) {
              state.hotels[index]['nights'] = v;
              onChanged();
            },
            isDark: isDark,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.1);
  }
}
