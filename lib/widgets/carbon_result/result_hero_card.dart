import 'package:flutter/material.dart';

import 'package:ecohealth/constants/country_co2e_averages.dart';
import 'footprint_verdict.dart';

/// The headline result card, shared by the auth and guest result pages
/// (replacing their two ~470-line private copies).
///
/// Design: one hero number, one compact chip, and ONE visual — a tiny
/// horizontal bar chart comparing You / the 2030 target / the world
/// average / your country. The country's oversized bar communicates
/// "national averages include industry" without a sentence of caveats.
class ResultHeroCard extends StatelessWidget {
  final bool isDark;
  final Color accentGreen;
  final Color textColor;
  final FootprintVerdict verdict;
  final CountryComparisonInfo? countryInfo;
  final Animation<double> countAnimation;
  final Animation<double> pulseAnimation;

  /// The final (non-animated) daily value, used for the chart scale so
  /// bars don't rescale while the number counts up.
  final double heroValue;

  const ResultHeroCard({
    super.key,
    required this.isDark,
    required this.accentGreen,
    required this.textColor,
    required this.verdict,
    required this.countryInfo,
    required this.countAnimation,
    required this.pulseAnimation,
    required this.heroValue,
  });

  @override
  Widget build(BuildContext context) {
    const globalAverage = CountryCO2eAverages.globalAverage;
    final muted = textColor.withOpacity(0.55);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
            color: textColor.withOpacity(isDark ? 0.10 : 0.08),
            width: isDark ? 1.5 : 2),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: verdict.color.withOpacity(0.15),
                  blurRadius: 40,
                  spreadRadius: -10,
                ),
              ]
            : [
                BoxShadow(
                  color: verdict.color.withOpacity(0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                  spreadRadius: -4,
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 40,
                  offset: const Offset(0, 16),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Verdict-tinted gradient wash (dark mode), like the original card
            if (isDark)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        verdict.color.withOpacity(0.12),
                        accentGreen.withOpacity(0.06),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.3, 0.7],
                    ),
                  ),
                ),
              ),
            // Light mode: soft top accent
            if (!isDark)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 120,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        verdict.color.withOpacity(0.07),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: CustomPaint(
                painter: _StripePainter(color: textColor.withOpacity(0.025)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Brand + verdict chips
                  Row(
                    children: [
                      _Chip(
                        color: accentGreen,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.eco_rounded,
                                size: 15, color: accentGreen),
                            const SizedBox(width: 6),
                            Text(
                              'EcoCue',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: accentGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: _Chip(
                          color: verdict.color,
                          child: Text(
                            verdict.shortLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: verdict.color,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 26),

                  // Hero number
                  AnimatedBuilder(
                    animation:
                        Listenable.merge([countAnimation, pulseAnimation]),
                    builder: (context, _) {
                      final scale = 1.0 + (pulseAnimation.value * 0.02);
                      return Transform.scale(
                        scale: scale,
                        alignment: Alignment.bottomLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              countAnimation.value.toStringAsFixed(1),
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 64,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -2,
                                color: textColor,
                                height: 0.95,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8, left: 6),
                              child: Text(
                                'kg',
                                style: TextStyle(
                                  fontFamily: 'Lexend',
                                  fontSize: 26,
                                  fontWeight: FontWeight.w600,
                                  color: verdict.color,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        'CO₂e per day',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: muted,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: textColor.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '≈ ${verdict.annualTonnes.toStringAsFixed(1)} t a year',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: textColor.withOpacity(0.7),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 26),

                  // The one visual: comparison bars
                  Text(
                    'HOW YOU COMPARE',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildComparisonBars(globalAverage),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComparisonBars(double globalAverage) {
    final rows = <_BarRow>[
      _BarRow('You', heroValue, verdict.color, bold: true, animated: true),
      _BarRow('2030 target', verdict.targetKgPerDay, accentGreen),
      _BarRow('World average', globalAverage, textColor.withOpacity(0.35)),
      if (countryInfo != null)
        _BarRow('${countryInfo!.country} (all sectors)',
            countryInfo!.avgKgPerDay, textColor.withOpacity(0.35)),
    ];
    final scale =
        rows.map((r) => r.value).reduce((a, b) => a > b ? a : b) * 1.05;

    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _buildBar(rows[i], scale),
        ],
      ],
    );
  }

  Widget _buildBar(_BarRow row, double scale) {
    final labelStyle = TextStyle(
      fontFamily: 'Lexend',
      fontSize: 12,
      fontWeight: row.bold ? FontWeight.w700 : FontWeight.w500,
      color: row.bold ? textColor : textColor.withOpacity(0.6),
    );
    final valueStyle = TextStyle(
      fontFamily: 'Lexend',
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: row.bold ? row.color : textColor.withOpacity(0.55),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(row.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: labelStyle),
            ),
            const SizedBox(width: 8),
            Text(row.value.toStringAsFixed(1), style: valueStyle),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 7,
            width: double.infinity,
            child: Stack(
              children: [
                Container(color: textColor.withOpacity(0.06)),
                if (row.animated)
                  AnimatedBuilder(
                    animation: countAnimation,
                    builder: (context, _) => FractionallySizedBox(
                      widthFactor:
                          (countAnimation.value / scale).clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: row.color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  )
                else
                  FractionallySizedBox(
                    widthFactor: (row.value / scale).clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: row.color,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BarRow {
  final String label;
  final double value;
  final Color color;
  final bool bold;
  final bool animated;
  _BarRow(this.label, this.value, this.color,
      {this.bold = false, this.animated = false});
}

class _Chip extends StatelessWidget {
  final Color color;
  final Widget child;
  const _Chip({required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.45), width: 1.5),
      ),
      child: child,
    );
  }
}

/// Subtle diagonal stripes for card texture.
class _StripePainter extends CustomPainter {
  final Color color;
  _StripePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    const gap = 26.0;
    for (double x = -size.height; x < size.width; x += gap) {
      canvas.drawLine(
          Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_StripePainter oldDelegate) =>
      oldDelegate.color != color;
}
