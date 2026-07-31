import 'package:flutter/material.dart';

import 'package:ecohealth/constants/country_co2e_averages.dart';

/// ONE verdict implementation for both result pages (auth + guest),
/// replacing the duplicated below/above-country-average logic that rated
/// nearly everyone "Below Average" (national inventories include industry,
/// freight and public services — they are not personal footprints).
///
/// The verdict is driven by the global climate target (~2.5 t CO₂e per
/// person per year), preferring the backend's methodology-v2 `verdict`
/// field and falling back to identical client-side bands for cached or
/// pre-v2 data.
class FootprintVerdict {
  final String band; // on_track | moderate | high | very_high
  final String label;
  final String emoji;
  final Color color;
  final IconData icon;
  final String detail;
  final double annualTonnes;
  final double globalTargetTonnes;

  const FootprintVerdict({
    required this.band,
    required this.label,
    required this.emoji,
    required this.color,
    required this.icon,
    required this.detail,
    required this.annualTonnes,
    required this.globalTargetTonnes,
  });

  static const _icons = {
    'on_track': Icons.eco_rounded,
    'moderate': Icons.public_rounded,
    'high': Icons.cloud_rounded,
    'very_high': Icons.warning_amber_rounded,
  };

  /// Parse the backend's verdict block; null if absent/malformed.
  static FootprintVerdict? fromServer(dynamic verdict) {
    if (verdict is! Map) return null;
    final band = verdict['band'] as String?;
    final label = verdict['label'] as String?;
    final annualTonnes = (verdict['annualTonnes'] as num?)?.toDouble();
    if (band == null || label == null || annualTonnes == null) return null;

    Color color = const Color(0xFF4CAF50);
    final hex = verdict['color'] as String?;
    if (hex != null && hex.startsWith('#') && hex.length == 7) {
      final parsed = int.tryParse(hex.substring(1), radix: 16);
      if (parsed != null) color = Color(0xFF000000 | parsed);
    }

    return FootprintVerdict(
      band: band,
      label: label,
      emoji: verdict['emoji'] as String? ?? '🌍',
      color: color,
      icon: _icons[band] ?? Icons.public_rounded,
      detail: verdict['detail'] as String? ?? label,
      annualTonnes: annualTonnes,
      globalTargetTonnes:
          (verdict['globalTargetTonnes'] as num?)?.toDouble() ?? 2.5,
    );
  }

  /// Client fallback with the SAME bands the backend uses, for cached or
  /// pre-methodology-v2 data. [dailyKg] is the daily footprint shown.
  factory FootprintVerdict.fromDailyKg(double dailyKg) {
    final annualTonnes =
        double.parse((dailyKg * 365 / 1000).toStringAsFixed(2));

    String band;
    String label;
    String emoji;
    Color color;
    if (annualTonnes <= 2.5) {
      band = 'on_track';
      label = 'On track with the global climate target';
      emoji = '🌱';
      color = const Color(0xFF4CAF50);
    } else if (annualTonnes <= 5) {
      band = 'moderate';
      label = 'Above the global target, below the world average';
      emoji = '🌍';
      color = const Color(0xFFFFC107);
    } else if (annualTonnes <= 10) {
      band = 'high';
      label = 'High footprint, over double the global target';
      emoji = '⚠️';
      color = const Color(0xFFFF9800);
    } else {
      band = 'very_high';
      label = 'Very high footprint, far beyond the global target';
      emoji = '🔥';
      color = const Color(0xFFF44336);
    }

    return FootprintVerdict(
      band: band,
      label: label,
      emoji: emoji,
      color: color,
      icon: _icons[band]!,
      detail:
          'Your estimated footprint is $annualTonnes t CO₂e/year. The global climate target is ~2.5 t per person per year by 2030; the world average is ~6.6 t.',
      annualTonnes: annualTonnes,
      globalTargetTonnes: 2.5,
    );
  }

  /// Server verdict when present, identical client bands otherwise.
  factory FootprintVerdict.resolve(dynamic serverVerdict, double dailyKg) =>
      fromServer(serverVerdict) ?? FootprintVerdict.fromDailyKg(dailyKg);

  /// Compact form for chips and badges. Worded so the bad bands read as
  /// bad — "well above target" could scan as praise.
  String get shortLabel {
    switch (band) {
      case 'on_track':
        return 'ON TRACK';
      case 'moderate':
        return 'ABOVE TARGET';
      case 'high':
        return 'HIGH FOOTPRINT';
      default:
        return 'VERY HIGH FOOTPRINT';
    }
  }

  /// The global target expressed per day, for visual comparisons.
  double get targetKgPerDay => globalTargetTonnes * 1000 / 365;
}

/// The national number, kept but honestly framed: it divides ALL of a
/// country's emissions (industry, freight, public services) across its
/// population, so it is context — never the verdict.
class CountryComparisonInfo {
  final String country;
  final double avgKgPerDay;
  final String label;

  const CountryComparisonInfo({
    required this.country,
    required this.avgKgPerDay,
    required this.label,
  });

  static const honestLabel =
      "per-person average — all sectors, incl. industry";

  /// Backend `countryComparison` when present; the bundled country table
  /// (with the honest label) otherwise; null when the country is unknown.
  static CountryComparisonInfo? resolve(
      dynamic serverComparison, String? country) {
    if (serverComparison is Map) {
      final avg = (serverComparison['avgKgCO2ePerDay'] as num?)?.toDouble();
      final name = serverComparison['country'] as String? ?? country;
      if (avg != null && name != null) {
        return CountryComparisonInfo(
            country: name, avgKgPerDay: avg, label: honestLabel);
      }
    }
    if (country != null && CountryCO2eAverages.hasCountry(country)) {
      return CountryComparisonInfo(
        country: country,
        avgKgPerDay: CountryCO2eAverages.getAverageForCountry(country),
        label: honestLabel,
      );
    }
    return null;
  }
}
