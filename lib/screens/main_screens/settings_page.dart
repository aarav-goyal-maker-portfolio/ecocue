import 'dart:convert';
import 'dart:ui';

import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/community_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/provider/user_profile_provider.dart';
import 'package:ecohealth/services/climate_news_service.dart';
import 'package:ecohealth/services/notification_service.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:ecohealth/widgets/common/app_snack_bar.dart';
import 'package:ecohealth/widgets/settings_page_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../services/api_service.dart';
import '../../services/token_manager.dart';
import 'package:ecohealth/services/timed_http.dart' as http;
import 'package:ecohealth/services/onboarding_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool notificationsEnabled = true;

  // Notification preferences
  bool _dailyLogReminders = true;
  bool _challengeUpdates = true;
  bool _gamificationMilestones = true;
  bool _prefsLoading = false;

  @override
  void initState() {
    super.initState();
    _loadNotificationPreference();
    _loadNotificationPreferences();
  }

  Future<void> _loadNotificationPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedValue = prefs.getBool('notifications_enabled');
      if (savedValue != null) {
        setState(() {
          notificationsEnabled = savedValue;
        });
      } else {
        // Check if notifications are actually enabled at the system level
        final systemEnabled =
            await NotificationService.areNotificationsEnabled();
        setState(() {
          notificationsEnabled = systemEnabled;
        });
      }
    } catch (e) {
      // Default to true if we can't load preference
    }
  }

  /// Load notification preferences from cache first, then refresh from backend
  Future<void> _loadNotificationPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // First, load from cache immediately (no loading spinner!)
      final cachedDailyLog = prefs.getBool('pref_dailyLogReminders');
      final cachedChallengeUpdates = prefs.getBool('pref_challengeUpdates');
      final cachedMilestones = prefs.getBool('pref_gamificationMilestones');

      if (cachedDailyLog != null ||
          cachedChallengeUpdates != null ||
          cachedMilestones != null) {
        // We have cached values - use them immediately, no loading state
        if (mounted) {
          setState(() {
            _dailyLogReminders = cachedDailyLog ?? true;
            _challengeUpdates = cachedChallengeUpdates ?? true;
            _gamificationMilestones = cachedMilestones ?? true;
            _prefsLoading = false;
          });
        }
      } else {
        // No cache - show loading while we fetch
        setState(() => _prefsLoading = true);
      }

      // Fetch fresh data from API in background
      final apiPrefs = await ApiService.getNotificationPreferences();
      if (apiPrefs != null && mounted) {
        setState(() {
          _dailyLogReminders = apiPrefs['dailyLogReminders'] ?? true;
          _challengeUpdates = apiPrefs['challengeUpdates'] ?? true;
          _gamificationMilestones = apiPrefs['gamificationMilestones'] ?? true;
          _prefsLoading = false;
        });

        // Cache the fresh values
        await prefs.setBool('pref_dailyLogReminders', _dailyLogReminders);
        await prefs.setBool('pref_challengeUpdates', _challengeUpdates);
        await prefs.setBool(
            'pref_gamificationMilestones', _gamificationMilestones);
      } else {
        if (mounted) setState(() => _prefsLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _prefsLoading = false);
    }
  }

  /// Update a specific notification preference
  Future<void> _updateNotificationPreference(String key, bool value) async {
    void apply(bool v) {
      switch (key) {
        case 'dailyLogReminders':
          _dailyLogReminders = v;
          break;
        case 'challengeUpdates':
          _challengeUpdates = v;
          break;
        case 'gamificationMilestones':
          _gamificationMilestones = v;
          break;
      }
    }

    // Optimistically update UI
    setState(() => apply(value));

    // Update cache immediately for instant loading next time
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pref_$key', value);

    try {
      final success =
          await ApiService.updateNotificationPreferences({key: value});
      if (!success && mounted) {
        setState(() => apply(!value));
        await prefs.setBool('pref_$key', !value);
        if (mounted) {
          AppSnackBar.error(context, 'Failed to update preference');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => apply(!value));
        await prefs.setBool('pref_$key', !value);
      }
    }
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() {
      notificationsEnabled = value;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('notifications_enabled', value);

      if (value) {
        // The toggle used to only fetch a token — with the OS permission
        // denied that silently did nothing (U1). Actually request permission,
        // and when it's permanently denied hand the user to OS settings.
        var granted = await NotificationService.requestPermission();
        if (!granted) {
          final status = await ph.Permission.notification.status;
          if (status.isPermanentlyDenied) {
            await ph.openAppSettings();
            // Re-check after the user returns from settings.
            granted = await NotificationService.isPermissionGranted();
          }
        }

        if (!granted) {
          setState(() {
            notificationsEnabled = false;
          });
          await prefs.setBool('notifications_enabled', false);
          if (mounted) {
            AppSnackBar.info(
              context,
              'Notifications are blocked in your device settings. Enable them there to get reminders.',
            );
          }
          return;
        }

        // Permission granted: register the token and subscribe.
        await NotificationService.registerTokenWithBackend();
        await NotificationService.subscribeToTopic('general');
        if (mounted) {
          AppSnackBar.success(context, 'Notifications enabled');
        }
      } else {
        // Disable notifications: delete token and unsubscribe from topics
        await NotificationService.unsubscribeFromTopic('general');
        await NotificationService.deleteToken();
        if (mounted) {
          AppSnackBar.info(context, 'Notifications disabled');
        }
      }
    } catch (e) {
      // Revert state if operation fails
      setState(() {
        notificationsEnabled = !value;
      });
      if (mounted) {
        AppSnackBar.error(context, 'Failed to update notification settings');
      }
    }
  }

  /// One confirmation sheet for every consequential action (U10) — replaces
  /// the three hand-rolled near-identical bottom sheets.
  Future<bool> _confirmSheet({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
    String? warning,
    required String confirmLabel,
  }) async {
    final eco = context.eco;
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext modalContext) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: eco.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: color.withAlpha(30),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: TextStyle(
                  color: eco.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: eco.textBody.withAlpha(170),
                  fontSize: 15,
                ),
              ),
              if (warning != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: eco.error.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: eco.error.withAlpha(50)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          color: eco.error, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          warning,
                          style: TextStyle(
                            color: eco.error,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(modalContext).pop(false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(modalContext).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(confirmLabel),
                    ),
                  ),
                ],
              ),
              SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
            ],
          ),
        );
      },
    );
    return result == true;
  }

  Future<void> _logout() async {
    final confirmed = await _confirmSheet(
      icon: Icons.logout_rounded,
      color: context.eco.error,
      title: 'Log Out',
      message: 'Are you sure you want to log out of your account?',
      confirmLabel: 'Log Out',
    );
    if (!confirmed) return;

    try {
      // Get the stored token
      String? token = await TokenManager.getAccessToken();

      // Make API call to logout (but don't let it block the logout process)
      try {
        await http
            .post(
              Uri.parse('${ApiService.baseUrl}/api/auth/logout'),
              headers: {
                'Content-Type': 'application/json',
                if (token != null) 'Authorization': 'Bearer $token',
              },
            )
            .timeout(const Duration(seconds: 5));
      } catch (apiError) {
        // Continue with local logout even if API call fails
      }

      // Unregister FCM token BEFORE clearing local tokens
      // This API call requires valid auth tokens to authenticate with the backend
      try {
        await NotificationService.unregisterToken();
      } catch (e) {
        debugPrint('FCM unregister failed during logout: $e');
      }

      // Perform local logout operations
      // Use TokenManager.signOut() which already handles both Google and Firebase signout
      await TokenManager.signOut(); // This already calls clearTokens() internally

      // Clear cached data from providers and services to prevent stale data on re-login
      if (mounted) {
        Provider.of<EcoPointsProvider>(context, listen: false).clear();
        Provider.of<ChallengeProvider>(context, listen: false).clear();
        Provider.of<UserProfileProvider>(context, listen: false).clear();
        Provider.of<CommunityProvider>(context, listen: false).clear();
        ClimateNewsService.clearCache();
        WeeklySummaryService.clearCache();
        // Clear notification preference from SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('notifications_enabled');
      }

      // Update AuthProvider state
      if (mounted) {
        await Provider.of<AuthProvider>(context, listen: false).signOut();
      }

      // Navigate to welcome screen
      if (mounted) {
        context.go('/welcome');
        AppSnackBar.success(context, 'Successfully logged out');
      }
    } catch (e) {
      // Force clear everything even on error
      try {
        await NotificationService.unregisterToken();
      } catch (_) {}

      try {
        await TokenManager.signOut();
      } catch (clearError) {}

      // Clear cached data from providers and services even on error
      if (mounted) {
        try {
          Provider.of<EcoPointsProvider>(context, listen: false).clear();
          Provider.of<ChallengeProvider>(context, listen: false).clear();
          Provider.of<UserProfileProvider>(context, listen: false).clear();
          Provider.of<CommunityProvider>(context, listen: false).clear();
          ClimateNewsService.clearCache();
          WeeklySummaryService.clearCache();
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('notifications_enabled');
        } catch (cacheError) {
          // Ignore - best effort cleanup
        }
      }

      if (mounted) {
        try {
          await Provider.of<AuthProvider>(context, listen: false).signOut();
        } catch (providerError) {}

        context.go('/welcome');
        AppSnackBar.info(context, 'Logged out with errors');
      }
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await _confirmSheet(
      icon: Icons.delete_forever_rounded,
      color: context.eco.error,
      title: 'Delete Account',
      message:
          'This will permanently delete your account and all associated data from our servers, including your profile, posts, activity history, and personal information.',
      warning: 'This action cannot be undone',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    // Blocking progress while the server deletes the account.
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    void closeProgress() {
      if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }

    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        closeProgress();
        if (mounted) {
          AppSnackBar.error(
              context, 'Unable to delete account: not authenticated');
        }
        return;
      }

      final uri = Uri.parse('${ApiService.baseUrl}/api/auth/delete-account');
      final response = await http.delete(
        uri,
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 || response.statusCode == 204) {
        // Unregister FCM token BEFORE clearing local tokens
        try {
          await NotificationService.unregisterToken();
        } catch (_) {}

        try {
          await TokenManager.clearTokens();
        } catch (_) {}

        try {
          if (mounted) {
            await Provider.of<AuthProvider>(context, listen: false).signOut();
          }
        } catch (_) {}

        closeProgress();
        if (mounted) {
          context.go('/welcome');
          AppSnackBar.success(context, 'Account deleted successfully.');
        }
      } else {
        closeProgress();
        final msg = tryExtractMessage(response.body) ??
            'Failed to delete account. Please try again.';
        if (mounted) {
          AppSnackBar.error(context, msg);
        }
      }
    } catch (e) {
      closeProgress();
      if (mounted) {
        AppSnackBar.error(context, 'Network error. Please try again.');
      }
    }
  }

  // Helper to try extract a message from response body
  String? tryExtractMessage(String body) {
    try {
      final decoded = json.decode(body);
      if (decoded is Map && decoded['message'] != null) {
        return decoded['message'].toString();
      }
    } catch (_) {}
    return null;
  }

  Future<void> _resetProgress() async {
    final confirmed = await _confirmSheet(
      icon: Icons.refresh_rounded,
      color: context.eco.warning,
      title: 'Reset Progress',
      message:
          'This will clear your daily logs, eco points, badges, and challenge progress. You\'ll need to complete the setup process again.',
      confirmLabel: 'Reset',
    );
    if (!confirmed) return;

    try {
      final accessToken = await TokenManager.getValidAccessToken();
      if (accessToken == null) {
        throw Exception('No valid access token available');
      }

      // Make API call to reset progress
      final response = await http.post(
        Uri.parse('${ApiService.baseUrl}/api/user/reset-progress'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Clear local onboarding completion flag so app restart goes to survey
        await OnboardingService.clearCompletionFlag();

        if (mounted) {
          AppSnackBar.success(context, 'Progress reset successfully!');
          // Navigate to survey with force parameter to bypass completion check
          context.go('/survey?force=true');
        }
      } else {
        if (mounted) {
          AppSnackBar.error(
              context, 'Failed to reset progress. Please try again.');
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.error(context,
            'Network error. Please check your connection and try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<UserProfileProvider>();
    final userProfile = profileProvider.profile;
    final isLoading = profileProvider.isLoading;
    final eco = context.eco;

    return Scaffold(
      backgroundColor: eco.background,
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          // Settings is pushed over the shell; pop back to whichever tab
          // the user came from instead of always landing on Dashboard.
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width * 0.045,
            vertical: MediaQuery.of(context).size.height * 0.015,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile
              UserInfoStuff(userProfile: userProfile, isLoading: isLoading),
              const SizedBox(height: 16),
              EditButton(
                  onProfileUpdated: () => profileProvider.refreshProfile()),
              const SizedBox(height: 28),

              // ——— Preferences ———
              const _SectionHeader('Preferences'),
              _SettingsCard(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        NotificationsPanel(),
                        FlutterSwitch(
                          value: notificationsEnabled,
                          onToggle: _toggleNotifications,
                          width: 50,
                          height: 30,
                          toggleSize: 26,
                          activeColor: eco.accent,
                          inactiveColor: eco.outline,
                          activeToggleColor: Colors.white,
                          inactiveToggleColor: Colors.white,
                          borderRadius: 15,
                          padding: 2,
                          duration: const Duration(milliseconds: 200),
                        ),
                      ],
                    ),
                  ),
                  if (notificationsEnabled)
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: eco.surfaceAlt.withAlpha(120),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: _prefsLoading
                          ? const Center(
                              child: SizedBox(
                                height: 24,
                                width: 24,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Notification Types',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: eco.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _buildNotificationPrefRow(
                                  'Daily Log Reminders',
                                  'Remind me if I forget to log',
                                  _dailyLogReminders,
                                  (value) => _updateNotificationPreference(
                                      'dailyLogReminders', value),
                                ),
                                const SizedBox(height: 12),
                                _buildNotificationPrefRow(
                                  'Challenge Updates',
                                  'New challenges and completions',
                                  _challengeUpdates,
                                  (value) => _updateNotificationPreference(
                                      'challengeUpdates', value),
                                ),
                                const SizedBox(height: 12),
                                _buildNotificationPrefRow(
                                  'Achievements',
                                  'Level ups and badges earned',
                                  _gamificationMilestones,
                                  (value) => _updateNotificationPreference(
                                      'gamificationMilestones', value),
                                ),
                              ],
                            ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    child: ThemToggleSection(),
                  ),
                ],
              ),

              // ——— Community ———
              const _SectionHeader('Community'),
              _SettingsCard(
                children: [
                  _MenuRow(
                    icon: Icons.groups_rounded,
                    title: 'Manage Communities',
                    onTap: () => context.push('/manage-communities'),
                  ),
                  _MenuRow(
                    icon: Icons.block_rounded,
                    title: 'Blocked Users',
                    onTap: () => context.push('/blocked-users'),
                  ),
                  _MenuRow(
                    icon: Icons.card_giftcard_rounded,
                    title: 'Invite Friends',
                    subtitle: userProfile?['referralCode'] != null
                        ? 'Your code: ${userProfile?['referralCode']}'
                        : null,
                    onTap: () => _shareReferral(
                        userProfile?['referralCode']?.toString()),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 20),
                      tooltip: 'Copy referral code',
                      onPressed: () {
                        final code =
                            userProfile?['referralCode']?.toString() ?? '';
                        if (code.isEmpty) return;
                        Clipboard.setData(ClipboardData(text: code));
                        AppSnackBar.success(context, 'Referral code copied');
                      },
                    ),
                  ),
                ],
              ),

              // ——— Support & legal ———
              const _SectionHeader('Support & Legal'),
              _SettingsCard(
                children: [
                  _MenuRow(
                    icon: Icons.help_outline_rounded,
                    title: 'Help & Feedback',
                    onTap: () => context.push('/help-feedback'),
                  ),
                  _MenuRow(
                    icon: Icons.eco_rounded,
                    title: 'About Us',
                    onTap: () => context.push('/about-us'),
                  ),
                  _MenuRow(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy Policy',
                    onTap: () => context.push('/privacy-policy'),
                  ),
                  _MenuRow(
                    icon: Icons.description_outlined,
                    title: 'Terms of Service',
                    onTap: () => context.push('/terms-of-service'),
                  ),
                ],
              ),

              // ——— Account (danger zone) ———
              const _SectionHeader('Account'),
              _SettingsCard(
                children: [
                  _MenuRow(
                    icon: Icons.logout_rounded,
                    title: 'Log Out',
                    onTap: _logout,
                  ),
                  _MenuRow(
                    icon: Icons.refresh_rounded,
                    title: 'Reset Progress',
                    subtitle: 'Clears logs, points, and challenges',
                    color: eco.warning,
                    onTap: _resetProgress,
                  ),
                  _MenuRow(
                    icon: Icons.delete_forever_rounded,
                    title: 'Delete Account',
                    subtitle: 'Permanent — removes all your data',
                    color: eco.error,
                    onTap: _deleteAccount,
                  ),
                ],
              ),

              SizedBox(
                  height: MediaQuery.of(context).size.height * 0.03),
            ],
          ),
        ),
      ),
    );
  }

  void _shareReferral(String? code) {
    if (code == null || code.isEmpty) {
      AppSnackBar.info(context, 'Your referral code isn\'t available yet.');
      return;
    }
    Share.share(
      'I\'m tracking my carbon footprint with EcoCue 🌱 Join me with my code $code and we both earn eco points!\n\nGet the app: https://linktr.ee/EcoCue',
      subject: 'Join me on EcoCue',
    );
  }

  Widget _buildNotificationPrefRow(
    String title,
    String subtitle,
    bool value,
    Function(bool) onChanged,
  ) {
    final eco = context.eco;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 15,
                  color: eco.textBody,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: eco.textSecondary,
                ),
              ),
            ],
          ),
        ),
        FlutterSwitch(
          value: value,
          onToggle: onChanged,
          width: 44,
          height: 26,
          toggleSize: 22,
          activeColor: eco.accent,
          inactiveColor: eco.outline,
          activeToggleColor: Colors.white,
          inactiveToggleColor: Colors.white,
          borderRadius: 13,
          padding: 2,
          duration: const Duration(milliseconds: 200),
        ),
      ],
    );
  }
}

/// Small uppercase section label — replaces the 28px bold pseudo-titles.
class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8, left: 4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: context.eco.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

/// Card container holding a group of settings rows.
class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: eco.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: eco.outline),
      ),
      child: Column(children: children),
    );
  }
}

/// One settings row: leading icon, title, optional subtitle/trailing, and a
/// destructive [color] treatment for danger-zone actions (U10).
class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? color;
  final Widget? trailing;
  final VoidCallback onTap;

  const _MenuRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.color,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    final effectiveColor = color ?? eco.textBody;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(icon,
                size: 22, color: color ?? eco.textSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: effectiveColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 12,
                        color: (color ?? eco.textSecondary)
                            .withAlpha(color != null ? 180 : 255),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            trailing ??
                Icon(Icons.chevron_right,
                    color: (color ?? eco.textSecondary).withAlpha(150)),
          ],
        ),
      ),
    );
  }
}

class EditButton extends StatefulWidget {
  final VoidCallback? onProfileUpdated;

  const EditButton({
    super.key,
    required this.onProfileUpdated,
  });

  @override
  State<EditButton> createState() => _EditButtonState();
}

class _EditButtonState extends State<EditButton> {
  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () async {
          // Navigate to edit page and wait for result
          final result = await context.push('/edit-profile');

          // If data was updated, trigger the callback
          if (result == true && widget.onProfileUpdated != null) {
            widget.onProfileUpdated!();
          }
        },
        icon: const Icon(Icons.edit_rounded, size: 18),
        label: const Text('Edit Profile'),
        style: OutlinedButton.styleFrom(
          foregroundColor: eco.accent,
          side: BorderSide(color: eco.accent.withAlpha(120)),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
      ),
    );
  }
}
