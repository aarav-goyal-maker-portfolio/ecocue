import 'package:ecohealth/core/provider/community_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/community_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class ManageCommunitiesScreen extends StatefulWidget {
  const ManageCommunitiesScreen({super.key});

  @override
  State<ManageCommunitiesScreen> createState() => _ManageCommunitiesScreenState();
}

class _ManageCommunitiesScreenState extends State<ManageCommunitiesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refresh();
    });
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final provider = context.read<CommunityProvider>();
    await provider.refreshMyCommunities(forceRefresh: true);
  }

  Future<void> _leaveCommunity(Community community) async {
    HapticFeedback.mediumImpact();

    final confirmed = await _showLeaveConfirmation(community);
    if (!confirmed) return;

    final provider = context.read<CommunityProvider>();
    final result = await provider.leaveCommunity(community.id);

    if (mounted) {
      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Left ${community.name}',
              style: const TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: context.successGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.error ?? 'Failed to leave community',
              style: const TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  Future<bool> _showLeaveConfirmation(Community community) async {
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
                    Icons.exit_to_app_rounded,
                    color: Colors.orange,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Leave ${community.name}?',
                  textAlign: TextAlign.center,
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
        title: Text(
          'My Communities',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontWeight: FontWeight.w600,
            color: primaryTextColor,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add, color: context.startButtonChallengesPage),
            onPressed: () => context.push('/community-discovery'),
            tooltip: 'Discover Communities',
          ),
        ],
      ),
      body: Consumer<CommunityProvider>(
        builder: (context, provider, child) {
          final communities = provider.myCommunities;

          return Column(
            children: [
              // Stats header
              _buildStatsHeader(context, provider, isDark),

              // Communities list
              Expanded(
                child: communities.isEmpty
                    ? _buildEmptyState(context, primaryTextColor)
                    : RefreshIndicator(
                        onRefresh: _refresh,
                        color: context.startButtonChallengesPage,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: communities.length,
                          itemBuilder: (context, index) {
                            final community = communities[index];
                            return _CommunityListItem(
                              community: community,
                              onTap: () => context.push(
                                '/community-detail/${community.id}',
                                extra: community,
                              ),
                              onLeave: () => _leaveCommunity(community),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatsHeader(
    BuildContext context,
    CommunityProvider provider,
    bool isDark,
  ) {
    final count = provider.joinedCount;
    final isAtSoft = provider.isAtSoftLimit;
    final isAtHard = provider.isAtHardLimit;

    Color statusColor;
    String statusText;

    if (isAtHard) {
      statusColor = Colors.red;
      statusText = 'Maximum reached';
    } else if (isAtSoft) {
      statusColor = Colors.orange;
      statusText = 'Recommended limit reached';
    } else {
      statusColor = context.startButtonChallengesPage;
      statusText = '${5 - count} more recommended';
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            statusColor.withValues(alpha: isDark ? 0.15 : 0.1),
            statusColor.withValues(alpha: isDark ? 0.08 : 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.groups_rounded,
              color: statusColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count of ${CommunityProvider.hardLimit} communities',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  statusText,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 13,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, Color primaryTextColor) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.startButtonChallengesPage.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.group_add_rounded,
                size: 48,
                color: context.startButtonChallengesPage,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No communities yet',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: primaryTextColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Join communities to connect with others who share your eco-friendly interests!',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.profileSubtitleText,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.push('/community-discovery'),
              icon: const Icon(Icons.explore, color: Colors.white),
              label: const Text(
                'Discover Communities',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.startButtonChallengesPage,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommunityListItem extends StatelessWidget {
  final Community community;
  final VoidCallback onTap;
  final VoidCallback onLeave;

  const _CommunityListItem({
    required this.community,
    required this.onTap,
    required this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final primaryTextColor = isDark ? Colors.white : Colors.black;

    return Dismissible(
      key: Key(community.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        onLeave();
        return false; // We handle the leave through the callback
      },
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.orange,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.exit_to_app, color: Colors.white),
            SizedBox(width: 8),
            Text(
              'Leave',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
      child: Card(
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
                // Community icon
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: community.type.color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    community.type.icon,
                    color: community.type.color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                // Community info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        community.name,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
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
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: community.type.color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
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
                // Leave button
                IconButton(
                  onPressed: onLeave,
                  icon: Icon(
                    Icons.exit_to_app_rounded,
                    color: Colors.orange.withValues(alpha: 0.8),
                    size: 22,
                  ),
                  tooltip: 'Leave community',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
