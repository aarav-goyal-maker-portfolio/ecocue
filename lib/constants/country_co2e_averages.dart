/// Country average CO2e emissions per day (kg CO2e/day)
/// Data source: Country average CO2e per day emissions.xlsx
/// Using Avg_kgCO2e_per_day_excl_LUCF column
class CountryCO2eAverages {
  /// Global average CO2e per day in kg
  static const double globalAverage = 33.0;

  /// Map of country names to their average daily CO2e emissions (kg/day)
  static const Map<String, double> averages = {
    'Qatar': 133.57,
    'Bahrain': 107.28,
    'Kuwait': 94.22,
    'Brunei': 83.36,
    'Trinidad and Tobago': 74.14,
    'Saudi Arabia': 65.05,
    'United Arab Emirates': 64.56,
    'Oman': 59.61,
    'Mongolia': 53.16,
    'Australia': 46.72,
    'Palau': 45.08,
    'United States': 44.37,
    'Canada': 43.60,
    'Kazakhstan': 43.08,
    'Russia': 42.32,
    'Turkmenistan': 35.95,
    'Libya': 34.28,
    'Taiwan': 33.01,
    'South Korea': 32.92,
    'Luxembourg': 29.38,
    'Singapore': 28.68,
    'Iceland': 28.66,
    'Iran': 28.58,
    'China': 26.44,
    'Malaysia': 24.44,
    'Aruba': 24.11,
    'Guyana': 23.98,
    'Bahamas': 23.50,
    'Iraq': 23.17,
    'Turks and Caicos Islands': 22.69,
    'Czechia': 22.58,
    'Belgium': 22.51,
    'Poland': 22.16,
    'Norway': 21.86,
    'Japan': 21.83,
    'South Africa': 21.75,
    'Gabon': 21.39,
    'Bosnia and Herzegovina': 21.29,
    'Antigua and Barbuda': 20.98,
    'New Zealand': 20.59,
    'Belarus': 20.03,
    'Germany': 19.71,
    'Cyprus': 19.36,
    'Turkey': 19.10,
    'Serbia': 18.96,
    'Netherlands': 18.69,
    'Ireland': 18.60,
    'Austria': 18.59,
    'Slovenia': 18.48,
    'Estonia': 18.44,
    'Israel': 18.17,
    'Slovakia': 17.88,
    'Cook Islands': 17.48,
    'Finland': 17.39,
    'Saint Kitts and Nevis': 17.24,
    'Greece': 16.53,
    'Bulgaria': 15.94,
    'Seychelles': 15.90,
    'Andorra': 15.40,
    'Algeria': 15.36,
    'Denmark': 15.27,
    'Suriname': 15.19,
    'Croatia': 15.16,
    'Italy': 15.04,
    'Barbados': 14.65,
    'Lithuania': 14.42,
    'Hong Kong': 14.36,
    'Nauru': 14.29,
    'Equatorial Guinea': 14.10,
    'Spain': 13.98,
    'British Virgin Islands': 13.82,
    'Ukraine': 13.76,
    'Hungary': 13.53,
    'United Kingdom': 13.24,
    'Chile': 13.18,
    'Maldives': 13.17,
    'Azerbaijan': 13.00,
    'Venezuela': 12.91,
    'Uzbekistan': 12.61,
    'Romania': 12.29,
    'France': 12.11,
    'Montenegro': 11.98,
    'Argentina': 11.91,
    'Thailand': 11.82,
    'Latvia': 11.62,
    'North Macedonia': 11.58,
    'Mexico': 11.54,
    'Niue': 11.51,
    'Vietnam': 11.49,
    'Sweden': 11.48,
    'Mauritius': 11.45,
    'Botswana': 11.36,
    'Portugal': 11.13,
    'Indonesia': 11.04,
    'Georgia': 10.66,
    'Switzerland': 10.62,
    'Uruguay': 10.61,
    'Laos': 9.90,
    'Congo': 9.84,
    'Jamaica': 9.61,
    'Ecuador': 9.55,
    'Egypt': 9.42,
    'Eswatini': 9.37,
    'Tunisia': 9.11,
    'Armenia': 8.96,
    'Panama': 8.90,
    'Cuba': 8.76,
    'Moldova': 8.68,
    'Dominican Republic': 8.59,
    'Jordan': 8.47,
    'Lebanon': 8.38,
    'Namibia': 8.32,
    'Albania': 8.17,
    'Costa Rica': 7.95,
    'Brazil': 7.90,
    'Colombia': 7.83,
    'Peru': 7.73,
    'Morocco': 7.50,
    'Kyrgyzstan': 7.33,
    'Grenada': 7.28,
    'Tajikistan': 7.17,
    'Bolivia': 6.97,
    'Paraguay': 6.96,
    'India': 6.58,
    'Zimbabwe': 6.43,
    'Sri Lanka': 6.32,
    'Saint Lucia': 6.22,
    'Philippines': 6.18,
    'Guatemala': 6.10,
    'El Salvador': 5.75,
    'Honduras': 5.64,
    'Pakistan': 5.37,
    'Ghana': 5.27,
    'Myanmar': 5.24,
    'Nicaragua': 5.14,
    'Nigeria': 5.11,
    'Cameroon': 4.92,
    'Angola': 4.85,
    'Togo': 4.71,
    'Cambodia': 4.67,
    'Senegal': 4.59,
    'Haiti': 4.48,
    'Nepal': 4.46,
    'Kenya': 4.38,
    'Bangladesh': 4.35,
    'Tanzania': 4.01,
    'Uganda': 3.62,
    'Sudan': 3.59,
    'Zambia': 3.51,
    'Ethiopia': 3.48,
    'Madagascar': 3.27,
    'Mozambique': 3.13,
    'Malawi': 2.97,
    'Rwanda': 2.71,
    'Somalia': 2.55,
    'Burundi': 2.18,
    'Democratic Republic of the Congo': 2.00,
    'Chad': 1.86,
    'Central African Republic': 1.56,
  };

  /// Get the average CO2e per day for a country
  /// Returns global average if country is not found
  static double getAverageForCountry(String? country) {
    if (country == null || country.isEmpty) {
      return globalAverage;
    }

    // Try exact match first
    if (averages.containsKey(country)) {
      return averages[country]!;
    }

    // Try case-insensitive match
    final lowerCountry = country.toLowerCase();
    for (final entry in averages.entries) {
      if (entry.key.toLowerCase() == lowerCountry) {
        return entry.value;
      }
    }

    // Return global average if not found
    return globalAverage;
  }

  /// Check if a country exists in the database
  static bool hasCountry(String? country) {
    if (country == null || country.isEmpty) return false;

    final lowerCountry = country.toLowerCase();
    return averages.keys.any((k) => k.toLowerCase() == lowerCountry);
  }
}
