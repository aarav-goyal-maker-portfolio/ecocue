import 'package:flutter/material.dart';

/// A relatable comparison for a CO₂e mass ("12.4 kg ≈ driving 62 km").
/// The bare number means nothing to most people; these give it scale.
class CarbonEquivalent {
  final IconData icon;
  final String text;

  const CarbonEquivalent(this.icon, this.text);
}

/// Conversion constants. Where the carbon engine has an opinion we reuse it
/// (car km matches backend factors.js CAR fallback); the rest are common
/// calculator estimates — good for intuition, not accounting.
class CarbonEquivalents {
  CarbonEquivalents._();

  static const double _kgPerCarKm = 0.2; // matches backend car_vehicle_km
  static const double _kgPerPhoneCharge = 0.009; // ESTIMATE (EPA ~8.8 g)
  static const double _kgPerCheeseburger = 3.0; // ESTIMATE
  static const double _kgPerTreeDay = 0.058; // ~21 kg/yr mature tree — ESTIMATE

  /// Friendly 2-significant-figure formatting: 7.3, 62, 340, 1,100…
  static String _fmt(double value) {
    if (value >= 1000) {
      final rounded = (value / 100).round() * 100;
      final s = rounded.toString();
      return '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
    }
    if (value >= 100) return ((value / 10).round() * 10).toString();
    if (value >= 10) return value.round().toString();
    return value.toStringAsFixed(1);
  }

  /// Comparisons for [kg], best-fit first. Only options whose numbers land
  /// in an intuitive range are included, so there's always ≥1 and no
  /// "0.0 burgers" nonsense.
  static List<CarbonEquivalent> forKg(double kg) {
    if (kg.isNaN || kg.isInfinite || kg <= 0) return const [];

    final options = <CarbonEquivalent>[];

    final carKm = kg / _kgPerCarKm;
    if (carKm >= 1) {
      options.add(CarbonEquivalent(
        Icons.directions_car_rounded,
        '≈ driving ${_fmt(carKm)} km in a petrol car',
      ));
    }

    final burgers = kg / _kgPerCheeseburger;
    if (burgers >= 1) {
      options.add(CarbonEquivalent(
        Icons.lunch_dining_rounded,
        '≈ making ${_fmt(burgers)} cheeseburger${burgers >= 1.5 ? 's' : ''}',
      ));
    }

    final treeDays = kg / _kgPerTreeDay;
    if (treeDays >= 2) {
      options.add(CarbonEquivalent(
        Icons.park_rounded,
        '≈ what ${_fmt(treeDays)} trees absorb in a day',
      ));
    }

    final charges = kg / _kgPerPhoneCharge;
    options.add(CarbonEquivalent(
      Icons.battery_charging_full_rounded,
      '≈ ${_fmt(charges)} phone charges',
    ));

    return options;
  }
}

/// Tappable one-line equivalence under a headline number; tapping cycles
/// through the comparisons.
class CarbonEquivalenceChip extends StatefulWidget {
  final double kg;
  final Color color;

  const CarbonEquivalenceChip({
    super.key,
    required this.kg,
    required this.color,
  });

  @override
  State<CarbonEquivalenceChip> createState() => _CarbonEquivalenceChipState();
}

class _CarbonEquivalenceChipState extends State<CarbonEquivalenceChip> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final options = CarbonEquivalents.forKg(widget.kg);
    if (options.isEmpty) return const SizedBox.shrink();
    final option = options[_index % options.length];

    // Pill + trailing swap icon signal "tap me"; the cross-fade rewards
    // the tap so the cycling behavior teaches itself.
    return Semantics(
      button: true,
      label: '${option.text}. Tap for another comparison.',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => _index++),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: widget.color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SizeTransition(
                      sizeFactor: animation,
                      axis: Axis.horizontal,
                      axisAlignment: -1,
                      child: child,
                    ),
                  ),
                  child: Row(
                    key: ValueKey(_index % options.length),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(option.icon, size: 15, color: widget.color),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          option.text,
                          style: TextStyle(
                            fontSize: 13,
                            color: widget.color,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.sync_rounded,
                size: 13,
                color: widget.color.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
