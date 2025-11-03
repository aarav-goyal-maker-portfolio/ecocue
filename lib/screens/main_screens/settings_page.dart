import 'dart:convert';
import 'dart:ui';

import 'package:ecohealth/core/theme/theme_provider.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:ecohealth/widgets/settings_page_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/token_manager.dart';
import 'package:http/http.dart' as http;
// For the extension

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool notificationsEnabled = true;
  bool darkTheme = true;
  Map<String, dynamic>? userProfile;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    try {
      // Set loading state
      setState(() {
        isLoading = true;
      });

      // First try to get cached user data
      final cachedUserData = await TokenManager.getUserData();
      if (cachedUserData != null) {
        setState(() {
          userProfile = cachedUserData;
          isLoading = false;
        });
      }

      // Then fetch fresh data from API
      final freshProfile = await ApiService.getUserProfile();
      if (freshProfile != null) {
        setState(() {
          userProfile = freshProfile;
          isLoading = false;
        });

        // Update cached data
        await TokenManager.saveTokens(
          accessToken: await TokenManager.getAccessToken() ?? '',
          refreshToken: await TokenManager.getRefreshToken() ?? '',
          userData: freshProfile,
        );
      } else {
        // If API call fails but we have cached data, that's ok
        if (cachedUserData == null) {
          setState(() {
            isLoading = false;
          });

          // Check mounted before using context
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to load profile data'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });

      // Check mounted before using context
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading profile: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _logout() async {
    // Show confirmation dialog
    bool? shouldLogout = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: Text(
            'Log Out',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Lexend',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Are you sure you want to log out?',
            style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                'Log Out',
                style: TextStyle(
                  color: context.logOutButtonTextColor,
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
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
              Uri.parse('https://bckn.bytespheredigital.com/api/auth/logout'),
              headers: {
                'Content-Type': 'application/json',
                if (token != null) 'Authorization': 'Bearer $token',
              },
            )
            .timeout(Duration(seconds: 5)); // Add timeout to prevent hanging

      } catch (apiError) {
        // Continue with local logout even if API call fails
      }

      // Perform local logout operations
      // Use TokenManager.signOut() which already handles both Google and Firebase signout
      await TokenManager.signOut(); // This already calls clearTokens() internally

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
      try {
        await TokenManager.signOut();
      } catch (clearError) {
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
    // Present a modal bottom sheet with a clear, irreversible warning and a prominent Delete button
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext modalContext) {
        bool isDeleting = false;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Delete Account',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'Lexend',
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(modalContext).pop(),
                        icon: Icon(Icons.close, color: Colors.white70),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Text(
                    'This will permanently delete your account and ALL associated data from our servers. This includes your profile, profile picture, posts, media, activity logs, daily records, gamification data, and onboarding responses.',
                    style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
                  ),
                  SizedBox(height: 12),
                  Text(
                    '⚠️ WARNING: This action is IRREVERSIBLE.',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontFamily: 'Lexend',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 18),

                  // Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: Colors.white24),
                          ),
                          onPressed: isDeleting
                              ? null
                              : () {
                                  Navigator.of(modalContext).pop();
                                },
                          child: Text(
                            'Cancel',
                            style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            padding: EdgeInsets.symmetric(vertical: 14),
                          ),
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

                                    // TODO: Replace this URL with the real delete-account endpoint when provided
                                    final uri = Uri.parse('https://bckn.bytespheredigital.com/api/user/delete-account');

                                    final response = await http.post(
                                      uri,
                                      headers: {
                                        'Authorization': 'Bearer $accessToken',
                                        'Content-Type': 'application/json',
                                      },
                                    ).timeout(Duration(seconds: 15));

                                    if (response.statusCode == 200 || response.statusCode == 204) {
                                      // Successful deletion: clear tokens and sign out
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
                                            content: Text(
                                              msg,
                                              style: TextStyle(fontFamily: 'Lexend'),
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Network error. Please try again.',
                                            style: TextStyle(fontFamily: 'Lexend'),
                                          ),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  } finally {
                                    if (mounted) setModalState(() => isDeleting = false);
                                  }
                                },
                          child: isDeleting
                              ? SizedBox(height: 16, width: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : Text(
                                  'Delete Account',
                                  style: TextStyle(color: Colors.white, fontFamily: 'Lexend', fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                    ],
                  ),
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
    // Show confirmation dialog
    bool? shouldReset = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: Text(
            'Reset Progress',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Lexend',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Are you sure you want to reset your progress? This will clear your daily logs, eco points, badges, and challenge progress while preserving your profile and onboarding data.',
            style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                'Reset',
                style: TextStyle(
                  color: context.logOutButtonTextColor,
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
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
            'https://bckn.bytespheredigital.com/api/user/reset-progress',
          ),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
        );


        if (response.statusCode == 200) {
          final responseData = json.decode(response.body);

          if (mounted) {
            // Show success message with details from API response
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  responseData['message'] ?? 'Progress reset successfully!',
                  style: TextStyle(fontFamily: 'Lexend'),
                ),
                backgroundColor: context.switchActiveColor,
                duration: Duration(seconds: 3),
              ),
            );
          }
        } else {
          // Handle API error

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

  Widget build(BuildContext context) {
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

              EditButton(onProfileUpdated: _loadUserProfile),

              SizedBox(height: MediaQuery.of(context).size.height * 0.04),

              // Account Settings
              CustomSettingsPageSubtitleHeader(text: 'Account Settings'),

              SizedBox(height: MediaQuery.of(context).size.height * 0.014),

              // Notifications Toggle
              Container(
                margin: EdgeInsets.only(bottom: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    NotificationsPanel(),
                    FlutterSwitch(
                      value: notificationsEnabled,
                      onToggle: (value) {
                        setState(() {
                          notificationsEnabled = value;
                        });
                      },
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

              // Theme Toggle
              ThemToggleSection(),

              // App Settings
              CustomSettingsPageSubtitleHeader(text: 'App Settings'),
              SizedBox(height: MediaQuery.of(context).size.height * 0.014),

              // Menu Items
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
          foregroundColor: context.editButtonTextColor,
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
