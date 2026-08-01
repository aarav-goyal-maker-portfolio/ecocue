import 'package:ecohealth/core/provider/user_profile_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/utils/carbon_equivalents.dart';
import 'package:ecohealth/widgets/common/app_snack_bar.dart';
import 'package:ecohealth/widgets/common/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Set a daily CO₂e goal. The survey measures where you are; this asks
/// where you want to be — a self-set target is one of the strongest
/// retention levers a tracker has.
class SetGoalPage extends StatefulWidget {
  const SetGoalPage({super.key});

  @override
  State<SetGoalPage> createState() => _SetGoalPageState();
}

class _SetGoalPageState extends State<SetGoalPage> {
  /// ~2.5 t CO₂e per year — the oft-cited 2030 personal target.
  static const double _globalTargetDaily = 6.8;

  double? _baseline;
  double? _selectedKg;
  String? _selectedPresetId;
  bool _saving = false;
  bool _hadGoal = false;

  final TextEditingController _customController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final profile = context.read<UserProfileProvider>().profile;
    final existing = (profile?['dailyTargetKg'] as num?)?.toDouble();
    if (existing != null) {
      _hadGoal = true;
      _selectedKg = existing;
      _selectedPresetId = 'custom';
      _customController.text = existing.toStringAsFixed(1);
    }
    _loadBaseline();
  }

  Future<void> _loadBaseline() async {
    // Same source the dashboard compares against (methodology v2
    // comparableDaily, falling back to the legacy total).
    if (!BaselineFootprintCache.isCacheFresh) {
      await BaselineFootprintCache.fetchAndCache();
    }
    if (!mounted) return;
    final comparable =
        ((BaselineFootprintCache.cachedFullData?['comparableDaily']
                    as Map?)?['total'] as num?)
            ?.toDouble();
    setState(() {
      _baseline = comparable ?? BaselineFootprintCache.cachedFootprint;
    });
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  List<_GoalPreset> get _presets {
    final base = _baseline;
    return [
      if (base != null && base > 1) ...[
        _GoalPreset(
          id: 'trim10',
          title: 'Ease into it',
          subtitle: '10% below your baseline',
          kg: base * 0.9,
          icon: Icons.spa_rounded,
        ),
        _GoalPreset(
          id: 'cut20',
          title: 'Commit',
          subtitle: '20% below your baseline',
          kg: base * 0.8,
          icon: Icons.trending_down_rounded,
        ),
      ],
      const _GoalPreset(
        id: 'global',
        title: '2030 global target',
        subtitle: '≈ 2.5 tonnes a year',
        kg: _globalTargetDaily,
        icon: Icons.public_rounded,
      ),
    ];
  }

  void _selectPreset(_GoalPreset preset) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedPresetId = preset.id;
      _selectedKg = preset.kg;
      _customController.text = preset.kg.toStringAsFixed(1);
    });
  }

  void _onCustomChanged(String value) {
    final parsed = double.tryParse(value);
    setState(() {
      _selectedPresetId = 'custom';
      _selectedKg = (parsed != null && parsed >= 0.5 && parsed <= 200)
          ? parsed
          : null;
    });
  }

  Future<void> _save() async {
    final kg = _selectedKg;
    if (kg == null) return;
    setState(() => _saving = true);
    final ok = await ApiService.updateGoal(double.parse(kg.toStringAsFixed(1)));
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      await context.read<UserProfileProvider>().refreshProfile();
      if (!mounted) return;
      AppSnackBar.success(
          context, 'Goal set: ${kg.toStringAsFixed(1)} kg CO₂e a day.');
      context.pop();
    } else {
      AppSnackBar.error(context, 'Couldn\'t save your goal. Please try again.');
    }
  }

  Future<void> _removeGoal() async {
    setState(() => _saving = true);
    final ok = await ApiService.updateGoal(null);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      await context.read<UserProfileProvider>().refreshProfile();
      if (!mounted) return;
      AppSnackBar.info(context, 'Goal removed.');
      context.pop();
    } else {
      AppSnackBar.error(context, 'Couldn\'t remove your goal. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    final kg = _selectedKg;

    return Scaffold(
      backgroundColor: eco.background,
      appBar: AppBar(
        title: const Text('Your Goal'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Where do you want to be?',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: eco.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _baseline != null
                    ? 'Your typical day is about ${_baseline!.toStringAsFixed(1)} kg CO₂e. Pick a daily target — it\'ll show on your dashboard and chart.'
                    : 'Pick a daily CO₂e target — it\'ll show on your dashboard and chart.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: eco.textSecondary,
                ),
              ),
              const SizedBox(height: 24),

              for (final preset in _presets) ...[
                _PresetCard(
                  preset: preset,
                  selected: _selectedPresetId == preset.id,
                  onTap: () => _selectPreset(preset),
                ),
                const SizedBox(height: 10),
              ],

              // Custom target
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: eco.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _selectedPresetId == 'custom'
                        ? eco.accent
                        : eco.outline,
                    width: _selectedPresetId == 'custom' ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.tune_rounded, color: eco.textSecondary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Custom target',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: eco.textPrimary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 90,
                      child: TextField(
                        controller: _customController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        textAlign: TextAlign.center,
                        onChanged: _onCustomChanged,
                        onTap: () =>
                            setState(() => _selectedPresetId = 'custom'),
                        decoration: const InputDecoration(
                          hintText: 'kg',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // What the chosen goal means in the real world.
              if (kg != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: eco.surfaceAlt.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${kg.toStringAsFixed(1)} kg CO₂e a day',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: eco.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      CarbonEquivalenceChip(kg: kg, color: eco.textSecondary),
                      if (_baseline != null && _baseline! > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          kg < _baseline!
                              ? '${((1 - kg / _baseline!) * 100).round()}% below your baseline'
                              : 'Above your baseline — aim lower when you\'re ready',
                          style: TextStyle(
                            fontSize: 13,
                            color: eco.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              PrimaryButton(
                label: _hadGoal ? 'Update Goal' : 'Set Goal',
                onPressed: kg == null ? null : _save,
                loading: _saving,
                icon: Icons.flag_rounded,
              ),
              if (_hadGoal) ...[
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: _saving ? null : _removeGoal,
                    style: TextButton.styleFrom(foregroundColor: eco.error),
                    child: const Text('Remove goal'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalPreset {
  final String id;
  final String title;
  final String subtitle;
  final double kg;
  final IconData icon;

  const _GoalPreset({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.kg,
    required this.icon,
  });
}

class _PresetCard extends StatelessWidget {
  final _GoalPreset preset;
  final bool selected;
  final VoidCallback onTap;

  const _PresetCard({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: eco.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? eco.accent : eco.outline,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: eco.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(preset.icon, size: 22, color: eco.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preset.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: eco.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      preset.subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: eco.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${preset.kg.toStringAsFixed(1)} kg',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: selected ? eco.accent : eco.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
