import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/provider/user_profile_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/ai_tip_models.dart';
import 'package:ecohealth/models/climate_news_models.dart';
import 'package:ecohealth/models/leaderboard_models.dart';
import 'package:ecohealth/services/ai_tips_service.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/services/climate_news_service.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:ecohealth/services/leaderboard_service.dart';
import 'package:ecohealth/services/onboarding_service.dart';
import 'package:ecohealth/services/streak_widget_service.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/utils/motion.dart';
import 'package:ecohealth/widgets/custom_fab.dart';
import 'package:ecohealth/widgets/dashboard/climate_news_section.dart';
import 'package:ecohealth/widgets/dashboard/dashboard_header.dart';
import 'package:ecohealth/widgets/dashboard/eco_tips_carousel.dart';
import 'package:ecohealth/widgets/dashboard/footprint_hero_card.dart';
import 'package:ecohealth/widgets/dashboard/leaderboard_preview_card.dart';
import 'package:ecohealth/widgets/dashboard/stat_tile_row.dart';
import 'package:ecohealth/widgets/dashboard/streak_event_strip.dart';
import 'package:ecohealth/widgets/dashboard/trend_chart_card.dart';
import 'package:ecohealth/widgets/dashboard/weekly_digest_card.dart';

/// The dashboard: data loading + section assembly. Every section is a
/// widget under lib/widgets/dashboard/; this state class owns the loaders,
/// pull-to-refresh, and the native home-widget push contract.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Eco tips (the carousel owns its own controller/timers)
  AiTipResponse? _tipResponse;
  bool _isLoadingTips = false;

  // Weekly summary for the hero + chart
  WeeklySummary? _weeklySummary;
  bool _isLoadingWeeklySummary = false;

  // Climate news
  List<ClimateNewsArticle> _climateNews = [];
  bool _isLoadingNews = false;

  // Baseline footprint from survey
  double? _baselineFootprint;

  // Leaderboard preview
  LeaderboardResponse? _leaderboard;
  bool _isLoadingLeaderboard = false;

  // Streak-transparency events (U8)
  List<Map<String, dynamic>> _streakEvents = [];

  // Weekly digest card (Phase 5)
  Map<String, dynamic>? _digest;
  bool _digestDismissed = false;

  // Session-local override so the tip card flips to "Done" immediately
  // after marking; the server's isRead covers restarts.
  bool _tipMarkedDone = false;

  // Scroll-linked hero parallax
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadStreakEvents();
    _loadPhase5Extras();
    // Mark that user has successfully reached the dashboard — helps
    // distinguish returning users from mid-onboarding users.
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
    _loadLeaderboardPreview();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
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
        _isLoadingTips = true;
      });
      final tipResponse = await AiTipsService.getTodaysTip();
      if (!mounted) return;
      setState(() {
        _tipResponse =
            (tipResponse != null && tipResponse.success) ? tipResponse : null;
        _isLoadingTips = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _tipResponse = null;
          _isLoadingTips = false;
        });
      }
    }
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
      final footprint = await BaselineFootprintCache.fetchAndCache();
      if (mounted) {
        setState(() => _baselineFootprint = footprint);
      }
    } catch (e) {
      debugPrint('Error loading baseline footprint: $e');
    }
  }

  Future<void> _loadLeaderboardPreview({bool forceRefresh = false}) async {
    setState(() => _isLoadingLeaderboard = true);
    try {
      final response = await LeaderboardService.getLeaderboard(
          limit: 5, forceRefresh: forceRefresh);
      if (mounted) {
        setState(() {
          _leaderboard = response;
          _isLoadingLeaderboard = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingLeaderboard = false);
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

  /// Pull-to-refresh: force-refresh everything the dashboard shows.
  Future<void> _refreshAll() async {
    await _loadStreakEvents();
    await _loadPhase5Extras();
    await Future.wait([
      WeeklySummaryService.getWeeklySummary(forceRefresh: true)
          .then((summary) {
        if (mounted) {
          setState(() => _weeklySummary = summary);
          if (summary != null) _pushWidgetChart(summary);
        }
      }),
      BaselineFootprintCache.fetchAndCache(forceRefresh: true)
          .then((footprint) {
        if (mounted) setState(() => _baselineFootprint = footprint);
      }),
      _loadLeaderboardPreview(forceRefresh: true),
      _loadClimateNews(),
    ]);
  }

  /// Baseline "comparable daily" (methodology v2) when the server provides
  /// it — daily logs measure the same categories, so like compares with
  /// like. Sections fall back to the legacy total.
  double? get _baselineComparable =>
      ((BaselineFootprintCache.cachedFullData?['comparableDaily']
              as Map?)?['total'] as num?)
          ?.toDouble();

  @override
  Widget build(BuildContext context) {
    final goalKg = (context
            .watch<UserProfileProvider>()
            .profile?['dailyTargetKg'] as num?)
        ?.toDouble();

    // Section entrance stagger plays once per screen mount; rebuilds reuse
    // the same elements so data setStates don't replay it (same dialect as
    // the guest dashboard).
    final sections = <Widget>[
      const DashboardHeader().staggerIn(context, 0),
      const SizedBox(height: EcoTokens.s20),
      _parallax(
        FootprintHeroCard(
          weeklySummary: _weeklySummary,
          isLoading: _isLoadingWeeklySummary,
          baselineComparable: _baselineComparable,
          baselineFallback: _baselineFootprint,
          goalKg: goalKg,
        ).staggerIn(context, 1),
      ),
      const SizedBox(height: EcoTokens.s20),
      const StatTileRow().staggerIn(context, 2),
      const SizedBox(height: EcoTokens.s16),
      // Conditional strips render their own bottom spacing when visible.
      WeeklyDigestCard(
        digest: _digest,
        dismissed: _digestDismissed,
        onDismiss: _dismissDigest,
      ),
      StreakEventStrip(events: _streakEvents),
      TrendChartCard(
        weeklySummary: _weeklySummary,
        isLoading: _isLoadingWeeklySummary,
        baselineComparable: _baselineComparable,
        baselineFallback: _baselineFootprint,
        goalKg: goalKg,
        onBaselineTap: _navigateToCarbonFootprintResult,
      ).staggerIn(context, 3),
      const SizedBox(height: EcoTokens.s20),
      LeaderboardPreviewCard(
        data: _leaderboard,
        isLoading: _isLoadingLeaderboard,
      ).staggerIn(context, 4),
      const SizedBox(height: EcoTokens.s32),
      EcoTipsCarousel(
        tips: _tipResponse?.orderedTips ?? const [],
        isLoading: _isLoadingTips,
        tipId: _tipResponse?.tipId ?? '',
        tipDone: (_tipResponse?.isRead ?? false) || _tipMarkedDone,
        onTipDone: () => setState(() => _tipMarkedDone = true),
      ).staggerIn(context, 5),
      const SizedBox(height: EcoTokens.s32),
      ClimateNewsSection(
        articles: _climateNews,
        isLoading: _isLoadingNews,
      ).staggerIn(context, 6),
    ];

    return Scaffold(
      floatingActionButton: LogTodayFab(),
      backgroundColor: context.eco.background,
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        color: context.eco.glow,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              // Bottom padding clears the extended FAB.
              padding: const EdgeInsets.fromLTRB(
                  EcoTokens.page, EcoTokens.s12, EcoTokens.page, 96),
              // One box, not a virtualized list: the screen is only a few
              // viewports tall, and virtualization would unmount sections
              // scrolled out of view — replaying the hero count-up and
              // resetting the chart range / carousel page on scroll-back.
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: sections,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Depth collapse: as the hero scrolls away it drifts down with an
  /// exponentially-decaying rate (continuous — no clamp discontinuity)
  /// while gently scaling down and fading, so it reads as receding behind
  /// the content instead of popping off-screen. Disabled under reduced
  /// motion.
  Widget _parallax(Widget child) {
    if (reducedMotion(context)) return child;
    return AnimatedBuilder(
      animation: _scroll,
      builder: (context, child) {
        // The wrapper structure must be IDENTICAL at every offset — if the
        // tree shape changes (e.g. returning the bare child at offset 0),
        // Flutter remounts the hero subtree and replays its count-up every
        // time the offset crosses zero. Values go neutral instead.
        final offset =
            _scroll.hasClients ? math.max(0.0, _scroll.offset) : 0.0;
        final drift = 28.0 * (1 - math.exp(-offset / 140.0));
        final p = (offset / 300.0).clamp(0.0, 1.0);
        return Opacity(
          opacity: 1.0 - 0.35 * p,
          child: Transform.translate(
            offset: Offset(0, drift),
            child: Transform.scale(
              scale: 1.0 - 0.05 * p,
              alignment: Alignment.topCenter,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}
