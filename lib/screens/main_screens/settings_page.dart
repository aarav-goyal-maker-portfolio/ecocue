import 'dart:convert';
import 'dart:ui';

import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/community_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/provider/user_profile_provider.dart';
import 'package:ecohealth/core/theme/theme_provider.dart';
import 'package:ecohealth/services/climate_news_service.dart';
import 'package:ecohealth/services/notification_service.dart';
import 'package:ecohealth/services/footprint_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:ecohealth/widgets/settings_page_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:ecohealth/constants/AppColors.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/token_manager.dart';
import 'package:http/http.dart' as http;
import 'package:ecohealth/services/onboarding_service.dart';
// For the extension

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool notificationsEnabled = true;
  bool darkTheme = true;
  // userProfile is now managed by UserProfileProvider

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
        final systemEnabled = await NotificationService.areNotificationsEnabled();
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

      if (cachedDailyLog != null || cachedChallengeUpdates != null || cachedMilestones != null) {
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
        await prefs.setBool('pref_gamificationMilestones', _gamificationMilestones);
      } else {
        if (mounted) setState(() => _prefsLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _prefsLoading = false);
    }
  }

  /// Update a specific notification preference
  Future<void> _updateNotificationPreference(String key, bool value) async {
    // Optimistically update UI
    setState(() {
      switch (key) {
        case 'dailyLogReminders':
          _dailyLogReminders = value;
          break;
        case 'challengeUpdates':
          _challengeUpdates = value;
          break;
        case 'gamificationMilestones':
          _gamificationMilestones = value;
          break;
      }
    });

    // Update cache immediately for instant loading next time
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pref_$key', value);

    try {
      final success = await ApiService.updateNotificationPreferences({key: value});
      if (!success && mounted) {
        // Revert on failure
        setState(() {
          switch (key) {
            case 'dailyLogReminders':
              _dailyLogReminders = !value;
              break;
            case 'challengeUpdates':
              _challengeUpdates = !value;
              break;
            case 'gamificationMilestones':
              _gamificationMilestones = !value;
              break;
          }
        });
        // Revert cache too
        await prefs.setBool('pref_$key', !value);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to update preference', style: TextStyle(fontFamily: 'Lexend')),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      // Revert on error
      if (mounted) {
        setState(() {
          switch (key) {
            case 'dailyLogReminders':
              _dailyLogReminders = !value;
              break;
            case 'challengeUpdates':
              _challengeUpdates = !value;
              break;
            case 'gamificationMilestones':
              _gamificationMilestones = !value;
              break;
          }
        });
        // Revert cache too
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
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Notifications are blocked in your device settings. Enable them there to get reminders.',
                  style: TextStyle(fontFamily: 'Lexend'),
                ),
                backgroundColor: Colors.orange,
                duration: Duration(seconds: 3),
              ),
            );
          }
          return;
        }

        // Permission granted: register the token and subscribe.
        await NotificationService.registerTokenWithBackend();
        await NotificationService.subscribeToTopic('general');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Notifications enabled',
                style: TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: context.switchActiveColor,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        // Disable notifications: delete token and unsubscribe from topics
        await NotificationService.unsubscribeFromTopic('general');
        await NotificationService.deleteToken();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Notifications disabled',
                style: TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: Colors.grey,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      // Revert state if operation fails
      setState(() {
        notificationsEnabled = !value;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to update notification settings',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }


  Future<void> _logout() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Show modern confirmation bottom sheet
    bool? shouldLogout = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext modalContext) {
        return Container(
          padding: EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                margin: EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.red.withAlpha(30),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.logout_rounded,
                  color: Colors.red,
                  size: 32,
                ),
              ),
              SizedBox(height: 20),
              // Title
              Text(
                'Log Out',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              SizedBox(height: 12),
              // Description
              Text(
                'Are you sure you want to log out of your account?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? Colors.white60 : Colors.black54,
                  fontFamily: 'Lexend',
                  fontSize: 15,
                ),
              ),
              SizedBox(height: 28),
              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(modalContext).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(
                          color: isDark ? Colors.white24 : Colors.black12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black54,
                          fontFamily: 'Lexend',
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(modalContext).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: EdgeInsets.symmetric(vertical: 16),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Log Out',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'Lexend',
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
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

    if (shouldLogout != true) return;

    try {
      // Get the stored token
      String? token = await TokenManager.getAccessToken();

      // Make API call to logout (but don't let it block the logout process)
      try {
        final response = await http
            .post(
              Uri.parse('${ApiService.baseUrl}/api/auth/logout'),
              headers: {
                'Content-Type': 'application/json',
                if (token != null) 'Authorization': 'Bearer $token',
              },
            )
            .timeout(Duration(seconds: 5)); // Add timeout to prevent hanging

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
        // Use pushReplacementNamed or pushAndRemoveUntil to prevent back navigation
        context.go('/welcome');

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Successfully logged out',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: context.switchActiveColor,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      // Force clear everything even on error
      // Try to unregister FCM token first (while we might still have valid tokens)
      try {
        await NotificationService.unregisterToken();
      } catch (_) {}

      try {
        await TokenManager.signOut();
      } catch (clearError) {
      }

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
        // Update AuthProvider state even on error
        try {
          await Provider.of<AuthProvider>(context, listen: false).signOut();
        } catch (providerError) {
        }

        // Navigate away
        context.go('/welcome');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Logged out with errors',
              style: TextStyle(fontFamily: 'Lexend'),
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _deleteAccount() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext modalContext) {
        bool isDeleting = false;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle bar
                  Container(
                    width: 40,
                    height: 4,
                    margin: EdgeInsets.only(bottom: 24),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Icon
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.red.withAlpha(30),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.delete_forever_rounded,
                      color: Colors.red,
                      size: 32,
                    ),
                  ),
                  SizedBox(height: 20),
                  // Title
                  Text(
                    'Delete Account',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontFamily: 'Lexend',
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                    ),
                  ),
                  SizedBox(height: 12),
                  // Description
                  Text(
                    'This will permanently delete your account and all associated data from our servers, including your profile, posts, activity history, and personal information.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.black54,
                      fontFamily: 'Lexend',
                      fontSize: 15,
                    ),
                  ),
                  SizedBox(height: 16),
                  // Warning box
                  Container(
                    padding: EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.red.withAlpha(20),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.withAlpha(50)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.red, size: 22),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'This action cannot be undone',
                            style: TextStyle(
                              color: Colors.red,
                              fontFamily: 'Lexend',
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 28),
                  // Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isDeleting ? null : () => Navigator.of(modalContext).pop(),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            side: BorderSide(
                              color: isDark ? Colors.white24 : Colors.black12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                              color: isDark ? Colors.white70 : Colors.black54,
                              fontFamily: 'Lexend',
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isDeleting
                              ? null
                              : () async {
                                  setModalState(() => isDeleting = true);

                                  try {
                                    final accessToken = await TokenManager.getValidAccessToken();
                                    if (accessToken == null) {
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Unable to delete account: not authenticated',
                                              style: TextStyle(fontFamily: 'Lexend'),
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                      setModalState(() => isDeleting = false);
                                      return;
                                    }

                                    final uri = Uri.parse('${ApiService.baseUrl}/api/auth/delete-account');

                                    final response = await http.delete(
                                      uri,
                                      headers: {
                                        'Authorization': 'Bearer $accessToken',
                                        'Content-Type': 'application/json',
                                      },
                                    ).timeout(Duration(seconds: 15));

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

                                      if (mounted) {
                                        Navigator.of(modalContext).pop();
                                        context.go('/welcome');
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Account deleted successfully.',
                                              style: TextStyle(fontFamily: 'Lexend'),
                                            ),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      }
                                    } else {
                                      final msg = tryExtractMessage(response.body) ?? 'Failed to delete account (${response.statusCode}).';
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(msg, style: TextStyle(fontFamily: 'Lexend')),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Network error. Please try again.', style: TextStyle(fontFamily: 'Lexend')),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  } finally {
                                    if (mounted) setModalState(() => isDeleting = false);
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            disabledBackgroundColor: Colors.red.withAlpha(150),
                            padding: EdgeInsets.symmetric(vertical: 16),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: isDeleting
                              ? SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : Text(
                                  'Delete Account',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontFamily: 'Lexend',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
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
      },
    );
  }

  // Helper to try extract a message from response body
  String? tryExtractMessage(String body) {
    try {
      final decoded = json.decode(body);
      if (decoded is Map && decoded['message'] != null) return decoded['message'].toString();
    } catch (_) {}
    return null;
  }

  Future<void> _resetProgress() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    bool? shouldReset = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext modalContext) {
        return Container(
          padding: EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                margin: EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.amber.withAlpha(30),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.refresh_rounded,
                  color: Colors.amber.shade700,
                  size: 32,
                ),
              ),
              SizedBox(height: 20),
              // Title
              Text(
                'Reset Progress',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              SizedBox(height: 12),
              // Description
              Text(
                'This will clear your daily logs, eco points, badges, and challenge progress. You\'ll need to complete the setup process again.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? Colors.white60 : Colors.black54,
                  fontFamily: 'Lexend',
                  fontSize: 15,
                ),
              ),
              SizedBox(height: 28),
              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(modalContext).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(
                          color: isDark ? Colors.white24 : Colors.black12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black54,
                          fontFamily: 'Lexend',
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(modalContext).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber.shade700,
                        padding: EdgeInsets.symmetric(vertical: 16),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Reset',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'Lexend',
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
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

    if (shouldReset == true) {
      try {
        final accessToken = await TokenManager.getValidAccessToken();
        if (accessToken == null) {
          throw Exception('No valid access token available');
        }

        // Make API call to reset progress
        final response = await http.post(
          Uri.parse(
            '${ApiService.baseUrl}/api/user/reset-progress',
          ),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
        );

        if (response.statusCode == 200) {
          final responseData = json.decode(response.body);

          // Clear local onboarding completion flag so app restart goes to survey
          await OnboardingService.clearCompletionFlag();

          if (mounted) {
            // Show success message with details from API response
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Progress reset successfully!',
                  style: TextStyle(fontFamily: 'Lexend'),
                ),
                backgroundColor: context.switchActiveColor,
                duration: Duration(seconds: 3),
              ),
            );

            // Navigate to survey with force parameter to bypass completion check
            context.go('/survey?force=true');
          }
        } else {

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Failed to reset progress (${response.statusCode}). Please try again.',
                  style: TextStyle(fontFamily: 'Lexend'),
                ),
                backgroundColor: Colors.red,
                duration: Duration(seconds: 2),
              ),
            );
          }
        }
      } catch (e) {
        // Handle network error
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Network error. Please check your connection and try again.',
                style: TextStyle(fontFamily: 'Lexend'),
              ),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    }

    // 🔥 Previous logout functionality removed
    // await TokenManager.clearTokens();
    // context.go('/welcome');
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<UserProfileProvider>();
    final userProfile = profileProvider.profile;
    final isLoading = profileProvider.isLoading;

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.communityPostContent),
          onPressed: () => context.go('/dashboard'),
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
              // Profile Section
              UserInfoStuff(userProfile: userProfile, isLoading: isLoading),

              SizedBox(height: MediaQuery.of(context).size.height * 0.0225),

              EditButton(onProfileUpdated: () => profileProvider.refreshProfile()),

              SizedBox(height: MediaQuery.of(context).size.height * 0.04),

              // Account Settings
              CustomSettingsPageSubtitleHeader(text: 'Account Settings'),

              SizedBox(height: MediaQuery.of(context).size.height * 0.014),

              // Notifications Toggle
              Container(
                margin: EdgeInsets.only(bottom: 12),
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
                      activeColor: context.switchActiveColor,
                      inactiveColor: context.switchInactiveColor,
                      activeToggleColor: Colors.white,
                      inactiveToggleColor: Colors.white,
                      borderRadius: 15,
                      padding: 2,
                      duration: Duration(milliseconds: 200),
                    ),
                  ],
                ),
              ),

              // Notification Preferences (shown when notifications are enabled)
              if (notificationsEnabled) ...[
                Container(
                  margin: EdgeInsets.only(bottom: 20),
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white.withOpacity(0.05)
                        : Colors.black.withOpacity(0.03),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _prefsLoading
                      ? Center(
                          child: SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notification Types',
                              style: TextStyle(
                                fontFamily: 'Lexend',
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: context.communityPostContent.withOpacity(0.7),
                              ),
                            ),
                            SizedBox(height: 16),
                            _buildNotificationPrefRow(
                              'Daily Log Reminders',
                              'Remind me if I forget to log',
                              _dailyLogReminders,
                              (value) => _updateNotificationPreference('dailyLogReminders', value),
                            ),
                            SizedBox(height: 12),
                            _buildNotificationPrefRow(
                              'Challenge Updates',
                              'New challenges and completions',
                              _challengeUpdates,
                              (value) => _updateNotificationPreference('challengeUpdates', value),
                            ),
                            SizedBox(height: 12),
                            _buildNotificationPrefRow(
                              'Achievements',
                              'Level ups and badges earned',
                              _gamificationMilestones,
                              (value) => _updateNotificationPreference('gamificationMilestones', value),
                            ),
                          ],
                        ),
                ),
              ] else ...[
                SizedBox(height: 8),
              ],

              // Theme Toggle
              ThemToggleSection(),

              // App Settings
              CustomSettingsPageSubtitleHeader(text: 'App Settings'),
              SizedBox(height: MediaQuery.of(context).size.height * 0.014),

              // Menu Items
              _buildMenuItem('Manage Communities', () {
                context.push('/manage-communities');
              }),
              _buildMenuItem('Reset Progress', () {
                _resetProgress();
              }),
              _buildMenuItem('Privacy Policy', () {
                context.push('/privacy-policy');
              }),
              _buildMenuItem('Help & Feedback', () {
                context.push('/help-feedback');
              }),
              _buildMenuItem('About Us', () {
                context.push('/about-us');
              }),
              _buildMenuItem('Delete Account', () {
                _deleteAccount();
              }),

              SizedBox(height: MediaQuery.of(context).size.height * 0.014),
              CustomSettingsPageSubtitleHeader(text: 'Your Referral Code'),
              SizedBox(height: MediaQuery.of(context).size.height * 0.014),
              ReferralCodeBox(
                referralCode: userProfile?['referralCode'] ?? 'Unknown',
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.014),

              SizedBox(height: MediaQuery.of(context).size.height * 0.018),

              // Log Out Button with actual functionality
              Center(child: LogOutButton(onLogout: _logout)),
              SizedBox(height: MediaQuery.of(context).size.height * 0.018),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationPrefRow(
    String title,
    String subtitle,
    bool value,
    Function(bool) onChanged,
  ) {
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
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.w500,
                  fontSize: 15,
                  color: context.communityPostContent,
                ),
              ),
              SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 12,
                  color: context.communityPostContent.withAlpha(153),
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
          activeColor: context.switchActiveColor,
          inactiveColor: context.switchInactiveColor,
          activeToggleColor: Colors.white,
          inactiveToggleColor: Colors.white,
          borderRadius: 13,
          padding: 2,
          duration: Duration(milliseconds: 200),
        ),
      ],
    );
  }

  Widget _buildMenuItem(String title, VoidCallback onTap) {
    return Container(
      margin: EdgeInsets.only(bottom: 16, top: 16),
      child: InkWell(
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                color: context.communityPostContent,
                fontSize: 18,
                fontWeight: FontWeight.w500,
                fontFamily: 'Lexend',
              ),
            ),
            Icon(Icons.chevron_right, color: context.communityPostContent),
          ],
        ),
      ),
    );
  }
}

class EditButton extends StatefulWidget {
  final VoidCallback? onProfileUpdated; // Add callback parameter

  const EditButton({
    super.key,
    required this.onProfileUpdated, // Optional callback
  });

  @override
  State<EditButton> createState() => _EditButtonState();
}

class _EditButtonState extends State<EditButton> {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.all(0),
      child: ElevatedButton(
        onPressed: () async {
          // Navigate to edit page and wait for result
          final result = await context.push('/edit-profile');

          // If data was updated, trigger the callback
          if (result == true && widget.onProfileUpdated != null) {
            widget.onProfileUpdated!(); // Call the parent's refresh function
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Color(0xFFCCE1C4),
          foregroundColor: const Color(0xFF2D5A27), // Dark green for readability
          padding: EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
        child: Text(
          'Edit',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            fontFamily: 'Lexend',
          ),
        ),
      ),
    );
  }
}

class CustomSettingsPageSubtitleHeader extends StatelessWidget {
  final String text;
  const CustomSettingsPageSubtitleHeader({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: context.communityPostContent,
        fontSize: 28,
        fontWeight: FontWeight.bold,
        fontFamily: 'Lexend',
      ),
    );
  }
}

class ReferralCodeBox extends StatelessWidget {
  final String referralCode;

  const ReferralCodeBox({super.key, required this.referralCode});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), // glass blur
        child: Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(200), // translucent beige-white
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.4), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  referralCode.isNotEmpty ? referralCode : 'Unknown',
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Lexend',
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: referralCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Referral code copied')),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.copy,
                    size: 18,
                    color: Colors.black54,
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
