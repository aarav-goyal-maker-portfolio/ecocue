import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:ecohealth/widgets/cached_profile_image.dart';
import 'package:ecohealth/widgets/common/app_snack_bar.dart';
import 'package:flutter/material.dart';

/// Settings → Blocked Users: manage the accounts you've blocked
/// (App Store 1.2 requires UGC apps to offer block + a way to undo it).
class BlockedUsersPage extends StatefulWidget {
  const BlockedUsersPage({super.key});

  @override
  State<BlockedUsersPage> createState() => _BlockedUsersPageState();
}

class _BlockedUsersPageState extends State<BlockedUsersPage> {
  List<Map<String, dynamic>>? _users;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final users = await ApiService.getBlockedUsers();
    if (!mounted) return;
    setState(() {
      _users = users;
      _loading = false;
      _failed = users == null;
    });
  }

  Future<void> _unblock(Map<String, dynamic> user) async {
    final uid = user['uid'] as String?;
    if (uid == null) return;

    final success = await ApiService.unblockUser(uid);
    if (!mounted) return;
    if (success) {
      setState(() {
        _users?.removeWhere((u) => u['uid'] == uid);
      });
      AppSnackBar.success(
          context, '${user['name'] ?? 'User'} has been unblocked.');
    } else {
      AppSnackBar.error(
          context, 'Couldn\'t unblock right now. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;

    return Scaffold(
      backgroundColor: eco.background,
      appBar: AppBar(
        title: const Text('Blocked Users'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _failed
              ? _MessageState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Couldn\'t load your blocked list',
                  subtitle: 'Check your connection and try again.',
                  action: TextButton(
                    onPressed: _load,
                    child: const Text('Retry'),
                  ),
                )
              : (_users == null || _users!.isEmpty)
                  ? const _MessageState(
                      icon: Icons.verified_user_outlined,
                      title: 'No blocked users',
                      subtitle:
                          'When you block someone from a post or comment, they\'ll show up here.',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        itemCount: _users!.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final user = _users![index];
                          final name =
                              (user['name'] as String?) ?? 'Anonymous User';
                          return Container(
                            decoration: BoxDecoration(
                              color: eco.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: eco.outline),
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                CachedProfileImage(
                                  imageUrl:
                                      user['profilePictureUrl'] as String?,
                                  size: 40,
                                  fallbackInitial: name,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    name,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: eco.textBody,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                OutlinedButton(
                                  onPressed: () => _unblock(user),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 40),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                  ),
                                  child: const Text('Unblock'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const _MessageState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: eco.textSecondary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: eco.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: eco.textSecondary,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 12),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
