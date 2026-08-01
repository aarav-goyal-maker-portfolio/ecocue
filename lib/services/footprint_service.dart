import 'dart:convert';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:ecohealth/services/api_service.dart';

// Data Models
class DateRange {
  final String from;
  final String to;

  DateRange({required this.from, required this.to});

  factory DateRange.fromJson(Map<String, dynamic> json) {
    return DateRange(
      from: json['from'],
      to: json['to'],
    );
  }
}

class AggregatedStats {
  final double totalCarbonFootprint;
  final double averageCarbonFootprint;
  final int totalSteps;
  final int averageSteps;
  final double totalDistance;
  final int totalCaloriesBurned;

  AggregatedStats({
    required this.totalCarbonFootprint,
    required this.averageCarbonFootprint,
    required this.totalSteps,
    required this.averageSteps,
    required this.totalDistance,
    required this.totalCaloriesBurned,
  });

  factory AggregatedStats.fromJson(Map<String, dynamic> json) {
    return AggregatedStats(
      totalCarbonFootprint: (json['totalCarbonFootprint'] ?? 0).toDouble(),
      averageCarbonFootprint: (json['averageCarbonFootprint'] ?? 0).toDouble(),
      totalSteps: json['totalSteps'] ?? 0,
      averageSteps: json['averageSteps'] ?? 0,
      totalDistance: (json['totalDistance'] ?? 0).toDouble(),
      totalCaloriesBurned: json['totalCaloriesBurned'] ?? 0,
    );
  }
}

class CarbonBreakdown {
  final double electricity;
  final double diet; // Legacy - maps to 'food' in v2
  final double transport;
  final double lifestyle;
  // New v2 fields
  final double homeFuels;
  final double food;
  final double flights;
  final double hotels;
  final double water;

  CarbonBreakdown({
    required this.electricity,
    required this.diet,
    required this.transport,
    required this.lifestyle,
    this.homeFuels = 0,
    this.food = 0,
    this.flights = 0,
    this.hotels = 0,
    this.water = 0,
  });

  factory CarbonBreakdown.fromJson(Map<String, dynamic> json) {
    // Support both v1 (diet) and v2 (food) field names
    final dietValue = (json['diet'] ?? json['food'] ?? 0).toDouble();
    final foodValue = (json['food'] ?? json['diet'] ?? 0).toDouble();

    return CarbonBreakdown(
      electricity: (json['electricity'] ?? 0).toDouble(),
      diet: dietValue,
      transport: (json['transport'] ?? 0).toDouble(),
      lifestyle: (json['lifestyle'] ?? 0).toDouble(),
      homeFuels: (json['homeFuels'] ?? 0).toDouble(),
      food: foodValue,
      flights: (json['flights'] ?? 0).toDouble(),
      hotels: (json['hotels'] ?? 0).toDouble(),
      water: (json['water'] ?? 0).toDouble(),
    );
  }

  double get total => electricity + transport + lifestyle + homeFuels + food + flights + hotels + water;

  // Check if this is v2 format (has new fields populated)
  bool get isV2Format => homeFuels > 0 || flights > 0 || hotels > 0 || water > 0 || food > 0;
}

class ElectricityData {
  final List<String> appliances;
  final String acHours;
  final bool workedFromHome;

  ElectricityData({
    required this.appliances,
    required this.acHours,
    required this.workedFromHome,
  });

  factory ElectricityData.fromJson(Map<String, dynamic> json) {
    return ElectricityData(
      appliances: List<String>.from(json['appliances'] ?? []),
      acHours: json['acHours'] ?? '',
      workedFromHome: json['workedFromHome'] ?? false,
    );
  }
}

class DietData {
  final int meatMeals;
  final int mealsToday;
  final bool ateOutside;

  DietData({
    required this.meatMeals,
    required this.mealsToday,
    required this.ateOutside,
  });

  factory DietData.fromJson(Map<String, dynamic> json) {
    return DietData(
      meatMeals: json['meatMeals'] ?? 0,
      mealsToday: json['mealsToday'] ?? 0,
      ateOutside: json['ateOutside'] ?? false,
    );
  }
}

class TransportData {
  final String primaryMode;
  final String totalDistance;

  TransportData({
    required this.primaryMode,
    required this.totalDistance,
  });

  factory TransportData.fromJson(Map<String, dynamic> json) {
    return TransportData(
      primaryMode: json['primaryMode'] ?? '',
      totalDistance: json['totalDistance'] ?? '',
    );
  }
}

class LifestyleData {
  final bool wasteSegregation;
  final String screenTime;
  final bool onlineOrders;

  LifestyleData({
    required this.wasteSegregation,
    required this.screenTime,
    required this.onlineOrders,
  });

  factory LifestyleData.fromJson(Map<String, dynamic> json) {
    return LifestyleData(
      wasteSegregation: json['wasteSegregation'] ?? false,
      screenTime: json['screenTime'] ?? '',
      onlineOrders: json['onlineOrders'] ?? false,
    );
  }
}

// ============================================
// NEW V2 DATA MODELS
// ============================================

/// Trip data for v2 API
class TripData {
  final String mode;
  final double distanceKm;
  final int? occupancy;

  TripData({
    required this.mode,
    required this.distanceKm,
    this.occupancy,
  });

  factory TripData.fromJson(Map<String, dynamic> json) {
    return TripData(
      mode: json['mode'] ?? '',
      distanceKm: (json['distance_km'] ?? json['distanceKm'] ?? 0).toDouble(),
      occupancy: json['occupancy'],
    );
  }

  Map<String, dynamic> toJson() => {
    'mode': mode,
    'distance_km': distanceKm,
    if (occupancy != null) 'occupancy': occupancy,
  };

  String get modeDisplayName {
    const modeNames = {
      'car': 'Car',
      'taxi': 'Taxi',
      'bus': 'Bus',
      'metro': 'Metro',
      'train': 'Train',
      'tram': 'Tram',
      'e_bike': 'E-Bike',
      'e_scooter': 'E-Scooter',
      'walk': 'Walk',
      'bike': 'Bicycle',
    };
    return modeNames[mode.toLowerCase()] ?? mode;
  }
}

/// AC details for v2 API
class ACData {
  final int hours;
  final int sizeTon;
  final int seer;

  ACData({
    required this.hours,
    this.sizeTon = 2,
    this.seer = 16,
  });

  factory ACData.fromJson(Map<String, dynamic> json) {
    return ACData(
      hours: json['hours'] ?? 0,
      sizeTon: json['sizeTon'] ?? 2,
      seer: json['seer'] ?? 16,
    );
  }

  Map<String, dynamic> toJson() => {
    'hours': hours,
    'sizeTon': sizeTon,
    'seer': seer,
  };
}

/// Appliance cycles for v2 API
class ApplianceCyclesData {
  final int washCycles;
  final int dishwasherCycles;
  final int dryerHeatPump;
  final int dryerVented;

  ApplianceCyclesData({
    this.washCycles = 0,
    this.dishwasherCycles = 0,
    this.dryerHeatPump = 0,
    this.dryerVented = 0,
  });

  factory ApplianceCyclesData.fromJson(Map<String, dynamic> json) {
    return ApplianceCyclesData(
      washCycles: json['washCycles'] ?? 0,
      dishwasherCycles: json['dishwasherCycles'] ?? 0,
      dryerHeatPump: json['dryerHeatPump'] ?? 0,
      dryerVented: json['dryerVented'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'washCycles': washCycles,
    'dishwasherCycles': dishwasherCycles,
    'dryerHeatPump': dryerHeatPump,
    'dryerVented': dryerVented,
  };
}

/// Electricity data for v2 API
class ElectricityDataV2 {
  final String overallLevel; // 'low', 'typical', 'high'
  final ACData? ac;
  final ApplianceCyclesData? appliances;

  ElectricityDataV2({
    required this.overallLevel,
    this.ac,
    this.appliances,
  });

  factory ElectricityDataV2.fromJson(Map<String, dynamic> json) {
    return ElectricityDataV2(
      overallLevel: json['overallLevel'] ?? 'typical',
      ac: json['ac'] != null ? ACData.fromJson(json['ac']) : null,
      appliances: json['appliances'] != null ? ApplianceCyclesData.fromJson(json['appliances']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'overallLevel': overallLevel,
    if (ac != null) 'ac': ac!.toJson(),
    if (appliances != null) 'appliances': appliances!.toJson(),
  };
}

/// Home fuel entry for v2 API
class HomeFuelData {
  final String fuelType;
  final double amount;
  final String unit;

  HomeFuelData({
    required this.fuelType,
    required this.amount,
    required this.unit,
  });

  factory HomeFuelData.fromJson(String fuelType, Map<String, dynamic> json) {
    return HomeFuelData(
      fuelType: fuelType,
      amount: (json['amount'] ?? 0).toDouble(),
      unit: json['unit'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'amount': amount,
    'unit': unit,
  };
}

/// Meals data for v2 API
class MealsDataV2 {
  final int count;
  final String? dietOverride;

  MealsDataV2({
    required this.count,
    this.dietOverride,
  });

  factory MealsDataV2.fromJson(Map<String, dynamic> json) {
    return MealsDataV2(
      count: json['count'] ?? 3,
      dietOverride: json['dietOverride'],
    );
  }

  Map<String, dynamic> toJson() => {
    'count': count,
    if (dietOverride != null) 'dietOverride': dietOverride,
  };
}

/// Flight data for v2 API
class FlightData {
  final String flightType; // 'short', 'medium', 'long'
  final String cabinClass; // 'economy', 'premium_economy', 'business', 'first'
  final int count;

  FlightData({
    required this.flightType,
    required this.cabinClass,
    required this.count,
  });

  factory FlightData.fromJson(Map<String, dynamic> json) {
    return FlightData(
      flightType: json['flightType'] ?? 'short',
      cabinClass: json['cabinClass'] ?? 'economy',
      count: json['count'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'flightType': flightType,
    'cabinClass': cabinClass,
    'count': count,
  };

  String get flightTypeDisplayName {
    const names = {
      'short': 'Short (1-3 hrs)',
      'medium': 'Medium (4-7 hrs)',
      'long': 'Long (8+ hrs)',
    };
    return names[flightType] ?? flightType;
  }

  String get cabinClassDisplayName {
    const names = {
      'economy': 'Economy',
      'premium_economy': 'Premium Economy',
      'business': 'Business',
      'first': 'First',
    };
    return names[cabinClass] ?? cabinClass;
  }
}

/// Hotel data for v2 API
class HotelData {
  final int nights;
  final String country;
  final int peopleInRoom;

  HotelData({
    required this.nights,
    required this.country,
    required this.peopleInRoom,
  });

  factory HotelData.fromJson(Map<String, dynamic> json) {
    return HotelData(
      nights: json['nights'] ?? 0,
      country: json['country'] ?? '',
      peopleInRoom: json['peopleInRoom'] ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
    'nights': nights,
    'country': country,
    'peopleInRoom': peopleInRoom,
  };
}

/// Water data for v2 API
class WaterData {
  final String level; // 'low', 'typical', 'high'

  WaterData({required this.level});

  factory WaterData.fromJson(Map<String, dynamic> json) {
    return WaterData(level: json['level'] ?? 'typical');
  }

  Map<String, dynamic> toJson() => {'level': level};
}

/// V2 Daily Log Data structure
class DailyLogDataV2 {
  final List<TripData> trips;
  final ElectricityDataV2 electricity;
  final Map<String, HomeFuelData>? homeFuels;
  final MealsDataV2 meals;
  final List<FlightData> flights;
  final List<HotelData> hotels;
  final WaterData water;

  DailyLogDataV2({
    required this.trips,
    required this.electricity,
    this.homeFuels,
    required this.meals,
    required this.flights,
    required this.hotels,
    required this.water,
  });

  factory DailyLogDataV2.fromJson(Map<String, dynamic> json) {
    // Parse home fuels map
    Map<String, HomeFuelData>? homeFuelsMap;
    if (json['homeFuels'] != null && json['homeFuels'] is Map) {
      homeFuelsMap = {};
      (json['homeFuels'] as Map).forEach((key, value) {
        if (value is Map<String, dynamic>) {
          homeFuelsMap![key.toString()] = HomeFuelData.fromJson(key.toString(), value);
        }
      });
    }

    return DailyLogDataV2(
      trips: (json['trips'] as List?)?.map((t) => TripData.fromJson(t)).toList() ?? [],
      electricity: ElectricityDataV2.fromJson(json['electricity'] ?? {}),
      homeFuels: homeFuelsMap,
      meals: MealsDataV2.fromJson(json['meals'] ?? {}),
      flights: (json['flights'] as List?)?.map((f) => FlightData.fromJson(f)).toList() ?? [],
      hotels: (json['hotels'] as List?)?.map((h) => HotelData.fromJson(h)).toList() ?? [],
      water: WaterData.fromJson(json['water'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    Map<String, dynamic>? homeFuelsJson;
    if (homeFuels != null) {
      homeFuelsJson = {};
      homeFuels!.forEach((key, value) {
        homeFuelsJson![key] = value.toJson();
      });
    }

    return {
      'trips': trips.map((t) => t.toJson()).toList(),
      'electricity': electricity.toJson(),
      if (homeFuelsJson != null) 'homeFuels': homeFuelsJson,
      'meals': meals.toJson(),
      'flights': flights.map((f) => f.toJson()).toList(),
      'hotels': hotels.map((h) => h.toJson()).toList(),
      'water': water.toJson(),
    };
  }
}

// ============================================
// END OF NEW V2 DATA MODELS
// ============================================

class DailyLogData {
  final ElectricityData electricity;
  final DietData diet;
  final TransportData transport;
  final LifestyleData lifestyle;

  DailyLogData({
    required this.electricity,
    required this.diet,
    required this.transport,
    required this.lifestyle,
  });

  factory DailyLogData.fromJson(Map<String, dynamic> json) {
    return DailyLogData(
      electricity: ElectricityData.fromJson(json['electricity'] ?? {}),
      diet: DietData.fromJson(json['diet'] ?? {}),
      transport: TransportData.fromJson(json['transport'] ?? {}),
      lifestyle: LifestyleData.fromJson(json['lifestyle'] ?? {}),
    );
  }
}

class DailyLog {
  final String date;
  final int caloriesBurned;
  final String aiTipId;
  final double distance;
  final double calculatedDailyCarbonFootprint;
  final CarbonBreakdown carbonBreakdown;
  final int steps;
  final DailyLogData dailyLogData;
  final int apiVersion;
  // V2 data (null if v1 format)
  final DailyLogDataV2? dailyLogDataV2;

  DailyLog({
    required this.date,
    required this.caloriesBurned,
    required this.aiTipId,
    required this.distance,
    required this.calculatedDailyCarbonFootprint,
    required this.carbonBreakdown,
    required this.steps,
    required this.dailyLogData,
    this.apiVersion = 1,
    this.dailyLogDataV2,
  });

  /// Check if this log uses v2 format
  bool get isV2Format => apiVersion >= 2 || dailyLogDataV2 != null;

  factory DailyLog.fromJson(Map<String, dynamic> json) {
    final version = json['apiVersion'] ?? 1;
    final dailyLogDataJson = json['dailyLogData'] ?? {};

    // Check if dailyLogData has v2 structure (has 'trips' array)
    final hasV2Structure = dailyLogDataJson['trips'] != null;

    DailyLogDataV2? v2Data;
    DailyLogData v1Data;

    if (hasV2Structure || version >= 2) {
      // Parse as V2
      v2Data = DailyLogDataV2.fromJson(dailyLogDataJson);
      // Create empty v1 data for backwards compatibility
      v1Data = DailyLogData(
        electricity: ElectricityData(appliances: [], acHours: '', workedFromHome: false),
        diet: DietData(meatMeals: 0, mealsToday: v2Data.meals.count, ateOutside: false),
        transport: TransportData(primaryMode: v2Data.trips.isNotEmpty ? v2Data.trips.first.mode : '', totalDistance: ''),
        lifestyle: LifestyleData(wasteSegregation: false, screenTime: '', onlineOrders: false),
      );
    } else {
      // Parse as V1
      v1Data = DailyLogData.fromJson(dailyLogDataJson);
    }

    return DailyLog(
      date: json['date'] ?? '',
      caloriesBurned: json['caloriesBurned'] ?? 0,
      aiTipId: json['aiTipId'] ?? '',
      distance: (json['distance'] ?? 0).toDouble(),
      calculatedDailyCarbonFootprint: (json['calculatedDailyCarbonFootprint'] ?? 0).toDouble(),
      carbonBreakdown: CarbonBreakdown.fromJson(json['carbonBreakdown'] ?? {}),
      steps: json['steps'] ?? 0,
      dailyLogData: v1Data,
      apiVersion: version,
      dailyLogDataV2: v2Data,
    );
  }
}

class WeeklySummary {
  final DateRange dateRange;
  final int totalDays;
  final int daysWithCarbonData;
  final AggregatedStats aggregatedStats;
  final List<DailyLog> dailyLogs;
  final String message;

  WeeklySummary({
    required this.dateRange,
    required this.totalDays,
    required this.daysWithCarbonData,
    required this.aggregatedStats,
    required this.dailyLogs,
    required this.message,
  });

  factory WeeklySummary.fromJson(Map<String, dynamic> json) {
    return WeeklySummary(
      dateRange: DateRange.fromJson(json['dateRange'] ?? {}),
      totalDays: json['totalDays'] ?? 0,
      daysWithCarbonData: json['daysWithCarbonData'] ?? 0,
      aggregatedStats: AggregatedStats.fromJson(json['aggregatedStats'] ?? {}),
      dailyLogs: (json['dailyLogs'] as List?)
          ?.map((log) => DailyLog.fromJson(log))
          .toList() ?? [],
      message: json['message'] ?? '',
    );
  }

  // Helper methods for easy data access
  List<DailyLog> get past7Days {
    if (dailyLogs.length <= 7) return dailyLogs;
    return dailyLogs.take(7).toList();
  }

  double get totalWeeklyCarbonFootprint {
    return past7Days.fold(0.0, (sum, log) => sum + log.calculatedDailyCarbonFootprint);
  }

  double get averageWeeklyCarbonFootprint {
    final logs = past7Days;
    if (logs.isEmpty) return 0.0;
    return totalWeeklyCarbonFootprint / logs.length;
  }

  // Get breakdown totals for the week
  CarbonBreakdown get weeklyBreakdownTotals {
    double electricity = 0, diet = 0, transport = 0, lifestyle = 0;
    
    for (var log in past7Days) {
      electricity += log.carbonBreakdown.electricity;
      diet += log.carbonBreakdown.diet;
      transport += log.carbonBreakdown.transport;
      lifestyle += log.carbonBreakdown.lifestyle;
    }

    return CarbonBreakdown(
      electricity: electricity,
      diet: diet,
      transport: transport,
      lifestyle: lifestyle,
    );
  }

  // Get average breakdown for the week
  CarbonBreakdown get weeklyBreakdownAverages {
    final totals = weeklyBreakdownTotals;
    final count = past7Days.length;
    
    if (count == 0) {
      return CarbonBreakdown(electricity: 0, diet: 0, transport: 0, lifestyle: 0);
    }

    return CarbonBreakdown(
      electricity: totals.electricity / count,
      diet: totals.diet / count,
      transport: totals.transport / count,
      lifestyle: totals.lifestyle / count,
    );
  }

  // Get daily log by date
  DailyLog? getDailyLogByDate(String date) {
    try {
      return dailyLogs.firstWhere((log) => log.date == date);
    } catch (e) {
      return null;
    }
  }

  // Get logs sorted by date (most recent first)
  List<DailyLog> get dailyLogsSorted {
    var logs = List<DailyLog>.from(dailyLogs);
    logs.sort((a, b) => b.date.compareTo(a.date));
    return logs;
  }
}

// Baseline Footprint Cache (from onboarding survey)
class BaselineFootprintCache {
  static double? _cachedFootprint;
  static Map<String, dynamic>? _cachedFullData;
  static DateTime? _lastFetchTime;
  static const Duration _cacheValidDuration = Duration(minutes: 30);
  static bool _isFetching = false;

  /// Get cached baseline footprint (returns null if not cached)
  static double? get cachedFootprint => _cachedFootprint;

  /// Get full cached carbon profile data
  static Map<String, dynamic>? get cachedFullData => _cachedFullData;

  /// Check if cache is still valid
  static bool get isCacheFresh {
    return _cachedFootprint != null &&
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!) < _cacheValidDuration;
  }

  /// Fetch and cache baseline footprint from API
  static Future<double?> fetchAndCache({bool forceRefresh = false}) async {
    // Return cached if fresh and not forcing refresh
    if (!forceRefresh && isCacheFresh) {
      return _cachedFootprint;
    }

    // Prevent duplicate fetches
    if (_isFetching) {
      // Wait for ongoing fetch to complete
      await Future.delayed(const Duration(milliseconds: 100));
      return _cachedFootprint;
    }

    _isFetching = true;
    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        _isFetching = false;
        return null;
      }

      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/api/onboarding/carbon-profile'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // API returns totalCarbonFootprint directly in the response
        _cachedFullData = data;
        _cachedFootprint = (data['totalCarbonFootprint'] ?? 0).toDouble();
        _lastFetchTime = DateTime.now();
      }
    } catch (e) {
      // Silently fail - dashboard will retry if needed
    } finally {
      _isFetching = false;
    }

    return _cachedFootprint;
  }

  /// Clear cache (on logout)
  static void clearCache() {
    _cachedFootprint = null;
    _cachedFullData = null;
    _lastFetchTime = null;
  }
}

// Service Class
class WeeklySummaryService {
  static const String _baseUrl = '${ApiService.baseUrl}/api/daily-logs/weekly-summary';

  static WeeklySummary? _cachedSummary;
  static DateTime? _lastFetchTime;
  static const Duration _cacheValidDuration = Duration(minutes: 15);
  static Future<WeeklySummary?>? _inFlightFetch;

  // Fetch weekly summary data
  static Future<WeeklySummary?> getWeeklySummary({bool forceRefresh = false}) async {
    // Return cached data if still valid and not forcing refresh
    if (!forceRefresh &&
        _cachedSummary != null &&
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!) < _cacheValidDuration) {
      return _cachedSummary;
    }

    // Deduplicate concurrent fetches (splash + dashboard)
    final inFlight = _inFlightFetch;
    if (inFlight != null) {
      return inFlight;
    }

    _inFlightFetch = () async {
      try {
        // Get access token (you'll need to import your TokenManager)
        final token = await TokenManager.getValidAccessToken();

        if (token == null) {
          print('WeeklySummaryService: No valid access token');
          return null;
        }

        final response = await http.get(
          Uri.parse(_baseUrl),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final jsonData = json.decode(response.body);
          _cachedSummary = WeeklySummary.fromJson(jsonData['weeklySummary']);
          _lastFetchTime = DateTime.now();
          return _cachedSummary;
        } else {
          print('WeeklySummaryService: API call failed with status ${response.statusCode}');
          print('Response body: ${response.body}');
          return null;
        }
      } catch (e) {
        print('WeeklySummaryService: Error fetching weekly summary: $e');
        return null;
      } finally {
        _inFlightFetch = null;
      }
    }();

    return await _inFlightFetch!;
  }

  // Get specific day's data
  static Future<DailyLog?> getDailyLog(String date) async {
    final summary = await getWeeklySummary();
    return summary?.getDailyLogByDate(date);
  }

  // Get past 7 days data
  static Future<List<DailyLog>> getPast7Days() async {
    final summary = await getWeeklySummary();
    return summary?.past7Days ?? [];
  }

  // Get total carbon footprint for the week
  static Future<double> getWeeklyTotalCarbonFootprint() async {
    final summary = await getWeeklySummary();
    return summary?.totalWeeklyCarbonFootprint ?? 0.0;
  }

  // Get average daily carbon footprint for the week
  static Future<double> getWeeklyAverageCarbonFootprint() async {
    final summary = await getWeeklySummary();
    return summary?.averageWeeklyCarbonFootprint ?? 0.0;
  }

  // Get weekly breakdown totals
  static Future<CarbonBreakdown?> getWeeklyBreakdownTotals() async {
    final summary = await getWeeklySummary();
    return summary?.weeklyBreakdownTotals;
  }

  // Get weekly breakdown averages
  static Future<CarbonBreakdown?> getWeeklyBreakdownAverages() async {
    final summary = await getWeeklySummary();
    return summary?.weeklyBreakdownAverages;
  }

  // Get aggregated stats
  static Future<AggregatedStats?> getAggregatedStats() async {
    final summary = await getWeeklySummary();
    return summary?.aggregatedStats;
  }

  // Clear cache (useful for logout or manual refresh)
  static void clearCache() {
    _cachedSummary = null;
    _lastFetchTime = null;
  }

  // Call this when user signs out
  static void onUserSignOut() {
    clearCache();
  }

  // Check if data is fresh
  static bool get isCacheFresh {
    return _cachedSummary != null && 
           _lastFetchTime != null && 
           DateTime.now().difference(_lastFetchTime!) < _cacheValidDuration;
  }

  // Get cached data without making API call
  static WeeklySummary? get cachedSummary => _cachedSummary;

  // Get log history for specified number of days (default 30, max 90)
  static Future<List<DailyLog>> getLogHistory({int days = 30}) async {
    try {
      final token = await TokenManager.getValidAccessToken();

      if (token == null) {
        return [];
      }

      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/api/daily-logs/history?days=$days'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final logs = (jsonData['dailyLogs'] as List?)
            ?.map((log) => DailyLog.fromJson(log))
            .toList() ?? [];
        return logs;
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }
}
