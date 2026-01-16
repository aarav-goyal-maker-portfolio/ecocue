import 'package:ecohealth/core/provider/community_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/models/community_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// A bottom sheet modal for selecting communities (Reddit-style)
class CommunitySelectorSheet extends StatelessWidget {
  final String? selectedCommunityId;
  final ValueChanged<String?> onCommunitySelected;

  const CommunitySelectorSheet({
    super.key,
    required this.selectedCommunityId,
    required this.onCommunitySelected,
  });

  /// Show the community selector sheet
  static Future<void> show({
    required BuildContext context,
    required String? selectedCommunityId,
    required ValueChanged<String?> onCommunitySelected,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommunitySelectorSheet(
        selectedCommunityId: selectedCommunityId,
        onCommunitySelected: onCommunitySelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final maxHeight = MediaQuery.of(context).size.height * 0.7;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: context.dashboardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            decoration: BoxDecoration(
              color: context.profileSubtitleText.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 12, 16),
            child: Row(
              children: [
                Text(
                  'Select Community',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.close, color: context.profileSubtitleText),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.profileSubtitleText.withValues(alpha: 0.2)),
          // Community list
          Flexible(
            child: Consumer<CommunityProvider>(
              builder: (context, provider, child) {
                return ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shrinkWrap: true,
                  children: [
                    // Global feed option
                    _CommunityTile(
                      name: 'Global Feed',
                      description: 'Posts from everyone',
                      icon: Icons.public,
                      color: context.startButtonChallengesPage,
                      memberCount: null,
                      isSelected: selectedCommunityId == null,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onCommunitySelected(null);
                        Navigator.pop(context);
                      },
                    ),
                    // Section header for user's communities
                    if (provider.myCommunities.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                        child: Text(
                          'MY COMMUNITIES',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.profileSubtitleText,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      ...provider.myCommunities.map((community) => _CommunityTile(
                            name: community.name,
                            description: community.description,
                            icon: community.type.icon,
                            color: community.type.color,
                            memberCount: community.memberCount,
                            isSelected: selectedCommunityId == community.id,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onCommunitySelected(community.id);
                              Navigator.pop(context);
                            },
                          )),
                    ],
                    // Empty state when no communities joined
                    if (provider.myCommunities.isEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                        child: Text(
                          'MY COMMUNITIES',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.profileSubtitleText,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: context.isDarkMode
                                ? Colors.white.withValues(alpha: 0.05)
                                : Colors.black.withValues(alpha: 0.03),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: context.profileSubtitleText.withValues(alpha: 0.1),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.group_outlined,
                                color: context.profileSubtitleText,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Join communities to see their posts here',
                                  style: TextStyle(
                                    fontFamily: 'Lexend',
                                    fontSize: 13,
                                    color: context.profileSubtitleText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    // Discover more section
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                      child: Text(
                        'DISCOVER',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.profileSubtitleText,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    _CommunityTile(
                      name: 'Browse All Communities',
                      description: 'Find and join new communities',
                      icon: Icons.explore,
                      color: context.startButtonChallengesPage,
                      memberCount: null,
                      isSelected: false,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/community-discovery');
                      },
                      showArrow: true,
                    ),
                  ],
                );
              },
            ),
          ),
          // Safe area padding
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }
}

class _CommunityTile extends StatelessWidget {
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final int? memberCount;
  final bool isSelected;
  final VoidCallback onTap;
  final bool showArrow;

  const _CommunityTile({
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.memberCount,
    required this.isSelected,
    required this.onTap,
    this.showArrow = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Material(
      color: isSelected
          ? color.withValues(alpha: isDark ? 0.15 : 0.1)
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 15,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      memberCount != null
                          ? '$memberCount members'
                          : description,
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 12,
                        color: context.profileSubtitleText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(Icons.check_circle, color: color, size: 22)
              else if (showArrow)
                Icon(Icons.chevron_right, color: context.profileSubtitleText, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
