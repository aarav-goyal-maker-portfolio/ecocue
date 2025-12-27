import 'dart:convert';
import 'package:ecohealth/services/token_manager.dart';
import 'package:http/http.dart' as http;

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
  final double diet;
  final double transport;
  final double lifestyle;

  CarbonBreakdown({
    required this.electricity,
    required this.diet,
    required this.transport,
    required this.lifestyle,
  });

  factory CarbonBreakdown.fromJson(Map<String, dynamic> json) {
    return CarbonBreakdown(
      electricity: (json['electricity'] ?? 0).toDouble(),
      diet: (json['diet'] ?? 0).toDouble(),
      transport: (json['transport'] ?? 0).toDouble(),
      lifestyle: (json['lifestyle'] ?? 0).toDouble(),
    );
  }

  double get total => electricity + diet + transport + lifestyle;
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

  DailyLog({
    required this.date,
    required this.caloriesBurned,
    required this.aiTipId,
    required this.distance,
    required this.calculatedDailyCarbonFootprint,
    required this.carbonBreakdown,
    required this.steps,
    required this.dailyLogData,
  });

  factory DailyLog.fromJson(Map<String, dynamic> json) {
    return DailyLog(
      date: json['date'] ?? '',
      caloriesBurned: json['caloriesBurned'] ?? 0,
      aiTipId: json['aiTipId'] ?? '',
      distance: (json['distance'] ?? 0).toDouble(),
      calculatedDailyCarbonFootprint: (json['calculatedDailyCarbonFootprint'] ?? 0).toDouble(),
      carbonBreakdown: CarbonBreakdown.fromJson(json['carbonBreakdown'] ?? {}),
      steps: json['steps'] ?? 0,
      dailyLogData: DailyLogData.fromJson(json['dailyLogData'] ?? {}),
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

// Service Class
class WeeklySummaryService {
  static const String _baseUrl = 'https://bckn.bytespheredigital.com/api/daily-logs/weekly-summary';
  
  static WeeklySummary? _cachedSummary;
  static DateTime? _lastFetchTime;
  static const Duration _cacheValidDuration = Duration(minutes: 15);

  // Fetch weekly summary data
  static Future<WeeklySummary?> getWeeklySummary({bool forceRefresh = false}) async {
    try {
      // Return cached data if still valid and not forcing refresh
      if (!forceRefresh && 
          _cachedSummary != null && 
          _lastFetchTime != null && 
          DateTime.now().difference(_lastFetchTime!) < _cacheValidDuration) {
        return _cachedSummary;
      }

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
      );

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
    }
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
        Uri.parse('https://bckn.bytespheredigital.com/api/daily-logs/history?days=$days'),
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