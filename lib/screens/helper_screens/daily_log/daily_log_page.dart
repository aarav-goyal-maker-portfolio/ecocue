import 'dart:async';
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
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'carbon_footprint_data.dart';
import 'daily_log_form_state.dart';
import 'daily_log_sections.dart';
import 'daily_log_widgets.dart';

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
  final int? steps;

  const DailyLogPage({super.key, required this.steps});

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

  @override
  void initState() {
    super.initState();
    _targetDate = _dateString(DateTime.now());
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
        showElectricityDetails = _form.acHours > 0 ||
            _form.washCycles > 0 ||
            _form.dishwasherCycles > 0 ||
            _form.dryerHeatPumpCycles > 0 ||
            _form.dryerVentedCycles > 0;
      });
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
      showElectricityDetails = _form.acHours > 0 ||
          _form.washCycles > 0 ||
          _form.dishwasherCycles > 0 ||
          _form.dryerHeatPumpCycles > 0 ||
          _form.dryerVentedCycles > 0;
    });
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

  void _scheduleDraftSave() {
    if (_editingExisting) return; // server state is the source of truth
    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(const Duration(milliseconds: 600), () {
      DailyLogDraftStore.save(_targetDate, _form);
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Monthly usage updated to ${kwhMonth.round()} kWh. Baseline recalculated.',
              style: const TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: context.eco.success,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Couldn't update your usage. Please try again.",
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red,
          ),
        );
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
          backgroundColor: dialogContext.dashboardBackground,
          title: Text(
            incomplete.length == 1
                ? 'Incomplete trip'
                : '${incomplete.length} incomplete trips',
            style: TextStyle(
                fontFamily: 'Lexend',
                color: dialogContext.communityPostContent),
          ),
          content: Text(
            'A trip is missing its mode or distance and won\'t be counted. Submit without it?',
            style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color:
                    dialogContext.communityPostContent.withOpacity(0.8)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep editing',
                  style: TextStyle(fontFamily: 'Lexend')),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Submit without it',
                  style: TextStyle(fontFamily: 'Lexend')),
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

      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      final response = await http.post(
        Uri.parse('${ApiService.baseUrl}/api/daily-logs/submit'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to submit log: ${response.statusCode}');
      }

      final responseData = json.decode(response.body);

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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                wasEdit
                    ? "Today's log updated."
                    : "Yesterday's log saved!",
                style: const TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: context.eco.success,
            ),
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text(message, style: const TextStyle(fontFamily: 'Lexend')),
              backgroundColor: context.eco.success,
            ),
          );
        }

        // Backfilled yesterday but today is still empty: offer today next.
        if (wasBackfill && _todayLog == null) {
          await _enterForm(_today);
        }

        if (!wasBackfill && !wasEdit) {
          await _maybeAskNotificationPermission();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Couldn't submit your log. Please check your connection and try again.",
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  /// One-time contextual notification ask (Design E). Only fires if the OS
  /// permission isn't granted and we've never shown the pitch before.
  Future<void> _maybeAskNotificationPermission() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('notif_prompt_shown') ?? false) return;

      final granted = await NotificationService.isPermissionGranted();
      if (granted) return;

      await prefs.setBool('notif_prompt_shown', true);
      if (mounted) {
        context.push('/notification-permission?from=daily-log');
      }
    } catch (_) {
      // Never let the permission pitch break the submit flow.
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
        backgroundColor: context.dashboardBackground,
        appBar: AppBar(
          backgroundColor: context.dashboardBackground,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          automaticallyImplyLeading: false,
          title: Text(
            'Daily Log - ${_formatDateForTitle(titleDate)}',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: context.communityPostContent,
            ),
          ),
        ),
        body: _isCheckingSubmission
            ? const Center(child: CircularProgressIndicator())
            : (_showForm ? _buildLogForm(isDark) : _buildSubmittedState()),
      ),
    );
  }

  // --------------------------- Submitted view -----------------------------

  Widget _buildSubmittedState() {
    final accent = context.eco.glow;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [accent, accent.withOpacity(0.7)],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: accent.withOpacity(0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: Colors.white, size: 36),
                ),
                const SizedBox(height: 16),
                Text(
                  "Today's log submitted!",
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: context.communityPostContent,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'You can edit it any time before midnight',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    color: context.communityPostContent.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 20),
                if (_todayLog != null) _buildTodayFootprintCard(),
                const SizedBox(height: 20),
                if (_todayLog?.dailyLogDataV2 != null)
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () => _enterEditMode(_todayLog!, _today),
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: const Text(
                        "Edit today's log",
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: accent,
                        side: BorderSide(color: accent.withOpacity(0.6)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                if (_yesterdayLog == null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () => _enterForm(_yesterday),
                      icon: const Icon(Icons.history_toggle_off_rounded,
                          size: 18),
                      label: const Text(
                        'Backfill yesterday',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            context.communityPostContent.withOpacity(0.8),
                        side: BorderSide(
                            color:
                                context.communityPostContent.withOpacity(0.25)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => context.push('/daily-log-history'),
                    icon: const Icon(Icons.history_rounded, size: 20),
                    label: const Text(
                      'View Previous Logs',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.communityPostContent,
                      foregroundColor: context.dashboardBackground,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTodayFootprintCard() {
    final log = _todayLog!;
    final total = log.calculatedDailyCarbonFootprint;
    final breakdown = log.carbonBreakdown;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? Colors.white : Colors.black;
    final accent = context.eco.glow;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: baseColor.withOpacity(isDark ? 0.04 : 0.03),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: baseColor.withOpacity(isDark ? 0.08 : 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.eco_rounded, color: accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Today's Footprint",
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.communityPostContent,
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    total.toStringAsFixed(1),
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: context.communityPostContent,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      ' kg',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildBreakdownRow('Transport', breakdown.transport, total,
              Icons.directions_car_rounded, EcoCategoryColors.transport),
          const SizedBox(height: 8),
          _buildBreakdownRow(
              'Food',
              breakdown.food > 0 ? breakdown.food : breakdown.diet,
              total,
              Icons.restaurant_rounded,
              EcoCategoryColors.food),
          const SizedBox(height: 8),
          _buildBreakdownRow('Electricity', breakdown.electricity, total,
              Icons.bolt_rounded, EcoCategoryColors.electricity),
          if (breakdown.homeFuels > 0) ...[
            const SizedBox(height: 8),
            _buildBreakdownRow('Home Fuels', breakdown.homeFuels, total,
                Icons.local_fire_department_rounded, EcoCategoryColors.homeFuels),
          ],
          if (breakdown.lifestyle > 0) ...[
            const SizedBox(height: 8),
            _buildBreakdownRow('Lifestyle', breakdown.lifestyle, total,
                Icons.devices_rounded, EcoCategoryColors.lifestyle),
          ],
          if (breakdown.flights > 0) ...[
            const SizedBox(height: 8),
            _buildBreakdownRow('Flights', breakdown.flights, total,
                Icons.flight_rounded, EcoCategoryColors.flights),
          ],
          if (breakdown.hotels > 0) ...[
            const SizedBox(height: 8),
            _buildBreakdownRow('Hotels', breakdown.hotels, total,
                Icons.hotel_rounded, EcoCategoryColors.hotels),
          ],
          if (breakdown.water > 0) ...[
            const SizedBox(height: 8),
            _buildBreakdownRow('Water', breakdown.water, total,
                Icons.water_drop_rounded, EcoCategoryColors.water),
          ],
        ],
      ),
    );
  }

  Widget _buildBreakdownRow(
      String label, double value, double total, IconData icon, Color color) {
    final percentage = total > 0 ? (value / total * 100).round() : 0;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: context.communityPostContent.withOpacity(0.85),
                    ),
                  ),
                  // kg first, percent alongside — not %-only
                  Text(
                    '${value.toStringAsFixed(1)} kg · $percentage%',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: percentage / 100,
                  backgroundColor:
                      (isDark ? Colors.white : Colors.black).withOpacity(0.06),
                  valueColor: AlwaysStoppedAnimation(color),
                  minHeight: 5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ------------------------------ Form view --------------------------------

  Widget _buildLogForm(bool isDark) {
    int sectionIndex = 0;
    final accent = context.eco.glow;
    final country =
        _userProfile?['profile']?['country'] as String? ?? 'United Kingdom';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_backfilling || _editingExisting || _draftRestored) ...[
            _buildContextBanner(accent),
            const SizedBox(height: 16),
          ],
          if (!_editingExisting && _yesterdayLog?.dailyLogDataV2 != null) ...[
            _buildSameAsYesterdayChip(accent),
            const SizedBox(height: 20),
          ],

          DailyLogSectionHeader(
              title: 'Trips Today',
              icon: Icons.directions_rounded,
              index: sectionIndex++),
          const SizedBox(height: 12),
          TripsSection(
            state: _form,
            onChanged: _onFormChanged,
            isDark: isDark,
            epoch: _formEpoch,
            commuteTemplate: _commuteTemplate(),
          ),

          const SizedBox(height: 28),

          DailyLogSectionHeader(
              title: 'Home Electricity',
              icon: Icons.bolt_rounded,
              index: sectionIndex++),
          const SizedBox(height: 12),
          ElectricitySection(
            state: _form,
            onChanged: _onFormChanged,
            isDark: isDark,
            showDetails: showElectricityDetails,
            onToggleDetails: () => setState(
                () => showElectricityDetails = !showElectricityDetails),
            onScanBill: _openBillScan,
          ),

          if (hasHomeFuels) ...[
            const SizedBox(height: 28),
            DailyLogSectionHeader(
                title: 'Home Fuels',
                icon: Icons.local_fire_department_rounded,
                index: sectionIndex++),
            const SizedBox(height: 12),
            HomeFuelsSection(
              state: _form,
              onChanged: _onFormChanged,
              isDark: isDark,
              epoch: _formEpoch,
              selectedFuels:
                  _userProfile?['homeFuels']?['selectedFuels'] as List? ?? [],
            ),
          ],

          const SizedBox(height: 28),

          DailyLogSectionHeader(
            title: 'Meals',
            icon: Icons.restaurant_rounded,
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
          ),
          const SizedBox(height: 12),
          MealsSection(state: _form, onChanged: _onFormChanged, isDark: isDark),

          const SizedBox(height: 28),

          DailyLogSectionHeader(
              title: 'Flights',
              icon: Icons.flight_rounded,
              optional: true,
              index: sectionIndex++),
          const SizedBox(height: 12),
          FlightsSection(
              state: _form, onChanged: _onFormChanged, isDark: isDark),

          const SizedBox(height: 28),

          DailyLogSectionHeader(
              title: 'Hotel Stays',
              icon: Icons.hotel_rounded,
              optional: true,
              index: sectionIndex++),
          const SizedBox(height: 12),
          HotelsSection(
            state: _form,
            onChanged: _onFormChanged,
            isDark: isDark,
            defaultCountry: country,
          ),

          const SizedBox(height: 28),

          DailyLogSectionHeader(
              title: 'Water Usage',
              icon: Icons.water_drop_rounded,
              index: sectionIndex++),
          const SizedBox(height: 12),
          LevelSelector(
            label: 'Water usage today',
            value: _form.waterLevel,
            onChanged: (value) {
              _form.waterLevel = value;
              _onFormChanged();
            },
            isDark: isDark,
          ),

          const SizedBox(height: 40),

          _buildSubmitButton(isDark),

          if (_editingExisting) ...[
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: () => setState(() {
                  _showForm = false;
                  _editingExisting = false;
                }),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    color: context.communityPostContent.withOpacity(0.6),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 24),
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
        color: accent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 13,
                color: context.communityPostContent.withOpacity(0.85),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 250.ms);
  }

  Widget _buildSameAsYesterdayChip(Color accent) {
    return GestureDetector(
      onTap: _applySameAsYesterday,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: accent.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accent.withOpacity(0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.replay_rounded, size: 18, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Same as yesterday',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                size: 18, color: accent.withOpacity(0.7)),
          ],
        ),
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
          shadowColor: accent.withOpacity(0.4),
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
                        fontFamily: 'Lexend',
                        fontSize: 16,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
      ),
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2, duration: 300.ms);
  }
}
