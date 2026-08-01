import 'dart:async';
import 'package:ecohealth/services/streak_widget_service.dart';
import 'dart:convert';

import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/services/notification_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/widgets/bill_upload_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/widgets/common/app_back_button.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/services/daily_log_service.dart';
import 'package:ecohealth/widgets/challenges/celebration_overlay.dart';
import 'package:ecohealth/widgets/common/app_snack_bar.dart';
import 'package:ecohealth/widgets/common/eco_card.dart';
import 'package:ecohealth/widgets/common/skeleton.dart';

import 'carbon_footprint_data.dart';
import 'daily_log_form_state.dart';
import 'daily_log_sections.dart';
import 'daily_log_widgets.dart';
import 'live_total_bar.dart';
import 'same_as_yesterday_card.dart';
import 'submitted_view.dart';

export 'carbon_footprint_data.dart';

/// The daily loop (3.7.0, Design D): log in under a minute, fix mistakes,
/// never lose half-entered data.
///  - Edit today's log any time before midnight (server recomputes, points
///    stay exactly-once via the ledger).
///  - Backfill yesterday if it was missed (the server window allows it).
///  - One-tap "Same as yesterday" prefill for routine days (copies habits,
///    never flights/hotels — those are events, not routines).
///  - Draft autosave: kill the app mid-form and the entries survive.
///  - Half-filled trips prompt instead of being silently dropped.
class DailyLogPage extends StatefulWidget {
  const DailyLogPage({super.key});

  @override
  State<DailyLogPage> createState() => _DailyLogPageState();
}

class _DailyLogPageState extends State<DailyLogPage> {
  bool isLoading = false;
  bool _isCheckingSubmission = true;

  DailyLog? _todayLog;
  DailyLog? _yesterdayLog;
  Map<String, dynamic>? _userProfile;

  final DailyLogFormState _form = DailyLogFormState();

  /// Bumped whenever the form is prefilled so text fields rebuild.
  int _formEpoch = 0;

  /// The calendar day this form will submit for — captured when the form is
  /// entered, so finishing a log just past midnight still lands on the day
  /// the user started it (the server accepts [today-1, today]).
  late String _targetDate;
  bool _editingExisting = false;
  bool _backfilling = false;
  bool _showForm = false;
  bool _draftRestored = false;
  bool showElectricityDetails = false;

  Timer? _draftSaveTimer;

  bool get hasHomeFuels => _userProfile?['homeFuels']?['enabled'] == true;

  // Live footprint preview (server-computed; never client math).
  ({double total, Map<String, double> breakdown})? _preview;
  bool _previewPending = true;
  String _tz = 'UTC';

  @override
  void initState() {
    super.initState();
    _targetDate = _dateString(DateTime.now());
    TokenManager.getDeviceTimezone().then((tz) => _tz = tz);
    _initializeData();
  }

  @override
  void dispose() {
    _draftSaveTimer?.cancel();
    super.dispose();
  }

  static String _dateString(DateTime d) =>
      "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  String get _today => _dateString(DateTime.now());
  String get _yesterday =>
      _dateString(DateTime.now().subtract(const Duration(days: 1)));

  Future<void> _initializeData() async {
    await Future.wait([_loadLogs(), _fetchUserProfile()]);
    if (!mounted) return;

    if (_todayLog == null) {
      await _enterForm(_today);
    }
    if (mounted) setState(() => _isCheckingSubmission = false);
  }

  Future<void> _loadLogs() async {
    try {
      final today = await WeeklySummaryService.getDailyLog(_today);
      final yesterday = await WeeklySummaryService.getDailyLog(_yesterday);
      if (mounted) {
        setState(() {
          _todayLog = today;
          _yesterdayLog = yesterday;
        });
      }
    } catch (_) {
      // Treated as "no logs" — the form still works.
    }
  }

  Future<void> _fetchUserProfile() async {
    try {
      final token = await TokenManager.getValidAccessToken();
      if (token == null) return;

      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/api/onboarding/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200 && mounted) {
        setState(() => _userProfile = json.decode(response.body));
      }
    } catch (e) {
      debugPrint('Error fetching user profile: $e');
    }
  }

  // -------------------------------------------------------------------------
  // Form entry / prefill flows
  // -------------------------------------------------------------------------

  void _applyProfileDefaults() {
    final diet = _userProfile?['diet'];
    if (diet?['mealsPerDay'] != null) {
      _form.mealsToday = (diet['mealsPerDay'] as num).toInt();
    }
    _form.dietOverride ??= diet?['category'] as String?;
  }

  /// Open a fresh form for [date], restoring a matching draft if one exists.
  Future<void> _enterForm(String date) async {
    _targetDate = date;
    _editingExisting = false;
    _backfilling = date != _today;
    _draftRestored = false;

    final draft = await DailyLogDraftStore.loadFor(date);
    if (draft != null) {
      _form.applyDraftJson(draft);
      _draftRestored = !_form.isPristine;
    }
    _applyProfileDefaults();

    if (mounted) {
      setState(() {
        _showForm = true;
        _formEpoch++;
        _preview = null;
        _previewPending = true;
        showElectricityDetails = _form.acHours > 0 ||
            _form.washCycles > 0 ||
            _form.dishwasherCycles > 0 ||
            _form.dryerHeatPumpCycles > 0 ||
            _form.dryerVentedCycles > 0;
      });
      _refreshPreview();
    }
  }

  /// Edit an already-submitted day: prefill everything it contained.
  void _enterEditMode(DailyLog log, String date) {
    if (log.dailyLogDataV2 == null) return;
    _targetDate = date;
    _editingExisting = true;
    _backfilling = false;
    _draftRestored = false;
    _form.prefillFromLog(log.dailyLogDataV2!, includeEvents: true);
    _applyProfileDefaults();
    setState(() {
      _showForm = true;
      _formEpoch++;
      _preview = null;
      _previewPending = true;
      showElectricityDetails = _form.acHours > 0 ||
          _form.washCycles > 0 ||
          _form.dishwasherCycles > 0 ||
          _form.dryerHeatPumpCycles > 0 ||
          _form.dryerVentedCycles > 0;
    });
    _refreshPreview();
  }

  /// One-tap prefill, guarded: a dirty form asks before being replaced.
  Future<void> _onSameAsYesterdayTap() async {
    if (_yesterdayLog?.dailyLogDataV2 == null) return;
    if (!_form.isPristine) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Replace what you\'ve entered?'),
          content: const Text(
              'Copying yesterday\'s routine will overwrite the entries in '
              'this form.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep my entries'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Replace'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }
    _applySameAsYesterday();
  }

  void _applySameAsYesterday() {
    final data = _yesterdayLog?.dailyLogDataV2;
    if (data == null) return;
    HapticFeedback.lightImpact();
    _form.prefillFromLog(data, includeEvents: false);
    setState(() => _formEpoch++);
    _scheduleDraftSave();
  }

  void _onFormChanged() {
    setState(() {});
    _scheduleDraftSave();
  }

  /// One debounce, two jobs: the draft (skipped in edit mode — server state
  /// is the source of truth there) and the live preview (always).
  void _scheduleDraftSave() {
    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(const Duration(milliseconds: 600), () {
      if (!_editingExisting) DailyLogDraftStore.save(_targetDate, _form);
      _refreshPreview();
    });
  }

  Future<void> _refreshPreview() async {
    final result =
        await DailyLogService.preview(_form.toRequestBody(_targetDate, _tz));
    if (!mounted) return;
    setState(() {
      _previewPending = false;
      // On failure keep the last good value; the bar hides only if no
      // preview ever arrived.
      if (result != null) _preview = result;
    });
  }

  // -------------------------------------------------------------------------
  // Bill scan (U9): a fresh bill updates the monthly kWh prior the daily
  // electricity model anchors on, and the server recomputes the baseline.
  // -------------------------------------------------------------------------

  void _openBillScan() {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => BillUploadWidget(
        billType: BillType.electricity,
        accentColor: context.eco.glow,
        onValueConfirmed: (value, _) => _updateElectricityPrior(value),
      ),
    );
  }

  Future<void> _updateElectricityPrior(num kwhMonth) async {
    try {
      final token = await TokenManager.getValidAccessToken();
      if (token == null) throw Exception('no token');

      final response = await http.put(
        Uri.parse('${ApiService.baseUrl}/api/onboarding/electricity-prior'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({'kwhMonth': kwhMonth}),
      );
      if (response.statusCode != 200) {
        throw Exception('status ${response.statusCode}');
      }

      BaselineFootprintCache.clearCache();
      if (mounted) {
        setState(() {
          _userProfile?['electricity'] = {'kwhMonth': kwhMonth};
        });
        AppSnackBar.success(
          context,
          'Monthly usage updated to ${kwhMonth.round()} kWh. Baseline recalculated.',
        );
        _refreshPreview();
      }
    } catch (_) {
      if (mounted) {
        AppSnackBar.error(context, "Couldn't update your usage. Please try again.");
      }
    }
  }

  // -------------------------------------------------------------------------
  // Submit
  // -------------------------------------------------------------------------

  Future<void> _submitLog() async {
    // Half-filled trips used to be dropped without a word (the old :1612
    // filter). Ask instead.
    final incomplete = _form.incompleteTripIndexes;
    if (incomplete.isNotEmpty) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: dialogContext.eco.background,
          title: Text(
            incomplete.length == 1
                ? 'Incomplete trip'
                : '${incomplete.length} incomplete trips',
            style: TextStyle(
                color: dialogContext.eco.textBody),
          ),
          content: Text(
            'A trip is missing its mode or distance and won\'t be counted. Submit without it?',
            style: TextStyle(
                fontSize: 14,
                color:
                    dialogContext.eco.textBody.withValues(alpha: 0.8)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep editing',
                  style: TextStyle()),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Submit without it',
                  style: TextStyle()),
            ),
          ],
        ),
      );
      if (proceed != true) return;
      _form.removeIncompleteTrips();
    }

    setState(() => isLoading = true);

    try {
      final tz = await TokenManager.getDeviceTimezone();
      final requestBody = _form.toRequestBody(_targetDate, tz);

      final responseData = await DailyLogService.submit(requestBody);

      // Today's local cache only holds *today's* numbers.
      if (_targetDate == _today) {
        final Map<String, double> breakdownData = {};
        if (responseData['breakdown'] is Map) {
          (responseData['breakdown'] as Map).forEach((key, value) {
            breakdownData[key.toString()] = (value as num).toDouble();
          });
        }
        await CarbonFootprintData.updateData(
          (responseData['carbonFootprint'] as num).toDouble(),
          breakdownData,
        );
      }

      if (mounted && responseData['gamification'] != null) {
        context.read<EcoPointsProvider>().updateFromApiResponse(responseData);
      }

      // Refresh the home-screen widget: streak from the response, today's
      // kg when this submit was for today.
      final widgetStreak =
          (responseData['streak']?['currentStreak'] as num?)?.toInt();
      if (widgetStreak != null) {
        StreakWidgetService.update(
          streak: widgetStreak,
          todayKg: _targetDate == _today
              ? (responseData['carbonFootprint'] as num?)?.toDouble()
              : null,
          loggedToday: _targetDate == _today,
        );
      }

      await DailyLogDraftStore.clear();
      WeeklySummaryService.clearCache();

      final wasBackfill = _backfilling;
      final wasEdit = _editingExisting;
      await _loadLogs();

      if (mounted) {
        setState(() {
          _showForm = false;
          _editingExisting = false;
          _backfilling = false;
        });

        if (wasBackfill || wasEdit) {
          AppSnackBar.success(
            context,
            wasEdit ? "Today's log updated." : "Yesterday's log saved!",
          );
        } else {
          // Plain first submit for today: make it a moment.
          final totalKg =
              (responseData['carbonFootprint'] as num?)?.toDouble();
          final pointsDelta =
              (responseData['gamification']?['pointsDelta'] as num?)?.toInt();
          await CelebrationOverlay.show(
            context,
            type: CelebrationType.dayComplete,
            valueLabel: totalKg == null
                ? null
                : '${totalKg.toStringAsFixed(1)} kg CO₂e today',
            pointsEarned: pointsDelta,
          );
        }

        // Phase 5: show that the log moved challenges forward.
        final advanced =
            (responseData['challengesAdvanced'] as List?) ?? const [];
        if (advanced.isNotEmpty) {
          final first = advanced.first as Map;
          final completedCount = advanced
              .whereType<Map>()
              .where((c) => c['completed'] == true)
              .length;
          final message = advanced.length == 1
              ? (first['completed'] == true
                  ? 'Challenge completed: ${first['challengeName']} 🎉'
                  : 'Your log advanced "${first['challengeName']}" (${first['progress']}/${first['target']})')
              : completedCount > 0
                  ? 'Your log advanced ${advanced.length} challenges, $completedCount completed 🎉'
                  : 'Your log advanced ${advanced.length} challenges 🎯';
          if (mounted) AppSnackBar.success(context, message);
        }

        // Backfilled yesterday but today is still empty: offer today next.
        if (wasBackfill && _todayLog == null) {
          await _enterForm(_today);
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.error(
          context,
          "Couldn't submit your log. Please check your connection and try again.",
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------

  String _formatDateForTitle(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleDate = _backfilling
        ? DateTime.now().subtract(const Duration(days: 1))
        : DateTime.now();

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: context.eco.background,
        appBar: AppBar(
          backgroundColor: context.eco.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          automaticallyImplyLeading: false,
          // Pushed from the dashboard this page can pop back; as the tab
          // (/daily-log-nav) there is nowhere to go back to, so no button.
          leading: context.canPop()
              ? const Padding(
                  padding: EdgeInsets.only(left: 12),
                  child: Center(child: AppBackButton()),
                )
              : null,
          title: Text(
            'Daily Log - ${_formatDateForTitle(titleDate)}',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: context.eco.textBody,
            ),
          ),
        ),
        body: _isCheckingSubmission
            ? const Padding(
                padding: EdgeInsets.all(EcoTokens.page),
                child: EcoSkeleton(
                  child: Column(
                    children: [
                      SkeletonCard(height: 120),
                      SizedBox(height: EcoTokens.s16),
                      SkeletonCard(height: 220),
                      SizedBox(height: EcoTokens.s16),
                      SkeletonCard(height: 180),
                    ],
                  ),
                ),
              )
            : (_showForm
                ? Column(
                    children: [
                      LiveTotalBar(
                        totalKg: _preview?.total,
                        breakdown: _preview?.breakdown ?? const {},
                        pending: _previewPending,
                      ),
                      Expanded(child: _buildLogForm(isDark)),
                    ],
                  )
                : (_todayLog == null
                    ? const SizedBox.shrink()
                    : SubmittedView(
                        log: _todayLog!,
                        yesterdayMissing: _yesterdayLog == null,
                        onEditToday: () =>
                            _enterEditMode(_todayLog!, _today),
                        onBackfillYesterday: () => _enterForm(_yesterday),
                      ))),
      ),
    );
  }

  // ------------------------------ Form view --------------------------------

  /// One section = one EcoCard, headed by its category-colored icon.
  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required int index,
    bool optional = false,
    Widget? trailing,
    required Widget child,
  }) {
    return EcoCard(
      radius: EcoTokens.rCardLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DailyLogSectionHeader(
            title: title,
            icon: icon,
            color: color,
            optional: optional,
            index: index,
            trailing: trailing,
          ),
          const SizedBox(height: EcoTokens.s12),
          child,
        ],
      ),
    );
  }

  Widget _buildLogForm(bool isDark) {
    int sectionIndex = 0;
    final accent = context.eco.glow;
    final country =
        _userProfile?['profile']?['country'] as String? ?? 'United Kingdom';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(EcoTokens.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_backfilling || _editingExisting || _draftRestored) ...[
            _buildContextBanner(accent),
            const SizedBox(height: EcoTokens.s16),
          ],
          if (!_editingExisting && _yesterdayLog?.dailyLogDataV2 != null) ...[
            SameAsYesterdayCard(
              yesterdayKg: _yesterdayLog!.calculatedDailyCarbonFootprint,
              onApply: _onSameAsYesterdayTap,
            ),
            const SizedBox(height: EcoTokens.s20),
          ],

          _sectionCard(
            title: 'Trips Today',
            icon: Icons.directions_rounded,
            color: EcoCategoryColors.transport,
            index: sectionIndex++,
            child: TripsSection(
              state: _form,
              onChanged: _onFormChanged,
              isDark: isDark,
              epoch: _formEpoch,
              commuteTemplate: _commuteTemplate(),
            ),
          ),

          const SizedBox(height: EcoTokens.s16),

          _sectionCard(
            title: 'Home Electricity',
            icon: Icons.bolt_rounded,
            color: EcoCategoryColors.electricity,
            index: sectionIndex++,
            child: ElectricitySection(
              state: _form,
              onChanged: _onFormChanged,
              isDark: isDark,
              showDetails: showElectricityDetails,
              onToggleDetails: () => setState(
                  () => showElectricityDetails = !showElectricityDetails),
              onScanBill: _openBillScan,
            ),
          ),

          if (hasHomeFuels) ...[
            const SizedBox(height: EcoTokens.s16),
            _sectionCard(
              title: 'Home Fuels',
              icon: Icons.local_fire_department_rounded,
              color: EcoCategoryColors.homeFuels,
              index: sectionIndex++,
              child: HomeFuelsSection(
                state: _form,
                onChanged: _onFormChanged,
                isDark: isDark,
                epoch: _formEpoch,
                selectedFuels:
                    _userProfile?['homeFuels']?['selectedFuels'] as List? ??
                        [],
              ),
            ),
          ],

          const SizedBox(height: EcoTokens.s16),

          _sectionCard(
            title: 'Meals',
            icon: Icons.restaurant_rounded,
            color: EcoCategoryColors.food,
            index: sectionIndex++,
            trailing: EcoStepper(
              label: '',
              value: _form.mealsToday,
              min: 0,
              max: 10,
              onChanged: (v) {
                _form.mealsToday = v;
                _onFormChanged();
              },
              isDark: isDark,
              inline: true,
            ),
            child: MealsSection(
                state: _form, onChanged: _onFormChanged, isDark: isDark),
          ),

          const SizedBox(height: EcoTokens.s16),

          _sectionCard(
            title: 'Flights',
            icon: Icons.flight_rounded,
            color: EcoCategoryColors.flights,
            optional: true,
            index: sectionIndex++,
            child: FlightsSection(
                state: _form, onChanged: _onFormChanged, isDark: isDark),
          ),

          const SizedBox(height: EcoTokens.s16),

          _sectionCard(
            title: 'Hotel Stays',
            icon: Icons.hotel_rounded,
            color: EcoCategoryColors.hotels,
            optional: true,
            index: sectionIndex++,
            child: HotelsSection(
              state: _form,
              onChanged: _onFormChanged,
              isDark: isDark,
              defaultCountry: country,
            ),
          ),

          const SizedBox(height: EcoTokens.s16),

          _sectionCard(
            title: 'Water Usage',
            icon: Icons.water_drop_rounded,
            color: EcoCategoryColors.water,
            index: sectionIndex++,
            child: LevelSelector(
              label: 'Water usage today',
              value: _form.waterLevel,
              onChanged: (value) {
                _form.waterLevel = value;
                _onFormChanged();
              },
              isDark: isDark,
            ),
          ),

          const SizedBox(height: EcoTokens.s32),

          _buildSubmitButton(isDark),

          if (_editingExisting) ...[
            const SizedBox(height: EcoTokens.s12),
            Center(
              child: TextButton(
                onPressed: () => setState(() {
                  _showForm = false;
                  _editingExisting = false;
                }),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    fontSize: 14,
                    color: context.eco.textBody.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: EcoTokens.s24),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Map<String, dynamic>? _commuteTemplate() {
    final transport = _userProfile?['transport'];
    if (transport == null) return null;
    final mode = commuteTripMode(transport['primaryMode'] as String?);
    final km = (transport['kmPerDay'] as num?)?.toDouble() ?? 0;
    if (mode == null || km <= 0) return null;

    final modeLabel = dailyLogTransportModes
            .firstWhere((m) => m['value'] == mode,
                orElse: () => {'label': mode})['label']
        .toString();
    return {
      'mode': mode,
      'distance_km': km,
      'occupancy': (transport['occupancy'] as num?)?.toInt() ?? 1,
      'label': '$modeLabel, ${km == km.roundToDouble() ? km.toInt() : km} km',
    };
  }

  Widget _buildContextBanner(Color accent) {
    final String text;
    final IconData icon;
    if (_editingExisting) {
      text =
          "Editing today's log. Points you've earned stay put.";
      icon = Icons.edit_rounded;
    } else if (_backfilling) {
      text = 'Logging for yesterday. Your streak stays safe.';
      icon = Icons.history_toggle_off_rounded;
    } else {
      text = 'Draft restored. Pick up where you left off.';
      icon = Icons.restore_rounded;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: context.eco.textBody.withValues(alpha: 0.85),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 250.ms);
  }

  Widget _buildSubmitButton(bool isDark) {
    final accent = context.eco.glow;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isLoading ? null : _submitLog,
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: isDark ? Colors.black : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4,
          shadowColor: accent.withValues(alpha: 0.4),
        ),
        child: isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                      _editingExisting
                          ? Icons.save_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 20),
                  const SizedBox(width: 10),
                  Text(
                    _editingExisting
                        ? 'Save Changes'
                        : _backfilling
                            ? "Submit Yesterday's Log"
                            : 'Submit Daily Log',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
      ),
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2, duration: 300.ms);
  }
}
