import 'dart:io';

import 'package:ecohealth/core/provider/user_profile_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/services/notification_service.dart';
import 'package:ecohealth/services/streak_widget_service.dart';
import 'package:ecohealth/utils/carbon_equivalents.dart';
import 'package:ecohealth/widgets/common/app_snack_bar.dart';
import 'package:ecohealth/widgets/common/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Set a daily CO₂e goal. The survey measures where you are; this asks
/// where you want to be — a self-set target is one of the strongest
/// retention levers a tracker has.
///
/// Two entry points: the onboarding flow (survey result → here → the
/// notification pitch → dashboard), where it also pitches the home-screen
/// widget; and the dashboard goal chip, where it's a plain editor.
class SetGoalPage extends StatefulWidget {
  final bool onboarding;

  const SetGoalPage({super.key, this.onboarding = false});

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
    // comparableDaily, falling back to the legacy total). During
    // onboarding the survey just changed the baseline, so bypass the
    // cache.
    if (widget.onboarding || !BaselineFootprintCache.isCacheFresh) {
      await BaselineFootprintCache.fetchAndCache(
          forceRefresh: widget.onboarding);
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
      // Push the goal into the provider immediately — a plain refresh
      // returns early while the 5-minute profile cache is fresh (which it
      // always is right after onboarding), so the dashboard would show no
      // goal until the cache expired.
      final provider = context.read<UserProfileProvider>();
      provider.updateProfile({
        ...?provider.profile,
        'dailyTargetKg': double.parse(kg.toStringAsFixed(1)),
      });
      await provider.refreshProfile(forceRefresh: true);
      if (!mounted) return;
      AppSnackBar.success(
          context, 'Goal set: ${kg.toStringAsFixed(1)} kg CO₂e a day.');
      if (widget.onboarding) {
        await _finishOnboarding();
      } else {
        context.pop();
      }
    } else {
      AppSnackBar.error(context, 'Couldn\'t save your goal. Please try again.');
    }
  }

  /// End-of-onboarding handoff, mirroring the survey result page's old
  /// behavior: pitch notifications at most once ever, then the dashboard.
  Future<void> _finishOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final shown = prefs.getBool('notif_prompt_shown') ?? false;
      final granted = await NotificationService.isPermissionGranted();
      if (!shown && !granted) {
        await prefs.setBool('notif_prompt_shown', true);
        if (mounted) context.go('/notification-permission?from=onboarding');
        return;
      }
    } catch (_) {
      // The pitch must never block reaching the dashboard.
    }
    if (mounted) context.go('/dashboard');
  }

  void _showBaselineInfo() {
    final eco = context.eco;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Why is this lower than my survey total?'),
        content: Text(
          'This number covers your day-to-day footprint — electricity, '
          'transport, food.\n\nFlights and purchases aren\'t spread across '
          'days: they count in full on the day they happen. Your survey '
          'total includes them averaged over the year, so it\'s higher.',
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: eco.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Future<void> _addWidgetTapped() async {
    HapticFeedback.lightImpact();
    final pinned = await StreakWidgetService.requestPin();
    if (!mounted) return;
    if (pinned) {
      AppSnackBar.success(context, 'Check your home screen!');
    } else {
      AppSnackBar.info(context,
          'Long-press your home screen → Widgets → EcoCue to add it.');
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
        title: Text(widget.onboarding ? 'One Last Thing' : 'Your Goal'),
        automaticallyImplyLeading: !widget.onboarding,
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
              const SizedBox(height: 6),
              Text(
                'Pick a daily target — you\'ll see it on your dashboard.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: eco.textSecondary,
                ),
              ),
              if (_baseline != null) ...[
                const SizedBox(height: 14),
                // Baseline as a compact stat chip; the "why is this lower
                // than my survey total?" explanation lives behind the ⓘ.
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: eco.surfaceAlt.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.today_rounded,
                              size: 15, color: eco.accent),
                          const SizedBox(width: 7),
                          Text(
                            'Your typical day  ≈  '
                            '${_baseline!.toStringAsFixed(1)} kg CO₂e',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: eco.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _showBaselineInfo,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: eco.textSecondary.withValues(alpha: 0.7),
                      ),
                      tooltip: 'Why is this lower than my survey total?',
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),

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

              // Onboarding: pitch the home-screen widget while we have
              // the user's attention.
              if (widget.onboarding) ...[
                _WidgetPitchCard(onAddWidget: _addWidgetTapped),
                const SizedBox(height: 20),
              ],

              PrimaryButton(
                label: widget.onboarding
                    ? 'Save & Continue'
                    : (_hadGoal ? 'Update Goal' : 'Set Goal'),
                onPressed: kg == null ? null : _save,
                loading: _saving,
                icon: Icons.flag_rounded,
              ),
              if (widget.onboarding) ...[
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: _saving ? null : _finishOnboarding,
                    child: Text(
                      'Skip for now',
                      style: TextStyle(color: eco.textSecondary),
                    ),
                  ),
                ),
              ] else if (_hadGoal) ...[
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

/// Onboarding-only pitch for the home-screen widget, styled as a mini
/// preview of the widget itself (show, don't tell). On Android tapping it
/// fires the system pin prompt; iOS shows the add-it-yourself steps.
class _WidgetPitchCard extends StatelessWidget {
  final VoidCallback onAddWidget;

  const _WidgetPitchCard({required this.onAddWidget});

  static const _widgetGreenTop = Color(0xFF2E7D32);
  static const _widgetGreenBottom = Color(0xFF1B4D1F);

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_widgetGreenTop, _widgetGreenBottom],
        ),
        boxShadow: [
          BoxShadow(
            color: _widgetGreenBottom.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Mini widget mock: streak + week dots, like the real thing.
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('🔥', style: TextStyle(fontSize: 20)),
                  SizedBox(width: 4),
                  Text(
                    '7',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                'day streak',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: List.generate(
                  7,
                  (i) => Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white
                          .withValues(alpha: i == 3 ? 0.3 : 0.9),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your streak, on your home screen',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  Platform.isAndroid
                      ? 'Tap to add the EcoCue widget'
                      : 'Long-press your home screen → tap + → EcoCue',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          if (Platform.isAndroid) ...[
            const SizedBox(width: 8),
            Icon(
              Icons.add_circle_rounded,
              size: 26,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ],
        ],
      ),
    );

    if (!Platform.isAndroid) return card;
    return Semantics(
      button: true,
      label: 'Add the EcoCue widget to your home screen',
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onAddWidget,
        child: card,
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
