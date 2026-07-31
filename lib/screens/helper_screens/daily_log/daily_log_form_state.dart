import 'dart:convert';

import 'package:ecohealth/services/footprint_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The whole daily-log form as plain data, separated from widgets so it can
/// round-trip through three sources with one code path:
///  - a SharedPreferences draft (kill the app mid-form, come back, continue)
///  - an already-submitted log (edit today / view-what-I-sent)
///  - yesterday's log (the one-tap "same as yesterday" prefill)
class DailyLogFormState {
  // D1: trips — {mode, distance_km, occupancy}
  List<Map<String, dynamic>> trips = [];

  // D2: electricity
  String electricityLevel = 'typical';
  int acHours = 0;
  int acSizeTon = 2;
  int acSeer = 16;
  int washCycles = 0;
  int dishwasherCycles = 0;
  int dryerHeatPumpCycles = 0;
  int dryerVentedCycles = 0;

  // D3: home fuels — fuelType -> {amount, unit}
  Map<String, Map<String, dynamic>> homeFuels = {};

  // D4: meals
  int mealsToday = 3;
  bool dietDifferentToday = false;
  String? dietOverride;

  // D5/D6: events
  List<Map<String, dynamic>> flights = [];
  List<Map<String, dynamic>> hotels = [];

  // D7: water
  String waterLevel = 'typical';

  /// True when the user hasn't entered anything beyond the defaults —
  /// used to decide whether "same as yesterday" may overwrite the form.
  bool get isPristine =>
      trips.isEmpty &&
      electricityLevel == 'typical' &&
      acHours == 0 &&
      washCycles == 0 &&
      dishwasherCycles == 0 &&
      dryerHeatPumpCycles == 0 &&
      dryerVentedCycles == 0 &&
      homeFuels.isEmpty &&
      !dietDifferentToday &&
      flights.isEmpty &&
      hotels.isEmpty &&
      waterLevel == 'typical';

  /// Trips the old submit silently threw away: a mode with no distance, or
  /// a distance with no mode. (Fully blank rows are just ignored.)
  List<int> get incompleteTripIndexes {
    final result = <int>[];
    for (var i = 0; i < trips.length; i++) {
      final mode = (trips[i]['mode'] as String?) ?? '';
      final km = (trips[i]['distance_km'] as num?)?.toDouble() ?? 0;
      if ((mode.isEmpty) != (km <= 0)) result.add(i);
    }
    return result;
  }

  void removeIncompleteTrips() {
    final drop = incompleteTripIndexes.toSet();
    final kept = <Map<String, dynamic>>[];
    for (var i = 0; i < trips.length; i++) {
      if (!drop.contains(i)) kept.add(trips[i]);
    }
    trips = kept;
  }

  /// The v2 submit body (identical shape to what 3.6.2 sent).
  Map<String, dynamic> toRequestBody(String date, String tz) {
    return {
      'date': date,
      'tz': tz,
      'trips': trips
          .where((t) =>
              ((t['mode'] as String?) ?? '').isNotEmpty &&
              ((t['distance_km'] as num?) ?? 0) > 0)
          .toList(),
      'electricity': {
        'overallLevel': electricityLevel,
        if (acHours > 0)
          'ac': {'hours': acHours, 'sizeTon': acSizeTon, 'seer': acSeer},
        if (washCycles > 0 ||
            dishwasherCycles > 0 ||
            dryerHeatPumpCycles > 0 ||
            dryerVentedCycles > 0)
          'appliances': {
            'washCycles': washCycles,
            'dishwasherCycles': dishwasherCycles,
            'dryerHeatPump': dryerHeatPumpCycles,
            'dryerVented': dryerVentedCycles,
          },
      },
      if (homeFuels.isNotEmpty) 'homeFuels': homeFuels,
      'meals': {
        'count': mealsToday,
        if (dietDifferentToday && dietOverride != null)
          'dietOverride': dietOverride,
      },
      if (flights.isNotEmpty)
        'flights': flights
            .map((f) => {...f, 'count': (f['count'] as int?) ?? 1})
            .toList(),
      if (hotels.isNotEmpty)
        'hotels': hotels
            .map((h) => {...h, 'nights': (h['nights'] as int?) ?? 1})
            .toList(),
      'water': {'level': waterLevel},
    };
  }

  Map<String, dynamic> toDraftJson() => {
        'trips': trips,
        'electricityLevel': electricityLevel,
        'acHours': acHours,
        'acSizeTon': acSizeTon,
        'acSeer': acSeer,
        'washCycles': washCycles,
        'dishwasherCycles': dishwasherCycles,
        'dryerHeatPumpCycles': dryerHeatPumpCycles,
        'dryerVentedCycles': dryerVentedCycles,
        'homeFuels': homeFuels,
        'mealsToday': mealsToday,
        'dietDifferentToday': dietDifferentToday,
        'dietOverride': dietOverride,
        'flights': flights,
        'hotels': hotels,
        'waterLevel': waterLevel,
      };

  void applyDraftJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> mapList(dynamic v) => (v as List? ?? [])
        .whereType<Map>()
        .map((e) => e.map((k, val) => MapEntry(k.toString(), val)))
        .toList();

    trips = mapList(json['trips']);
    electricityLevel = json['electricityLevel'] as String? ?? 'typical';
    acHours = json['acHours'] as int? ?? 0;
    acSizeTon = json['acSizeTon'] as int? ?? 2;
    acSeer = json['acSeer'] as int? ?? 16;
    washCycles = json['washCycles'] as int? ?? 0;
    dishwasherCycles = json['dishwasherCycles'] as int? ?? 0;
    dryerHeatPumpCycles = json['dryerHeatPumpCycles'] as int? ?? 0;
    dryerVentedCycles = json['dryerVentedCycles'] as int? ?? 0;
    homeFuels = (json['homeFuels'] as Map? ?? {}).map((k, v) => MapEntry(
        k.toString(),
        (v as Map).map((k2, v2) => MapEntry(k2.toString(), v2))));
    mealsToday = json['mealsToday'] as int? ?? 3;
    dietDifferentToday = json['dietDifferentToday'] as bool? ?? false;
    dietOverride = json['dietOverride'] as String?;
    flights = mapList(json['flights']);
    hotels = mapList(json['hotels']);
    waterLevel = json['waterLevel'] as String? ?? 'typical';
  }

  /// Prefill from a stored log. [includeEvents] is true when editing that
  /// day (flights/hotels belong to it) and false for "same as yesterday" —
  /// copying yesterday's flight into today would double-count it.
  void prefillFromLog(DailyLogDataV2 data, {required bool includeEvents}) {
    trips = data.trips
        .map((t) => {
              'mode': t.mode,
              'distance_km': t.distanceKm,
              'occupancy': t.occupancy ?? 1,
            })
        .toList();

    electricityLevel = data.electricity.overallLevel;
    acHours = data.electricity.ac?.hours ?? 0;
    acSizeTon = data.electricity.ac?.sizeTon ?? 2;
    acSeer = data.electricity.ac?.seer ?? 16;
    washCycles = data.electricity.appliances?.washCycles ?? 0;
    dishwasherCycles = data.electricity.appliances?.dishwasherCycles ?? 0;
    dryerHeatPumpCycles = data.electricity.appliances?.dryerHeatPump ?? 0;
    dryerVentedCycles = data.electricity.appliances?.dryerVented ?? 0;

    homeFuels = {};
    data.homeFuels?.forEach((fuel, use) {
      if (use.amount > 0) {
        homeFuels[fuel] = {'amount': use.amount, 'unit': use.unit};
      }
    });

    mealsToday = data.meals.count;
    dietOverride = data.meals.dietOverride;
    dietDifferentToday = data.meals.dietOverride != null;

    if (includeEvents) {
      flights = data.flights
          .map((f) => {
                'flightType': f.flightType,
                'cabinClass': f.cabinClass,
                'count': f.count,
              })
          .toList();
      hotels = data.hotels
          .map((h) => {
                'country': h.country,
                'peopleInRoom': h.peopleInRoom,
                'nights': h.nights,
              })
          .toList();
    } else {
      flights = [];
      hotels = [];
    }

    waterLevel = data.water.level;
  }
}

/// Draft persistence: kill the app mid-form, reopen, continue. One draft at
/// a time, tagged with the day it was for — a stale draft for a previous
/// day is discarded rather than restored onto the wrong date.
class DailyLogDraftStore {
  static const _key = 'daily_log_draft_v1';

  static Future<void> save(String date, DailyLogFormState state) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        json.encode({
          'date': date,
          'savedAt': DateTime.now().toIso8601String(),
          'form': state.toDraftJson(),
        }),
      );
    } catch (_) {
      // Draft saving must never break the form.
    }
  }

  /// Returns the draft's form JSON if one exists for [date], else null.
  static Future<Map<String, dynamic>?> loadFor(String date) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      final decoded = json.decode(raw) as Map<String, dynamic>;
      if (decoded['date'] != date) return null;
      return (decoded['form'] as Map).cast<String, dynamic>();
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}
