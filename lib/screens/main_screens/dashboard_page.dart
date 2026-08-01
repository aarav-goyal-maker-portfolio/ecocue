import 'package:ecohealth/utils/carbon_equivalents.dart';
import 'package:ecohealth/services/streak_widget_service.dart';
import 'dart:async';
import 'package:ecohealth/constants/AppColors.dart';
import 'dart:convert';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/provider/user_profile_provider.dart';
import 'package:ecohealth/models/climate_news_models.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/climate_news_service.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/services/onboarding_service.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:ecohealth/widgets/climate_news_card.dart';
import 'package:ecohealth/widgets/custom_fab.dart';
import 'package:ecohealth/models/ai_tip_models.dart';
import 'package:ecohealth/services/ai_tips_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ecohealth/widgets/cached_profile_image.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Eco tips
  List<MapEntry<String, String>> tips = [];
  bool isLoadingTips = false;

  // Tip carousel
  final PageController _tipCarouselController = PageController(viewportFraction: 0.92);
  int _currentTipIndex = 0;
  Timer? _tipAutoScrollTimer;
  Timer? _tipResumeTimer; // Timer to resume auto-scroll after manual swipe
  bool _isUserSwiping = false; // Track if user is manually interacting

  // User profile is now managed by UserProfileProvider

  // Weekly summary for chart
  WeeklySummary? _weeklySummary;
  bool _isLoadingWeeklySummary = false;

  // Chart time range selector
  int _selectedTimeRange = 7; // 7, 14, or 30 days

  // Climate news
  List<ClimateNewsArticle> _climateNews = [];
  bool _isLoadingNews = false;

  // Baseline footprint from survey
  double? _baselineFootprint;

  // Streak-transparency events (U8): what the backend did to the streak
  List<Map<String, dynamic>> _streakEvents = [];

  // Weekly digest card (Phase 5)
  Map<String, dynamic>? _digest;
  bool _digestDismissed = false;


  @override
  void initState() {
    super.initState();
    _loadStreakEvents();
    _loadPhase5Extras();
    // Mark that user has successfully reached the dashboard
    // This helps distinguish returning users from mid-onboarding users
    OnboardingService.markAppUsed();

    // Warm-start from splash prefetch cache (avoid loader flash)
    if (WeeklySummaryService.isCacheFresh) {
      _weeklySummary = WeeklySummaryService.cachedSummary;
    }
    if (BaselineFootprintCache.isCacheFresh) {
      _baselineFootprint = BaselineFootprintCache.cachedFootprint;
    }

    _loadTips();
    _loadWeeklySummary();
    _loadClimateNews();
    _loadBaselineFootprint();
  }

  Future<void> _loadWeeklySummary() async {
    // Check cache first (populated by splash screen)
    if (WeeklySummaryService.isCacheFresh) {
      final cached = WeeklySummaryService.cachedSummary;
      if (cached != null && mounted) {
        setState(() {
          _weeklySummary = cached;
          _isLoadingWeeklySummary = false;
        });
        _pushWidgetChart(cached);
        return;
      }
    }

    setState(() {
      _isLoadingWeeklySummary = true;
    });

    try {
      final summary = await WeeklySummaryService.getWeeklySummary();
      if (mounted) {
        setState(() {
          _weeklySummary = summary;
          _isLoadingWeeklySummary = false;
        });
        if (summary != null) _pushWidgetChart(summary);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _weeklySummary = null;
          _isLoadingWeeklySummary = false;
        });
      }
    }
  }

  /// Feed the home-screen widget's mini chart: last 7 calendar days
  /// (oldest→today, null = unlogged) plus the goal line.
  void _pushWidgetChart(WeeklySummary summary) {
    if (!mounted) return;
    final byDate = <String, double>{
      for (final log in summary.dailyLogs)
        log.date: log.calculatedDailyCarbonFootprint,
    };
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final now = DateTime.now();
    final values = <double?>[];
    final labels = <String>[];
    for (int i = 6; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';
      values.add(byDate[key]);
      labels.add(letters[d.weekday - 1]);
    }
    final goal = (context.read<UserProfileProvider>().profile?['dailyTargetKg']
            as num?)
        ?.toDouble();
    StreakWidgetService.updateChart(
        last7: values, labels: labels, goalKg: goal);
  }

  Future<void> _loadTips() async {
    try {
      setState(() {
        isLoadingTips = true;
      });

      final tipResponse = await AiTipsService.getTodaysTip();

      if (tipResponse != null && tipResponse.success) {
        final tipEntries = tipResponse.tips.entries.toList();

        setState(() {
          tips = tipEntries;
          isLoadingTips = false;
        });

        // Start auto-scroll timer after tips are loaded
        _startTipAutoScroll();
      } else {
        setState(() {
          tips = [];
          isLoadingTips = false;
        });
      }
    } catch (e) {
      setState(() {
        tips = [];
        isLoadingTips = false;
      });
    }
  }

  void _startTipAutoScroll() {
    _tipAutoScrollTimer?.cancel();
    if (tips.length <= 1) return;

    _tipAutoScrollTimer = Timer.periodic(const Duration(seconds: 8), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      // Don't auto-scroll if user is currently swiping
      if (_isUserSwiping) return;

      final nextIndex = (_currentTipIndex + 1) % tips.length.clamp(0, 4);
      _tipCarouselController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  void _stopTipAutoScroll() {
    _tipAutoScrollTimer?.cancel();
    _tipAutoScrollTimer = null;
  }

  void _onUserSwipeStart() {
    _isUserSwiping = true;
    _tipResumeTimer?.cancel();
    _stopTipAutoScroll();
  }

  void _onUserSwipeEnd() {
    _isUserSwiping = false;
    // Resume auto-scroll after 10 seconds of no interaction
    _tipResumeTimer?.cancel();
    _tipResumeTimer = Timer(const Duration(seconds: 10), () {
      if (mounted) {
        _startTipAutoScroll();
      }
    });
  }

  Future<void> _loadClimateNews() async {
    setState(() {
      _isLoadingNews = true;
    });

    try {
      final articles = await ClimateNewsService.getClimateNews();
      if (mounted) {
        setState(() {
          _climateNews = articles;
          _isLoadingNews = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading climate news: $e');
      if (mounted) {
        setState(() {
          _climateNews = [];
          _isLoadingNews = false;
        });
      }
    }
  }


  Future<void> _loadBaselineFootprint() async {
    // Check cache first (populated by splash screen)
    if (BaselineFootprintCache.isCacheFresh) {
      final cached = BaselineFootprintCache.cachedFootprint;
      if (cached != null && mounted) {
        setState(() => _baselineFootprint = cached);
        return;
      }
    }

    try {
      // Fetch and cache (will return cached if still fresh)
      final footprint = await BaselineFootprintCache.fetchAndCache();

      if (mounted) {
        setState(() => _baselineFootprint = footprint);
      }
    } catch (e) {
      debugPrint('Error loading baseline footprint: $e');
    }
  }

  void _navigateToCarbonFootprintResult() {
    if (_baselineFootprint == null || _baselineFootprint! <= 0) return;

    final cachedData = BaselineFootprintCache.cachedFullData;
    final breakdown = cachedData?['breakdown'] ?? {};
    final userProfile = context.read<UserProfileProvider>().profile;

    HapticFeedback.lightImpact();
    context.push(
      '/carbon-footprint-result/${_baselineFootprint!.toDouble()}',
      extra: {
        'electricity': breakdown['electricity'],
        'homeFuels': breakdown['homeFuels'],
        'transport': breakdown['transport'],
        'flights': breakdown['flights'],
        'food': breakdown['food'],
        'lifestyle': breakdown['lifestyle'],
        'country': userProfile?['country'],
        'fromDashboard': true,
        // Full carbon-profile response (methodology-v2 fields included)
        'carbonData': cachedData,
      },
    );
  }

  Future<void> _loadStreakEvents() async {
    try {
      final token = await TokenManager.getValidAccessToken();
      if (token == null) return;
      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/api/gamification/events?limit=5'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200 && mounted) {
        final data = json.decode(response.body);
        setState(() {
          _streakEvents = ((data['events'] as List?) ?? [])
              .whereType<Map>()
              .map((e) => e.map((k, v) => MapEntry(k.toString(), v)))
              .toList();
        });
      }
    } catch (_) {
      // The strip is purely informational — never block the dashboard.
    }
  }

  /// Pull-to-refresh: force-refresh everything the dashboard shows.
  Future<void> _refreshAll() async {
    await _loadStreakEvents();
    await _loadPhase5Extras();
    await Future.wait([
      WeeklySummaryService.getWeeklySummary(forceRefresh: true)
          .then((summary) {
        if (mounted) setState(() => _weeklySummary = summary);
      }),
      BaselineFootprintCache.fetchAndCache(forceRefresh: true)
          .then((footprint) {
        if (mounted) setState(() => _baselineFootprint = footprint);
      }),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: LogTodayFab(),
      backgroundColor: context.eco.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshAll,
          color: context.eco.glow,
          child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 0. Welcome Header with Profile
              _buildWelcomeHeader(context),
              const SizedBox(height: 24),

              // Quick-log card: the daily loop's front door
              _buildQuickLogCard(context),
              const SizedBox(height: 16),

              // Weekly digest card (Phase 5)
              ..._buildWeeklyDigestCard(context),

              // 1. EcoPoints Banner Section (tappable to open leaderboard)
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/leaderboard');
                },
                child: Stack(
                  children: [
                    _buildEcoPointsBanner(context),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: context.eco.glow.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.leaderboard_rounded,
                          size: 18,
                          color: context.eco.glow,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // Streak transparency: surface what the backend did (U8)
              ..._buildStreakEventStrip(context),

              // 2. Line Chart with Time Range Selector (Carbon Footprint)
              _buildChartSection(context),
              const SizedBox(height: 16),

              // Leaderboard Quick Access Card
              _buildLeaderboardCard(context),
              const SizedBox(height: 30),

              // 4. Eco Tips Cards (Redesigned)
              _buildEcoTipsSection(context),
              const SizedBox(height: 30),

              // 5. Climate News Section (NEW)
              _buildClimateNewsSection(context),
              const SizedBox(height: 30),
            ],
          ),
          ),
        ),
      ),
    );
  }

  Future<void> _loadPhase5Extras() async {
    try {
      final token = await TokenManager.getValidAccessToken();
      if (token == null) return;
      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

      // Latest weekly digest
      final digestResponse = await http
          .get(Uri.parse('${ApiService.baseUrl}/api/user/digest/latest'),
              headers: headers)
          .timeout(const Duration(seconds: 8));
      if (digestResponse.statusCode == 200) {
        final digest =
            json.decode(digestResponse.body)['data']?['digest'] as Map?;
        bool dismissed = false;
        if (digest != null) {
          final prefs = await SharedPreferences.getInstance();
          dismissed =
              prefs.getBool('digest_dismissed_${digest['isoWeek']}') ?? false;
        }
        if (mounted) {
          setState(() {
            _digest = digest?.map((k, v) => MapEntry(k.toString(), v));
            _digestDismissed = dismissed;
          });
        }
      }
    } catch (_) {
      // Cards are optional extras; the dashboard works without them.
    }
  }

  Future<void> _dismissDigest() async {
    final isoWeek = _digest?['isoWeek'];
    setState(() => _digestDismissed = true);
    if (isoWeek != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('digest_dismissed_$isoWeek', true);
    }
  }

  // =====================================================
  // Weekly digest card (Phase 5)
  // =====================================================
  List<Widget> _buildWeeklyDigestCard(BuildContext context) {
    final digest = _digest;
    if (digest == null || _digestDismissed) return const [];
    final createdAt = DateTime.tryParse(digest['createdAt'] as String? ?? '');
    if (createdAt == null ||
        DateTime.now().difference(createdAt).inDays > 3) {
      return const [];
    }
    final avgKg = (digest['avgKg'] as num?)?.toDouble();
    if (avgKg == null) return const [];
    final deltaPct = (digest['deltaPct'] as num?)?.toDouble();
    final insight = digest['insight'] as String?;
    final improved = deltaPct != null && deltaPct <= 0;

    return [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.eco.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.eco.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.calendar_month_rounded,
                    size: 18, color: context.eco.glow),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your week in carbon',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.eco.textPrimary,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _dismissDigest,
                  child: Icon(Icons.close_rounded,
                      size: 18, color: context.eco.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  avgKg.toStringAsFixed(1),
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    height: 1,
                    color: context.eco.textPrimary,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 2),
                  child: Text(
                    'kg/day avg · ${digest['daysLogged']} day${digest['daysLogged'] == 1 ? '' : 's'} logged',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 12,
                      color: context.eco.textSecondary,
                    ),
                  ),
                ),
                if (deltaPct != null) ...[
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (improved ? context.eco.glow : Colors.red)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${improved ? '↓' : '↑'} ${deltaPct.abs().toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: improved ? context.eco.glow : Colors.red,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (insight != null) ...[
              const SizedBox(height: 8),
              Text(
                insight,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  color: context.eco.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
    ];
  }

  // =====================================================
  // Streak-transparency strip (U8): show the most recent
  // streak event from the last 7 days, kindly worded.
  // =====================================================
  List<Widget> _buildStreakEventStrip(BuildContext context) {
    Map<String, dynamic>? recent;
    for (final event in _streakEvents) {
      final type = event['type'];
      if (type != 'streak_lost' && type != 'streak_freeze_used') continue;
      final createdAt = DateTime.tryParse(event['createdAt'] as String? ?? '');
      if (createdAt == null ||
          DateTime.now().difference(createdAt).inDays > 7) {
        continue;
      }
      recent = event;
      break;
    }
    if (recent == null) return const [];

    final previousStreak = (recent['previousStreak'] as num?)?.toInt() ?? 0;
    if (previousStreak < 1) return const [];

    final isFreeze = recent['type'] == 'streak_freeze_used';
    final message = isFreeze
        ? 'Streak freeze used ❄️ Your $previousStreak-day streak survived a missed day.'
        : 'Your $previousStreak-day streak ended. No points lost. Log today to restart!';

    return [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: context.eco.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.eco.outline),
        ),
        child: Row(
          children: [
            Icon(
              isFreeze
                  ? Icons.ac_unit_rounded
                  : Icons.local_fire_department_outlined,
              size: 20,
              color: isFreeze ? const Color(0xFF4FC3F7) : context.eco.warning,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 13,
                  color: context.eco.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
    ];
  }

  // =====================================================
  // Quick-log card — log today / edit today / backfill
  // =====================================================
  Widget _buildQuickLogCard(BuildContext context) {
    final eco = context.eco;
    final now = DateTime.now();
    final today =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    final yesterdayDate = now.subtract(const Duration(days: 1));
    final yesterday =
        "${yesterdayDate.year}-${yesterdayDate.month.toString().padLeft(2, '0')}-${yesterdayDate.day.toString().padLeft(2, '0')}";

    final todayLog = _weeklySummary?.getDailyLogByDate(today);
    final yesterdayMissing =
        _weeklySummary != null && _weeklySummary!.getDailyLogByDate(yesterday) == null;
    final logged = todayLog != null;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        context.push('/daily-log');
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: logged ? context.eco.surface : eco.glow.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: logged ? context.eco.outline : eco.glow.withValues(alpha: 0.45),
            width: logged ? 1 : 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: eco.glow.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                logged ? Icons.check_circle_rounded : Icons.edit_calendar_rounded,
                color: eco.glow,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    logged
                        ? 'Logged today · ${todayLog.calculatedDailyCarbonFootprint.toStringAsFixed(1)} kg'
                        : 'Log your day',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: context.eco.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    logged
                        ? (yesterdayMissing
                            ? 'Edit today or backfill yesterday'
                            : 'Tap to view or edit before midnight')
                        : (yesterdayMissing
                            ? 'Log today or backfill yesterday'
                            : 'Takes under a minute'),
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 13,
                      color: context.eco.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.eco.textSecondary),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // 0. Welcome Header with Profile Picture
  // =====================================================
  Widget _buildWelcomeHeader(BuildContext context) {
    final userProfile = context.watch<UserProfileProvider>().profile;
    final userName = userProfile?['name'] ?? userProfile?['displayName'] ?? 'there';
    final firstName = userName.split(' ').first;
    final profilePictureUrl = userProfile?['profilePictureUrl'];

    return Row(
      children: [
        // Profile Picture
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: context.eco.glow.withValues(alpha: 0.2),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: CachedProfileImage(
            imageUrl: profilePictureUrl,
            size: 52,
            fallbackInitial: firstName,
            showBorder: true,
            borderColor: context.eco.glow.withValues(alpha: 0.5),
            borderWidth: 2,
          ),
        ),
        const SizedBox(width: 16),

        // Greeting Text
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back,',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  color: context.eco.textSecondary,
                ),
              ),
              Text(
                firstName,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: context.eco.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =====================================================
  // 1. EcoPoints Banner Section
  // =====================================================
  Widget _buildEcoPointsBanner(BuildContext context) {
    return Consumer<EcoPointsProvider>(
      builder: (context, provider, child) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.eco.surfaceAlt,
                context.eco.surface,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: context.eco.glow.withOpacity(0.3),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: context.eco.glow.withOpacity(0.15),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Large Points Display
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [
                        AppColors.ecoPointsGold,
                        context.eco.glow,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ).createShader(bounds),
                    child: const Icon(
                      Icons.eco_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  const SizedBox(width: 12),
                  provider.isLoading
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: context.eco.textPrimary,
                          ),
                        )
                      : Text(
                          '${provider.currentPoints}',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                            color: context.eco.textPrimary,
                          ),
                        ),
                  const SizedBox(width: 8),
                  Text(
                    'points',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: context.eco.textSecondary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Streak Badges Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildStreakBadge(
                    context: context,
                    icon: Icons.calendar_today_rounded,
                    label: 'Daily Log',
                    value: provider.dailyLogStreak,
                    color: AppColors.postLikedColor,
                  ),
                  Container(
                    width: 1,
                    height: 40,
                    color: context.eco.textSecondary.withOpacity(0.2),
                  ),
                  _buildStreakBadge(
                    context: context,
                    icon: Icons.forum_rounded,
                    label: 'Posts',
                    value: provider.communityPostStreak,
                    color: context.eco.accent,
                  ),
                ],
              ),
              if (provider.streakFreezes > 0) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.ac_unit_rounded,
                        size: 14, color: Color(0xFF4FC3F7)),
                    const SizedBox(width: 5),
                    Text(
                      '${provider.streakFreezes} streak freeze${provider.streakFreezes == 1 ? '' : 's'} ready',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: context.eco.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // =====================================================
  // Leaderboard Quick Access Card
  // =====================================================
  Widget _buildLeaderboardCard(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        context.push('/leaderboard');
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.eco.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.eco.outline),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.eco.glow.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.emoji_events_rounded,
                color: context.eco.glow,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Leaderboard',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: context.eco.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'See where you rank globally',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 13,
                      color: context.eco.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: context.eco.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakBadge({
    required BuildContext context,
    required IconData icon,
    required String label,
    required int value,
    required Color color,
  }) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 6),
            Text(
              '$value',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: context.eco.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '$label Streak',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: context.eco.textSecondary,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // 2. Line Chart Section with Time Range Selector
  // =====================================================
  Widget _buildChartSection(BuildContext context) {
    return Container(
      width: double.infinity,
      height: MediaQuery.of(context).size.height * 0.42,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      decoration: BoxDecoration(
        color: context.eco.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.eco.outline, width: 1),
      ),
      child: _isLoadingWeeklySummary
          ? const Center(child: CircularProgressIndicator())
          : _buildLineChart(context),
    );
  }

  Widget _buildLineChart(BuildContext context) {
    // Generate days based on selected time range
    final List<DateTime> days = List.generate(_selectedTimeRange, (index) {
      return DateTime.now().subtract(Duration(days: _selectedTimeRange - 1 - index));
    });

    // Honest chart data: days without a log become GAPS in the line
    // (FlSpot.nullSpot), never fake zeros. The headline average is computed
    // from exactly the days the chart draws.
    double totalFootprint = 0.0;
    int daysWithData = 0;
    List<FlSpot> spots = [];

    for (int i = 0; i < days.length; i++) {
      final currentDate = days[i];
      final dateString =
          "${currentDate.year}-${currentDate.month.toString().padLeft(2, '0')}-${currentDate.day.toString().padLeft(2, '0')}";

      final matchingLog = _weeklySummary?.getDailyLogByDate(dateString);
      if (matchingLog != null) {
        final carbonFootprint = matchingLog.calculatedDailyCarbonFootprint;
        spots.add(FlSpot(i.toDouble(), carbonFootprint));
        totalFootprint += carbonFootprint;
        daysWithData++;
      } else {
        spots.add(FlSpot.nullSpot);
      }
    }

    // Calculate average daily footprint from logged days
    final averageDailyFootprint = daysWithData > 0 ? totalFootprint / daysWithData : 0.0;

    // Compare against the baseline's comparableDaily when the server
    // provides it (methodology v2): daily logs measure the same categories,
    // so like is compared with like. Falls back to the legacy total.
    final comparableBaseline =
        ((BaselineFootprintCache.cachedFullData?['comparableDaily']
                    as Map?)?['total'] as num?)
            ?.toDouble();
    final baselineForComparison = comparableBaseline ?? _baselineFootprint;
    final hasValidData = daysWithData > 0 &&
        baselineForComparison != null &&
        baselineForComparison > 0;
    final percentageChange = hasValidData
        ? ((averageDailyFootprint - baselineForComparison) /
            baselineForComparison *
            100)
        : 0.0;

    // Y-axis scales to the data (no artificial 30 kg floor).
    final dataYs = spots.where((s) => !s.isNull()).map((s) => s.y).toList();
    double maxY = dataYs.isNotEmpty
        ? dataYs.reduce((a, b) => a > b ? a : b) * 1.25
        : 10.0;
    if (maxY < 5) maxY = 5;

    // Self-set goal (retention): drawn as a dashed line on the chart and a
    // status chip under the headline.
    final goalKg = (context
            .watch<UserProfileProvider>()
            .profile?['dailyTargetKg'] as num?)
        ?.toDouble();
    if (goalKg != null && goalKg * 1.15 > maxY) maxY = goalKg * 1.15;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with title and time range selector
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Carbon Footprint',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: context.eco.textPrimary,
              ),
            ),
            _buildTimeRangeSelector(context),
          ],
        ),
        const SizedBox(height: 12),

        // Baseline footprint chip (tappable to view full result page)
        if (_baselineFootprint != null && _baselineFootprint! > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: _navigateToCarbonFootprintResult,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: context.eco.glow.withOpacity(context.isDarkMode ? 0.15 : 0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: context.eco.glow.withOpacity(0.30),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.eco_rounded,
                      size: 16,
                      color: context.eco.glow,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      comparableBaseline != null
                          ? 'Typical day: ${comparableBaseline.toStringAsFixed(1)} kg'
                          : 'Baseline: ${_baselineFootprint!.toStringAsFixed(1)} kg',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: context.eco.glow,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: context.eco.glow.withOpacity(0.7),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Total and percentage change
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              averageDailyFootprint.toStringAsFixed(1),
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: context.eco.textPrimary,
              ),
            ),
            const SizedBox(width: 4),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'kg CO2e/day',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  color: context.eco.textSecondary,
                ),
              ),
            ),
            // Only show percentage change if we have daily log data
            if (hasValidData) ...[
              const SizedBox(width: 12),
              Builder(
                builder: (context) {
                  // Determine color and icon based on change direction
                  // Increased footprint = bad = red
                  // Decreased footprint = good = green
                  // No change = neutral = grey
                  final Color indicatorColor;
                  final IconData indicatorIcon;

                  if (percentageChange > 0) {
                    // Footprint increased - bad (red)
                    indicatorColor = Colors.red;
                    indicatorIcon = Icons.arrow_upward;
                  } else if (percentageChange < 0) {
                    // Footprint decreased - good (green)
                    indicatorColor = context.eco.glow;
                    indicatorIcon = Icons.arrow_downward;
                  } else {
                    // No change - neutral (grey)
                    indicatorColor = Colors.grey;
                    indicatorIcon = Icons.remove;
                  }

                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: indicatorColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          indicatorIcon,
                          size: 14,
                          color: indicatorColor,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${percentageChange.abs().toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: indicatorColor,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ),
        // Make the number mean something ("≈ driving 42 km"); tap cycles
        // through comparisons. The goal chip sits alongside.
        Row(
          children: [
            if (hasValidData && averageDailyFootprint > 0)
              Flexible(
                child: CarbonEquivalenceChip(
                  kg: averageDailyFootprint,
                  color: context.eco.textSecondary,
                ),
              ),
            const Spacer(),
            _buildGoalChip(context, goalKg,
                hasValidData ? averageDailyFootprint : null),
          ],
        ),
        const SizedBox(height: 16),

        // Line Chart (or an honest empty/error state — never fake zeros)
        Expanded(
          child: daysWithData == 0
              ? _buildChartEmptyState(context)
              : LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 4,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: context.eco.outline.withOpacity(0.5),
                  strokeWidth: 1,
                  dashArray: [5, 5],
                ),
              ),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    interval: _getBottomTitleInterval(),
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index >= 0 && index < days.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            _getDateLabel(days[index]),
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 11,
                              color: context.eco.textSecondary,
                            ),
                          ),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 34,
                    interval: maxY / 4,
                    getTitlesWidget: (value, meta) => Text(
                      value >= 10
                          ? value.toStringAsFixed(0)
                          : value.toStringAsFixed(1),
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 11,
                        color: context.eco.textSecondary,
                      ),
                    ),
                  ),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              borderData: FlBorderData(show: false),
              minX: 0,
              maxX: (_selectedTimeRange - 1).toDouble(),
              minY: 0,
              maxY: maxY,
              extraLinesData: goalKg == null
                  ? null
                  : ExtraLinesData(
                      horizontalLines: [
                        HorizontalLine(
                          y: goalKg,
                          color:
                              context.eco.accent.withValues(alpha: 0.7),
                          strokeWidth: 1.5,
                          dashArray: [6, 4],
                          label: HorizontalLineLabel(
                            show: true,
                            alignment: Alignment.topRight,
                            padding: const EdgeInsets.only(
                                right: 4, bottom: 2),
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: context.eco.accent,
                            ),
                            labelResolver: (_) =>
                                'Goal ${goalKg.toStringAsFixed(1)}',
                          ),
                        ),
                      ],
                    ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  curveSmoothness: 0.3,
                  color: context.eco.accent,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, barData, index) {
                      return FlDotCirclePainter(
                        radius: 4,
                        color: context.eco.accent,
                        strokeWidth: 2,
                        strokeColor: context.eco.surface,
                      );
                    },
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        context.eco.accent.withOpacity(0.3),
                        context.eco.accent.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ],
              lineTouchData: LineTouchData(
                enabled: true,
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (spot) => context.eco.surface,
                  tooltipBorder: BorderSide(color: context.eco.outline),
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final index = spot.x.toInt();
                      final date = index < days.length ? days[index] : DateTime.now();
                      return LineTooltipItem(
                        '${_getFullDateLabel(date)}\n${spot.y.toStringAsFixed(1)} kg',
                        TextStyle(
                          fontFamily: 'Lexend',
                          color: context.eco.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      );
                    }).toList();
                  },
                ),
                handleBuiltInTouches: true,
              ),
            ),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          ),
        ),
      ],
    );
  }

  Widget _buildTimeRangeSelector(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.eco.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [7, 14, 30].map((days) {
          final isSelected = _selectedTimeRange == days;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedTimeRange = days;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? context.eco.accent
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${days}D',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? Colors.white
                      : context.eco.textSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Goal chip under the headline: shows on-track/over status against the
  /// self-set target, or a quiet "Set a goal" nudge when none exists.
  /// Tapping either opens /set-goal.
  Widget _buildGoalChip(
      BuildContext context, double? goalKg, double? currentAvg) {
    final eco = context.eco;

    if (goalKg == null) {
      return InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.push('/set-goal'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.flag_outlined, size: 15, color: eco.accent),
              const SizedBox(width: 4),
              Text(
                'Set a goal',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: eco.accent,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final onTrack = currentAvg != null && currentAvg <= goalKg;
    final chipColor =
        currentAvg == null ? eco.textSecondary : (onTrack ? eco.success : eco.warning);

    return Semantics(
      button: true,
      label:
          'Goal ${goalKg.toStringAsFixed(1)} kilograms a day. Tap to change.',
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.push('/set-goal'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: chipColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                currentAvg == null
                    ? Icons.flag_rounded
                    : (onTrack
                        ? Icons.check_circle_rounded
                        : Icons.flag_rounded),
                size: 14,
                color: chipColor,
              ),
              const SizedBox(width: 4),
              Text(
                'Goal ${goalKg.toStringAsFixed(1)}',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: chipColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChartEmptyState(BuildContext context) {
    final failedToLoad = _weeklySummary == null;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            failedToLoad ? Icons.cloud_off_rounded : Icons.show_chart_rounded,
            size: 36,
            color: context.eco.textSecondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 10),
          Text(
            failedToLoad
                ? "Couldn't load your trend"
                : 'No logs in this period yet',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.eco.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            failedToLoad
                ? 'Pull down to try again'
                : 'Log your day to start your trend',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              color: context.eco.textSecondary,
            ),
          ),
          if (!failedToLoad) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => context.push('/daily-log'),
              icon: Icon(Icons.add_rounded, size: 18, color: context.eco.glow),
              label: Text(
                'Log today',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.eco.glow,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  double _getBottomTitleInterval() {
    if (_selectedTimeRange <= 7) return 1;
    if (_selectedTimeRange <= 14) return 2;
    return 5;
  }

  String _getDateLabel(DateTime date) {
    if (_selectedTimeRange <= 7) {
      return _getDayName(date.weekday);
    } else {
      return '${date.day}/${date.month}';
    }
  }

  String _getFullDateLabel(DateTime date) {
    return '${_getDayName(date.weekday)}, ${date.day}/${date.month}';
  }

  String _getDayName(int weekday) {
    switch (weekday) {
      case 1: return 'Mon';
      case 2: return 'Tue';
      case 3: return 'Wed';
      case 4: return 'Thu';
      case 5: return 'Fri';
      case 6: return 'Sat';
      case 7: return 'Sun';
      default: return '';
    }
  }

  // =====================================================
  // 3. Eco Tips Carousel Section
  // =====================================================
  Widget _buildEcoTipsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Eco Tips of the Day',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.eco.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (tips.isNotEmpty)
              Row(
                children: List.generate(
                  tips.length.clamp(0, 4),
                  (index) => Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(left: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _currentTipIndex == index
                          ? _getCategoryColors(tips[index].key)['primary']
                          : context.eco.textSecondary.withOpacity(0.3),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        if (isLoadingTips)
          _buildLoadingTipCard(context)
        else if (tips.isEmpty)
          _buildEmptyTipCard(context)
        else
          SizedBox(
            height: 180,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollStartNotification) {
                  // User started swiping
                  if (notification.dragDetails != null) {
                    _onUserSwipeStart();
                  }
                } else if (notification is ScrollEndNotification) {
                  // User finished swiping
                  _onUserSwipeEnd();
                }
                return false;
              },
              child: PageView.builder(
                controller: _tipCarouselController,
                padEnds: false,
                itemCount: tips.length.clamp(0, 4),
                onPageChanged: (index) {
                  setState(() {
                    _currentTipIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  return _buildCarouselTipCard(context, tips[index], index);
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLoadingTipCard(BuildContext context) {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF4CAF50).withOpacity(0.3),
            const Color(0xFF81C784).withOpacity(0.2),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      ),
    );
  }

  Widget _buildEmptyTipCard(BuildContext context) {
    return Container(
      height: 180,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF4CAF50),
            const Color(0xFF81C784),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4CAF50).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.eco_rounded,
            color: Colors.white.withOpacity(0.9),
            size: 48,
          ),
          const SizedBox(height: 12),
          const Text(
            'No tips available',
            style: TextStyle(
              fontFamily: 'Lexend',
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Check back later for personalized eco tips!',
            style: TextStyle(
              fontFamily: 'Lexend',
              color: Colors.white.withOpacity(0.8),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarouselTipCard(BuildContext context, MapEntry<String, String> tipEntry, int index) {
    final category = tipEntry.key;
    final tipMessage = tipEntry.value;
    final colors = _getCategoryColors(category);

    return Container(
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors['primary']!, colors['secondary']!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colors['primary']!.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row with icon and category
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getCategoryIcon(category),
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  category.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Tip message
          Expanded(
            child: Text(
              tipMessage,
              style: const TextStyle(
                fontFamily: 'Lexend',
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.white,
                height: 1.5,
              ),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Map<String, Color> _getCategoryColors(String category) {
    switch (category.toLowerCase()) {
      case 'transport':
      case 'transportation':
        return {
          'primary': const Color(0xFFE53935),
          'secondary': const Color(0xFFFF7043),
        };
      case 'energy':
      case 'electricity':
        return {
          'primary': const Color(0xFFFF9800),
          'secondary': const Color(0xFFFFB74D),
        };
      case 'diet':
      case 'food':
        return {
          'primary': const Color(0xFF43A047),
          'secondary': const Color(0xFF66BB6A),
        };
      case 'lifestyle':
        return {
          'primary': const Color(0xFF5C6BC0),
          'secondary': const Color(0xFF7986CB),
        };
      case 'water':
        return {
          'primary': const Color(0xFF039BE5),
          'secondary': const Color(0xFF4FC3F7),
        };
      case 'waste':
        return {
          'primary': const Color(0xFF8E24AA),
          'secondary': const Color(0xFFBA68C8),
        };
      default:
        return {
          'primary': const Color(0xFF26A69A),
          'secondary': const Color(0xFF4DB6AC),
        };
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'transport':
      case 'transportation':
        return Icons.directions_car_rounded;
      case 'lifestyle':
        return Icons.eco_rounded;
      case 'energy':
      case 'electricity':
        return Icons.flash_on_rounded;
      case 'diet':
      case 'food':
        return Icons.restaurant_rounded;
      case 'water':
        return Icons.water_drop_rounded;
      case 'waste':
        return Icons.recycling_rounded;
      default:
        return Icons.lightbulb_rounded;
    }
  }

  // =====================================================
  // 5. Climate News Section (NEW)
  // =====================================================
  Widget _buildClimateNewsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Climate News',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.eco.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        if (_isLoadingNews)
          const SizedBox(
            height: 180,
            child: Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
              ),
            ),
          )
        else if (_climateNews.isEmpty)
          _buildNewsPlaceholder(context)
        else
          SizedBox(
            height: 260,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _climateNews.length.clamp(0, 5),
              itemBuilder: (context, index) {
                return ClimateNewsCard(article: _climateNews[index]);
              },
            ),
          ),
      ],
    );
  }

  Widget _buildNewsPlaceholder(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.eco.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.eco.outline),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.newspaper_rounded,
            size: 48,
            color: context.eco.textSecondary.withOpacity(0.5),
          ),
          const SizedBox(height: 12),
          Text(
            'Climate news coming soon',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.eco.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Stay tuned for the latest environmental updates',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              color: context.eco.textSecondary.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _stopTipAutoScroll();
    _tipResumeTimer?.cancel();
    _tipCarouselController.dispose();
    super.dispose();
  }
}
