// models/ai_tip_models.dart

class AiTip {
  final String title;
  final String message;
  final String category;
  final String impact;
  final String estimatedCO2Reduction;
  final List<String> actionSteps;
  final String whyItMatters;
  final String difficulty;
  final String timeRequired;
  final String personalizedReason;
  final String? id;
  final DateTime? generatedAt;
  final String? source;

  AiTip({
    required this.title,
    required this.message,
    required this.category,
    required this.impact,
    required this.estimatedCO2Reduction,
    required this.actionSteps,
    required this.whyItMatters,
    required this.difficulty,
    required this.timeRequired,
    required this.personalizedReason,
    this.id,
    this.generatedAt,
    this.source,
  });

  factory AiTip.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic dateValue) {
      if (dateValue == null) return null;
      
      // Handle Firestore timestamp format
      if (dateValue is Map && dateValue.containsKey('_seconds')) {
        final seconds = dateValue['_seconds'] as int;
        final nanoseconds = (dateValue['_nanoseconds'] as int?) ?? 0;
        return DateTime.fromMillisecondsSinceEpoch(
          seconds * 1000 + (nanoseconds / 1000000).round()
        );
      }
      
      // Handle ISO string format
      if (dateValue is String) {
        try {
          return DateTime.parse(dateValue);
        } catch (e) {
          return null;
        }
      }
      
      return null;
    }

    return AiTip(
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      category: json['category'] ?? '',
      impact: json['impact'] ?? '',
      estimatedCO2Reduction: json['estimatedCO2Reduction'] ?? '',
      actionSteps: List<String>.from(json['actionSteps'] ?? []),
      whyItMatters: json['whyItMatters'] ?? '',
      difficulty: json['difficulty'] ?? '',
      timeRequired: json['timeRequired'] ?? '',
      personalizedReason: json['personalizedReason'] ?? '',
      id: json['id'],
      generatedAt: parseDate(json['generatedAt']),
      source: json['source'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'message': message,
      'category': category,
      'impact': impact,
      'estimatedCO2Reduction': estimatedCO2Reduction,
      'actionSteps': actionSteps,
      'whyItMatters': whyItMatters,
      'difficulty': difficulty,
      'timeRequired': timeRequired,
      'personalizedReason': personalizedReason,
      if (id != null) 'id': id,
      if (generatedAt != null) 'generatedAt': generatedAt!.toIso8601String(),
      if (source != null) 'source': source,
    };
  }
}

class BasedOnData {
  final DateTime? onboardingDate;
  final int dailyLogsCount;
  final DateTime? analysisDate;
  final double? carbonBaseline;

  BasedOnData({
    this.onboardingDate,
    required this.dailyLogsCount,
    this.analysisDate,
    this.carbonBaseline,
  });

  factory BasedOnData.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic dateValue) {
      if (dateValue == null) return null;
      
      // Handle Firestore timestamp format
      if (dateValue is Map && dateValue.containsKey('_seconds')) {
        final seconds = dateValue['_seconds'] as int;
        final nanoseconds = (dateValue['_nanoseconds'] as int?) ?? 0;
        return DateTime.fromMillisecondsSinceEpoch(
          seconds * 1000 + (nanoseconds / 1000000).round()
        );
      }
      
      // Handle ISO string format
      if (dateValue is String) {
        try {
          return DateTime.parse(dateValue);
        } catch (e) {
          return null;
        }
      }
      
      return null;
    }

    return BasedOnData(
      onboardingDate: parseDate(json['onboardingDate']),
      dailyLogsCount: json['dailyLogsCount'] ?? 0,
      analysisDate: parseDate(json['analysisDate']),
      carbonBaseline: json['carbonBaseline']?.toDouble(),
    );
  }
}

class AiTipResponse {
  final bool success;
  final String message;
  final DateTime timestamp;
  final AiTip tip;
  final String tipId;
  final BasedOnData? basedOnData;
  final DateTime? generatedAt; // This can be Firestore timestamp too
  final bool? isNew;

  AiTipResponse({
    required this.success,
    required this.message,
    required this.timestamp,
    required this.tip,
    required this.tipId,
    this.basedOnData,
    this.generatedAt,
    this.isNew,
  });

  factory AiTipResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    
    DateTime? parseDate(dynamic dateValue) {
      if (dateValue == null) return null;
      
      // Handle Firestore timestamp format
      if (dateValue is Map && dateValue.containsKey('_seconds')) {
        final seconds = dateValue['_seconds'] as int;
        final nanoseconds = (dateValue['_nanoseconds'] as int?) ?? 0;
        return DateTime.fromMillisecondsSinceEpoch(
          seconds * 1000 + (nanoseconds / 1000000).round()
        );
      }
      
      // Handle ISO string format
      if (dateValue is String) {
        try {
          return DateTime.parse(dateValue);
        } catch (e) {
          return null;
        }
      }
      
      return null;
    }
    
    return AiTipResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      timestamp: json['timestamp'] != null 
          ? DateTime.parse(json['timestamp']) 
          : DateTime.now(),
      tip: AiTip.fromJson(data['tip']),
      tipId: data['tipId'] ?? '',
      basedOnData: data['basedOnData'] != null 
          ? BasedOnData.fromJson(data['basedOnData']) 
          : null,
      generatedAt: parseDate(data['generatedAt']),
      isNew: data['isNew'],
    );
  }
}