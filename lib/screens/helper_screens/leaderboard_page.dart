import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/leaderboard_models.dart';
import 'package:ecohealth/services/leaderboard_service.dart';
import 'package:ecohealth/widgets/leaderboard_widgets.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  LeaderboardPeriod _selectedPeriod = LeaderboardPeriod.allTime;
  LeaderboardResponse? _data;
  bool _isLoading = true;
  String? _errorMessage;

  // Pagination
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    _scrollController.addListener(_onScroll);
    _loadLeaderboard();
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) {
      final newPeriod = LeaderboardPeriod.values[_tabController.index];
      if (newPeriod != _selectedPeriod) {
        setState(() {
          _selectedPeriod = newPeriod;
        });
        _loadLeaderboard();
      }
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        (_data?.hasMore ?? false)) {
      _loadMore();
    }
  }

  Future<void> _loadLeaderboard({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await LeaderboardService.getLeaderboard(
        period: _selectedPeriod,
        forceRefresh: forceRefresh,
      );

      if (mounted) {
        setState(() {
          _data = response;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load leaderboard';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || _data == null || !_data!.hasMore) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final moreEntries = await LeaderboardService.loadMore(
        period: _selectedPeriod,
        offset: _data!.entries.length,
      );

      if (mounted && moreEntries.isNotEmpty) {
        setState(() {
          _data = LeaderboardResponse(
            period: _data!.period,
            periodStart: _data!.periodStart,
            periodEnd: _data!.periodEnd,
            entries: [..._data!.entries, ...moreEntries],
            totalParticipants: _data!.totalParticipants,
            hasMore: moreEntries.length >= 50,
            offset: _data!.entries.length,
            currentUserRank: _data!.currentUserRank,
          );
          _isLoadingMore = false;
        });
      } else {
        setState(() {
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _onRefresh() async {
    HapticFeedback.mediumImpact();
    await _loadLeaderboard(forceRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildTabBar(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: context.dashboardBackground,
      elevation: 0,
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back_ios_rounded,
          color: context.signUpTextHeader,
        ),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.leaderboard_rounded,
            color: context.ecoPointsGold,
            size: 24,
          ),
          const SizedBox(width: 8),
          Text(
            'Leaderboard',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: context.signUpTextHeader,
            ),
          ),
        ],
      ),
      centerTitle: true,
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: context.trackCardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.trackCardBorder),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: context.ecoPointsGlow,
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.all(4),
        labelColor: Colors.white,
        unselectedLabelColor: context.dashboardEcoTipText,
        labelStyle: const TextStyle(
          fontFamily: 'Lexend',
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: 'Lexend',
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(text: 'All Time'),
          Tab(text: 'Weekly'),
          Tab(text: 'Monthly'),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildLoadingState();
    }

    if (_errorMessage != null) {
      return _buildErrorState();
    }

    if (_data == null || _data!.entries.isEmpty) {
      return const LeaderboardEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: context.ecoPointsGlow,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Podium for top 3
          SliverToBoxAdapter(
            child: PodiumWidget(
              first: _data!.entries.isNotEmpty ? _data!.entries[0] : null,
              second: _data!.entries.length > 1 ? _data!.entries[1] : null,
              third: _data!.entries.length > 2 ? _data!.entries[2] : null,
            ),
          ),

          // Current user banner if not in visible list
          if (_shouldShowCurrentUserBanner())
            SliverToBoxAdapter(
              child: CurrentUserBanner(entry: _data!.currentUserRank!),
            ),

          // Total participants info
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 16,
                    color: context.dashboardEcoTipText,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_data!.totalParticipants} participants',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 13,
                      color: context.dashboardEcoTipText,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Remaining entries (4+)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  // Skip top 3 (shown in podium)
                  final entryIndex = index + 3;
                  if (entryIndex >= _data!.entries.length) {
                    return null;
                  }
                  return LeaderboardEntryTile(
                    entry: _data!.entries[entryIndex],
                  );
                },
                childCount: _data!.entries.length > 3
                    ? _data!.entries.length - 3
                    : 0,
              ),
            ),
          ),

          // Loading more indicator
          if (_isLoadingMore)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.ecoPointsGlow,
                    ),
                  ),
                ),
              ),
            ),

          // Bottom padding
          const SliverToBoxAdapter(
            child: SizedBox(height: 24),
          ),
        ],
      ),
    );
  }

  bool _shouldShowCurrentUserBanner() {
    if (_data?.currentUserRank == null) return false;

    // Check if current user is in the visible entries
    final currentUserInList = _data!.entries.any((e) => e.isCurrentUser);
    return !currentUserInList;
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: context.ecoPointsGlow,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Loading rankings...',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.dashboardEcoTipText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: context.dashboardEcoTipText.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? 'Something went wrong',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 16,
                color: context.dashboardEcoTipText,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _loadLeaderboard(forceRefresh: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.ecoPointsGlow,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              child: const Text(
                'Retry',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
