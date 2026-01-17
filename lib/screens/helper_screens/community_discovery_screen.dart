import 'package:ecohealth/core/provider/community_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/community_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class CommunityDiscoveryScreen extends StatefulWidget {
  const CommunityDiscoveryScreen({super.key});

  @override
  State<CommunityDiscoveryScreen> createState() =>
      _CommunityDiscoveryScreenState();
}

class _CommunityDiscoveryScreenState extends State<CommunityDiscoveryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  CommunityType? _selectedType;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    _loadCommunities();
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    // Called for both animation and direct tap
    setState(() {
      switch (_tabController.index) {
        case 0:
          _selectedType = null;
          break;
        case 1:
          _selectedType = CommunityType.interest;
          break;
        case 2:
          _selectedType = CommunityType.location;
          break;
      }
    });
    _loadCommunities();
  }

  void _onTabTapped(int index) {
    // Handle direct tap on tabs - this ensures immediate response
    if (_tabController.index != index) {
      setState(() {
        switch (index) {
          case 0:
            _selectedType = null;
            break;
          case 1:
            _selectedType = CommunityType.interest;
            break;
          case 2:
            _selectedType = CommunityType.location;
            break;
        }
      });
      _loadCommunities();
    }
  }

  Future<void> _loadCommunities() async {
    final provider = context.read<CommunityProvider>();
    await provider.fetchAllCommunities(
      forceRefresh: true,
      search: _searchController.text.isNotEmpty ? _searchController.text : null,
      type: _selectedType,
    );
  }

  void _onSearchChanged(String value) {
    if (value.isEmpty || value.length >= 2) {
      _loadCommunities();
    }
  }

  Future<void> _joinCommunity(Community community) async {
    HapticFeedback.mediumImpact();
    final provider = context.read<CommunityProvider>();

    // Show soft limit warning if applicable
    if (provider.isAtSoftLimit && !provider.isAtHardLimit) {
      final proceed = await _showSoftLimitWarning();
      if (!proceed) return;
    }

    // Show hard limit warning
    if (provider.isAtHardLimit) {
      _showHardLimitWarning();
      return;
    }

    final result = await provider.joinCommunity(community.id);

    if (mounted) {
      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Joined ${community.name}',
              style: const TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: context.successGreen,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.error ?? 'Failed to join community',
              style: const TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  Future<bool> _showSoftLimitWarning() async {
    final provider = context.read<CommunityProvider>();
    final isDark = context.isDarkMode;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: context.dashboardBackground,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              'Community Limit',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            content: Text(
              'You\'ve joined ${provider.joinedCount} communities. We recommend staying focused with 5 or fewer for the best experience.\n\nJoin anyway?',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.profileSubtitleText,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.profileSubtitleText,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  'Join Anyway',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: context.startButtonChallengesPage,
                  ),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showHardLimitWarning() {
    final isDark = context.isDarkMode;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.dashboardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Maximum Communities Reached',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        content: Text(
          'You\'ve reached the maximum of 10 communities. Please leave a community before joining a new one.',
          style: TextStyle(
            fontFamily: 'Lexend',
            color: context.profileSubtitleText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'OK',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.startButtonChallengesPage,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final primaryTextColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryTextColor),
          onPressed: () => context.pop(),
        ),
        title: _isSearching
            ? Container(
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E3322) : const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isDark ? const Color(0xFF3A5A40) : const Color(0xFFE0E0E0),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: Icon(
                          Icons.search,
                          size: 20,
                          color: isDark ? Colors.white.withValues(alpha: 0.6) : Colors.grey[600],
                        ),
                      ),
                      Expanded(
                        child: Theme(
                          data: Theme.of(context).copyWith(
                            inputDecorationTheme: const InputDecorationTheme(
                              filled: false,
                              fillColor: Colors.transparent,
                            ),
                          ),
                          child: TextField(
                            controller: _searchController,
                            autofocus: true,
                            cursorColor: primaryTextColor,
                            textAlignVertical: TextAlignVertical.center,
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 15,
                              color: primaryTextColor,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Search communities...',
                              hintStyle: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 15,
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.4)
                                    : Colors.grey[500],
                              ),
                              filled: false,
                              fillColor: Colors.transparent,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                            ),
                            onChanged: _onSearchChanged,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : Text(
                'Discover Communities',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.w600,
                  color: primaryTextColor,
                ),
              ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search,
              color: primaryTextColor,
            ),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _loadCommunities();
                }
              });
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          onTap: _onTabTapped,
          labelColor: context.startButtonChallengesPage,
          unselectedLabelColor: context.profileSubtitleText,
          indicatorColor: context.startButtonChallengesPage,
          labelStyle: const TextStyle(
            fontFamily: 'Lexend',
            fontWeight: FontWeight.w600,
          ),
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Interest'),
            Tab(text: 'Location'),
          ],
        ),
      ),
      body: Consumer<CommunityProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.allCommunities.isEmpty) {
            return Center(
              child: CircularProgressIndicator(
                color: context.startButtonChallengesPage,
              ),
            );
          }

          final communities = provider.allCommunities;

          if (communities.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: _loadCommunities,
            color: context.startButtonChallengesPage,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: communities.length,
              itemBuilder: (context, index) {
                final community = communities[index];
                return _CommunityCard(
                  community: community,
                  onTap: () => context.push(
                    '/community-detail/${community.id}',
                    extra: community,
                  ),
                  onJoin: community.isJoined
                      ? null
                      : () => _joinCommunity(community),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/create-community-request'),
        backgroundColor: context.startButtonChallengesPage,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Request New',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isDark = context.isDarkMode;
    final primaryTextColor = isDark ? Colors.white : Colors.black;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 64,
              color: context.profileSubtitleText.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No communities found',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: primaryTextColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchController.text.isNotEmpty
                  ? 'Try a different search term'
                  : 'Be the first to request a community!',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.profileSubtitleText,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _CommunityCard extends StatelessWidget {
  final Community community;
  final VoidCallback onTap;
  final VoidCallback? onJoin;

  const _CommunityCard({
    required this.community,
    required this.onTap,
    this.onJoin,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final primaryTextColor = isDark ? Colors.white : Colors.black;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: context.trackCardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Community icon/avatar
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: community.type.color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  community.type.icon,
                  color: community.type.color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              // Community info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      community.name,
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: primaryTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      community.description,
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 13,
                        color: context.profileSubtitleText,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 14,
                          color: context.profileSubtitleText,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${community.memberCount} members',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 12,
                            color: context.profileSubtitleText,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: community.type.color.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            community.type.displayName,
                            style: TextStyle(
                              fontFamily: 'Lexend',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: community.type.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Join button or joined badge
              if (community.isJoined)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: context.startButtonChallengesPage.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Joined',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.startButtonChallengesPage,
                    ),
                  ),
                )
              else if (onJoin != null)
                ElevatedButton(
                  onPressed: onJoin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.startButtonChallengesPage,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'Join',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
