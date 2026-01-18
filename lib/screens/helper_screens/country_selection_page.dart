import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/constants/country_co2e_averages.dart';
import 'package:ecohealth/services/guest_session_service.dart';

/// Page for selecting country before onboarding.
/// Country is needed for accurate carbon footprint calculations.
class CountrySelectionPage extends StatefulWidget {
  const CountrySelectionPage({super.key});

  @override
  State<CountrySelectionPage> createState() => _CountrySelectionPageState();
}

class _CountrySelectionPageState extends State<CountrySelectionPage>
    with TickerProviderStateMixin {
  late AnimationController _bgController;
  late AnimationController _entryController;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCountry;

  // Get sorted list of countries
  List<String> get _allCountries {
    final countries = CountryCO2eAverages.averages.keys.toList();
    countries.sort();
    return countries;
  }

  List<String> get _filteredCountries {
    if (_searchQuery.isEmpty) return _allCountries;
    final query = _searchQuery.toLowerCase();
    return _allCountries
        .where((c) => c.toLowerCase().contains(query))
        .toList();
  }

  @override
  void initState() {
    super.initState();

    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _bgController.dispose();
    _entryController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onCountrySelected(String country) {
    HapticFeedback.lightImpact();
    setState(() => _selectedCountry = country);
  }

  Future<void> _continue() async {
    if (_selectedCountry == null) return;

    HapticFeedback.mediumImpact();

    // Save country for guest mode
    await GuestSessionService.saveCountry(_selectedCountry!);

    if (!mounted) return;
    context.go('/guest-survey');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);

    final bgColor = isDark ? const Color(0xFF000000) : const Color(0xFFF8F8F8);
    final accentGreen =
        isDark ? const Color(0xFF3BB814) : const Color(0xFF4CAF50);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: bgColor,
        body: Stack(
          children: [
            // Animated background gradient
            AnimatedBuilder(
              animation: _bgController,
              builder: (context, _) {
                final t = _bgController.value;
                return Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(
                        math.sin(t * math.pi * 2) * 0.5,
                        math.cos(t * math.pi * 2) * 0.3 - 0.3,
                      ),
                      radius: 1.8,
                      colors: [
                        accentGreen.withAlpha(
                          (25 + 15 * math.sin(t * math.pi * 4)).round(),
                        ),
                        bgColor,
                      ],
                    ),
                  ),
                );
              },
            ),

            // Content
            SafeArea(
              child: AnimatedBuilder(
                animation: _entryController,
                builder: (context, _) {
                  final t = Curves.easeOut.transform(_entryController.value);

                  return Column(
                    children: [
                      // Header
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        child: Transform.translate(
                          offset: Offset(0, 20 * (1 - t)),
                          child: Opacity(
                            opacity: t,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accentGreen.withAlpha(30),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.calculate_rounded,
                                        size: 14,
                                        color: accentGreen,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'BEFORE THE SURVEY',
                                        style: TextStyle(
                                          fontFamily: 'Lexend',
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: accentGreen,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Where are you located?',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    color: textColor,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'We need your country to use accurate emission factors for calculating your carbon footprint.',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    color: textColor.withAlpha(150),
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Search field
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Transform.translate(
                          offset: Offset(0, 30 * (1 - t)),
                          child: Opacity(
                            opacity: t,
                            child: Container(
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withAlpha(10)
                                    : accentGreen.withAlpha(12),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.white.withAlpha(15)
                                      : accentGreen.withAlpha(30),
                                ),
                              ),
                              child: TextField(
                                controller: _searchController,
                                onChanged: (v) =>
                                    setState(() => _searchQuery = v),
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 15,
                                  color: textColor,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Search countries...',
                                  hintStyle: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 15,
                                    color: textColor.withAlpha(100),
                                  ),
                                  prefixIcon: Icon(
                                    Icons.search_rounded,
                                    color: textColor.withAlpha(100),
                                  ),
                                  suffixIcon: _searchQuery.isNotEmpty
                                      ? IconButton(
                                          icon: Icon(
                                            Icons.clear_rounded,
                                            color: textColor.withAlpha(100),
                                          ),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() => _searchQuery = '');
                                          },
                                        )
                                      : null,
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Country list
                      Expanded(
                        child: Transform.translate(
                          offset: Offset(0, 40 * (1 - t)),
                          child: Opacity(
                            opacity: t,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              itemCount: _filteredCountries.length,
                              itemBuilder: (context, index) {
                                final country = _filteredCountries[index];
                                final isSelected =
                                    country == _selectedCountry;
                                final average =
                                    CountryCO2eAverages.averages[country]!;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: GestureDetector(
                                    onTap: () => _onCountrySelected(country),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? accentGreen.withAlpha(
                                                isDark ? 40 : 25,
                                              )
                                            : isDark
                                                ? Colors.white.withAlpha(8)
                                                : Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: isSelected
                                              ? accentGreen
                                              : isDark
                                                  ? Colors.white.withAlpha(10)
                                                  : Colors.black.withAlpha(6),
                                          width: isSelected ? 2 : 1,
                                        ),
                                        boxShadow: !isDark && !isSelected
                                            ? [
                                                BoxShadow(
                                                  color:
                                                      Colors.black.withAlpha(5),
                                                  blurRadius: 10,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Row(
                                        children: [
                                          // Country flag placeholder (icon)
                                          Container(
                                            width: 44,
                                            height: 44,
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? accentGreen.withAlpha(30)
                                                  : textColor.withAlpha(15),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Icon(
                                              Icons.location_on_rounded,
                                              color: isSelected
                                                  ? accentGreen
                                                  : textColor.withAlpha(120),
                                              size: 22,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  country,
                                                  style: TextStyle(
                                                    fontFamily: 'Lexend',
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w600,
                                                    color: isSelected
                                                        ? accentGreen
                                                        : textColor,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'Avg: ${average.toStringAsFixed(1)} kg CO\u2082e/day',
                                                  style: TextStyle(
                                                    fontFamily: 'Lexend',
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w400,
                                                    color: textColor
                                                        .withAlpha(100),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (isSelected)
                                            Container(
                                              width: 28,
                                              height: 28,
                                              decoration: BoxDecoration(
                                                color: accentGreen,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                Icons.check_rounded,
                                                color: isDark
                                                    ? Colors.black
                                                    : Colors.white,
                                                size: 18,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),

                      // Continue button
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          16,
                          24,
                          size.height * 0.05,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: FilledButton(
                            onPressed:
                                _selectedCountry != null ? _continue : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: accentGreen,
                              foregroundColor:
                                  isDark ? Colors.black : Colors.white,
                              disabledBackgroundColor:
                                  textColor.withAlpha(30),
                              disabledForegroundColor:
                                  textColor.withAlpha(80),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _selectedCountry != null
                                      ? 'Start Survey'
                                      : 'Select a country',
                                  style: const TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (_selectedCountry != null) ...[
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 20,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
