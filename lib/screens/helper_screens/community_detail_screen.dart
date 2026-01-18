import 'package:ecohealth/core/provider/community_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/community_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class CommunityDetailScreen extends StatefulWidget {
  final String communityId;
  final Community? initialCommunity;

  const CommunityDetailScreen({
    super.key,
    required this.communityId,
    this.initialCommunity,
  });

  @override
  State<CommunityDetailScreen> createState() => _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends State<CommunityDetailScreen> {
  Community? _community;
  bool _isLoading = true;
  bool _isJoining = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeCommunity();
  }

  void _initializeCommunity() {
    if (widget.initialCommunity != null) {
      _community = widget.initialCommunity;
      _isLoading = false;
      _refreshCommunity();
    } else {
      _loadCommunity();
    }
  }

  Future<void> _loadCommunity() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final provider = context.read<CommunityProvider>();

      // Try to get from cache first
      var community = provider.getCommunityById(widget.communityId);

      if (community == null) {
        // Refresh provider to fetch latest data
        await provider.refresh(forceRefresh: true);
        community = provider.getCommunityById(widget.communityId);
      }

      if (mounted) {
        setState(() {
          _community = community;
          _isLoading = false;
          if (community == null) {
            _error = 'Community not found';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Failed to load community';
        });
      }
    }
  }

  Future<void> _refreshCommunity() async {
    final provider = context.read<CommunityProvider>();
    await provider.refresh(forceRefresh: true);
    final community = provider.getCommunityById(widget.communityId);
    if (mounted && community != null) {
      setState(() {
        _community = community;
      });
    }
  }

  Future<void> _handleJoinLeave() async {
    if (_community == null || _isJoining) return;

    HapticFeedback.mediumImpact();
    final provider = context.read<CommunityProvider>();

    final isCurrentlyJoined = provider.isCommunityJoined(_community!.id);

    if (isCurrentlyJoined) {
      // Show leave confirmation
      final confirmed = await _showLeaveConfirmation();
      if (!confirmed) return;

      setState(() => _isJoining = true);
      final result = await provider.leaveCommunity(_community!.id);

      if (mounted) {
        setState(() => _isJoining = false);
        if (result.success) {
          _showSnackBar('Left ${_community!.name}', isSuccess: true);
          await _refreshCommunity();
        } else {
          _showSnackBar(result.error ?? 'Failed to leave community', isSuccess: false);
        }
      }
    } else {
      // Check limits before joining
      if (provider.isAtSoftLimit && !provider.isAtHardLimit) {
        final proceed = await _showSoftLimitWarning();
        if (!proceed) return;
      }

      if (provider.isAtHardLimit) {
        _showHardLimitWarning();
        return;
      }

      setState(() => _isJoining = true);
      final result = await provider.joinCommunity(_community!.id);

      if (mounted) {
        setState(() => _isJoining = false);
        if (result.success) {
          _showSnackBar('Joined ${_community!.name}', isSuccess: true);
          await _refreshCommunity();
        } else {
          _showSnackBar(result.error ?? 'Failed to join community', isSuccess: false);
        }
      }
    }
  }

  void _showSnackBar(String message, {required bool isSuccess}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: 'Lexend'),
        ),
        backgroundColor: isSuccess ? context.successGreen : Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<bool> _showLeaveConfirmation() async {
    final isDark = context.isDarkMode;
    return await showModalBottomSheet<bool>(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (context) => Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: context.dashboardBackground,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: context.profileSubtitleText.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_rounded,
                    color: Colors.orange,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Leave Community?',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'You can rejoin anytime, but you\'ll miss community updates while away.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    color: context.profileSubtitleText,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context, false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : Colors.black.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: context.profileSubtitleText,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context, true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.orange,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text(
                              'Leave',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: MediaQuery.of(context).padding.bottom),
              ],
            ),
          ),
        ) ??
        false;
  }

  Future<bool> _showSoftLimitWarning() async {
    final provider = context.read<CommunityProvider>();
    final isDark = context.isDarkMode;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: context.dashboardBackground,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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

    if (_isLoading) {
      return Scaffold(
        backgroundColor: context.dashboardBackground,
        body: Center(
          child: CircularProgressIndicator(
            color: context.startButtonChallengesPage,
          ),
        ),
      );
    }

    if (_error != null || _community == null) {
      return Scaffold(
        backgroundColor: context.dashboardBackground,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: primaryTextColor),
            onPressed: () => context.pop(),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 48,
                color: context.profileSubtitleText,
              ),
              const SizedBox(height: 16),
              Text(
                _error ?? 'Error loading community',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  color: context.profileSubtitleText,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadCommunity,
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.startButtonChallengesPage,
                ),
                child: const Text(
                  'Retry',
                  style: TextStyle(fontFamily: 'Lexend', color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final community = _community!;
    final provider = context.watch<CommunityProvider>();
    final isJoined = provider.isCommunityJoined(community.id);

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Hero Header
          SliverToBoxAdapter(
            child: _buildHeroHeader(context, community, isDark, primaryTextColor),
          ),

          // Stats Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: _buildStatsSection(context, community, isDark),
            ),
          ),

          // Join/Leave Button
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: _buildJoinButton(context, isJoined, isDark),
            ),
          ),

          // About Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: _buildAboutSection(context, community, isDark, primaryTextColor),
            ),
          ),

          // Tags Section
          if (community.tags.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: _buildTagsSection(context, community, isDark),
              ),
            ),

          // Bottom padding
          const SliverToBoxAdapter(
            child: SizedBox(height: 100),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroHeader(
    BuildContext context,
    Community community,
    bool isDark,
    Color primaryTextColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            community.type.color.withValues(alpha: isDark ? 0.25 : 0.15),
            community.type.color.withValues(alpha: isDark ? 0.15 : 0.08),
            context.dashboardBackground,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context.pop();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.1)
                            : Colors.black.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.arrow_back,
                        color: primaryTextColor,
                        size: 20,
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Type badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: community.type.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: community.type.color.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          community.type.icon,
                          size: 14,
                          color: community.type.color,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          community.type.displayName,
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : community.type.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Community icon
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        community.type.color.withValues(alpha: 0.3),
                        community.type.color.withValues(alpha: 0.15),
                      ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: community.type.color.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      community.type.icon,
                      size: 40,
                      color: community.type.color,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Community name
              Center(
                child: Text(
                  community.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: primaryTextColor,
                    height: 1.2,
                  ),
                ),
              ),

              // Location if available
              if (community.location != null && community.location!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 16,
                        color: context.profileSubtitleText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        community.location!,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 14,
                          color: context.profileSubtitleText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsSection(BuildContext context, Community community, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            context,
            '${community.memberCount}',
            'Members',
            Icons.people_rounded,
            community.type.color,
            isDark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            context,
            _formatDate(community.createdAt),
            'Created',
            Icons.calendar_today_rounded,
            context.profileSubtitleText,
            isDark,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.year}';
  }

  Widget _buildStatCard(
    BuildContext context,
    String value,
    String label,
    IconData icon,
    Color color,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.05),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              color: context.profileSubtitleText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJoinButton(BuildContext context, bool isJoined, bool isDark) {
    if (isJoined) {
      // Show "Joined" status with a separate "Leave" button
      return Row(
        children: [
          // Joined status indicator
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: context.startButtonChallengesPage.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.startButtonChallengesPage.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle,
                    color: context.startButtonChallengesPage,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Joined',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: context.startButtonChallengesPage,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Leave button
          GestureDetector(
            onTap: _isJoining ? null : _handleJoinLeave,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.red.withValues(alpha: 0.15)
                    : Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.red.withValues(alpha: 0.3),
                ),
              ),
              child: _isJoining
                  ? SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.red.withValues(alpha: 0.7),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.logout_rounded,
                          color: Colors.red.withValues(alpha: 0.8),
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Leave',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.red.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      );
    }

    // Not joined - show Join button
    return GestureDetector(
      onTap: _isJoining ? null : _handleJoinLeave,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              context.startButtonChallengesPage,
              context.startButtonChallengesPage.withValues(alpha: 0.8),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: context.startButtonChallengesPage.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: _isJoining
              ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_circle_outline,
                      color: Colors.white,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Join Community',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildAboutSection(
    BuildContext context,
    Community community,
    bool isDark,
    Color primaryTextColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.05),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.profileSubtitleText.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: context.profileSubtitleText,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'About',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            community.description,
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.profileSubtitleText,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTagsSection(BuildContext context, Community community, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: context.profileSubtitleText.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.local_offer_rounded,
                size: 18,
                color: context.profileSubtitleText,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Tags',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: community.tags.map((tag) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: community.type.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: community.type.color.withValues(alpha: 0.2),
                ),
              ),
              child: Text(
                tag,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : community.type.color,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
