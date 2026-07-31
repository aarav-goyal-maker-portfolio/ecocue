import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/core/theme/theme_provider.dart';
import 'package:ecohealth/widgets/cached_profile_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:provider/provider.dart';

class ThemToggleSection extends StatelessWidget {
  const ThemToggleSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ThemePanel(),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) {
              return SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto_rounded),
                    tooltip: 'Match system theme',
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_rounded),
                    tooltip: 'Light theme',
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_rounded),
                    tooltip: 'Dark theme',
                  ),
                ],
                selected: {themeProvider.themeMode},
                onSelectionChanged: (selection) =>
                    themeProvider.setMode(selection.first),
                showSelectedIcon: false,
              );
            },
          ),
        ],
      ),
    );
  }
}

class UserInfoStuff extends StatelessWidget {
  final Map<String, dynamic>? userProfile;
  final bool isLoading;

  const UserInfoStuff({super.key, this.userProfile, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Row(
        children: [
          Container(
            width: MediaQuery.of(context).size.width * 0.24,
            height: MediaQuery.of(context).size.width * 0.24,
            decoration: BoxDecoration(
              color: Color(0xFFD4A574),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            ),
          ),
          SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 120,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.grey[700],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.0045),
              Container(
                width: 100,
                height: 16,
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ],
      );
    }

    // Default values if no profile data
    String name = userProfile?['name'] ?? 'User';
    String gender = userProfile?['gender'] ?? 'Unknown';
    String? profilePictureUrl = userProfile?['profilePictureUrl'];

    return Row(
      children: [
        CachedProfileImage(
          imageUrl: profilePictureUrl,
          size: MediaQuery.of(context).size.width * 0.24,
          fallbackInitial: name,
        ),
        SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(
                  color: context.communityPostContent,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.0045),
              Text(
                gender,
                style: TextStyle(
                  color: context.communityPostContent,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class NotificationsPanel extends StatelessWidget {
  const NotificationsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Notifications',
            style: TextStyle(
              color: context.communityPostContent,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Enable or disable push notifications',
            style: TextStyle(
              color: Color(0xFF9CBABA),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class ThemePanel extends StatelessWidget {
  const ThemePanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Theme',
            style: TextStyle(
              color: context.communityPostContent,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'System, light, or dark',
            style: TextStyle(
              color: Color(0xFF9CBABA),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class LogOutButton extends StatelessWidget {
  final VoidCallback onLogout;

  const LogOutButton({super.key, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width / 2,
      child: ElevatedButton(
        onPressed: onLogout,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.postLikedColor,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: Text(
          'Log Out',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
