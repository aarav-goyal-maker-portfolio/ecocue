import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/token_manager.dart';

class MainNavigation extends StatefulWidget {
  final Widget child;
  
  const MainNavigation({Key? key, required this.child}) : super(key: key);

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0; // Start with Dashboard page (index 0) as default
  Map<String, dynamic>? userProfile;

  static const Map<String, int> countryTimezoneOffsets = {
    'India': 330, // UTC+5:30 (in minutes)
    'United States': -300, // UTC-5 (EST, in minutes)
    'United Kingdom': 0, // UTC+0 (GMT, in minutes)
    'United Arab Emirates': 240, // UTC+4 (in minutes)
    'Canada': -300, // UTC-5 (EST, in minutes)
    'Australia': 600, // UTC+10 (AEST, in minutes)
    'Germany': 60, // UTC+1 (CET, in minutes)
    'France': 60, // UTC+1 (CET, in minutes)
    'Netherlands': 60, // UTC+1 (CET, in minutes)
    'Singapore': 480, // UTC+8 (in minutes)
  };

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    try {
      final cachedUserData = await TokenManager.getUserData();
      if (mounted && cachedUserData != null) {
        setState(() {
          userProfile = cachedUserData;
        });
      }
    } catch (e) {
      // Handle error silently
    }
  }

  void _onNavTap(int index) {
    setState(() {
      _currentIndex = index;
    });

    switch (index) {
      case 0:
        context.go('/dashboard');
        break;
      case 1:
        _handleDailyLogNavTap();
        break;
      case 2:
        context.go('/challenges');
        break;
      case 3:
        context.go('/community');
        break;
      case 4:
        // Profile page navigates to settings completely (no bottom nav)
        context.push('/settings');
        break;
    }
  }

  void _handleDailyLogNavTap() {
    // Get user's country
    final userCountry = userProfile?['country'] ?? "India";

    // Get the timezone offset for the user's country
    final timezoneOffsetMinutes =
        countryTimezoneOffsets[userCountry] ??
        330; // Default to India if country not found

    // Get current UTC time, then convert to user's timezone
    final utcNow = DateTime.now().toUtc();
    final userLocalTime = utcNow.add(
      Duration(minutes: timezoneOffsetMinutes),
    );
    final currentHour = userLocalTime.hour;

    // Debug information
    print('🔍 Daily Log Access Debug:');
    print('   User Country: $userCountry');
    print('   Timezone Offset: $timezoneOffsetMinutes minutes');
    print('   UTC Time: ${utcNow.hour}:${utcNow.minute}');
    print('   User Local Time: ${userLocalTime.hour}:${userLocalTime.minute}');
    print('   Current Hour: $currentHour');
    print('   Is After 9 PM: ${currentHour >= 21}');

    if (currentHour >= 21) {
      // 9 PM or later in user's local time
      context.go('/daily-log-nav');
    } else {
      // Show restriction dialog and reset nav index
      _showTimeRestrictionDialog(userCountry);
      setState(() {
        _currentIndex = 0; // Reset to dashboard
      });
    }
  }

  void _showTimeRestrictionDialog(String userCountry) {
    final timezoneOffsetMinutes = countryTimezoneOffsets[userCountry] ?? 330;
    final utcTime = DateTime.now().toUtc();
    final userLocalTime = utcTime.add(
      Duration(minutes: timezoneOffsetMinutes),
    );
    final localTimeString =
        "${userLocalTime.hour.toString().padLeft(2, '0')}:${userLocalTime.minute.toString().padLeft(2, '0')}";

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: Text(
            'Daily Log Restricted',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Lexend',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily log is only available from 9:00 PM onwards in your local time.',
                style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
              ),
              SizedBox(height: 8),
              Text(
                'Your current local time: $localTimeString',
                style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
              ),
              Text(
                'Country: $userCountry',
                style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(
                'OK',
                style: TextStyle(
                  color: context.activeNavIconColor,
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // Update current index based on current route
  void _updateCurrentIndex(String route) {
    switch (route) {
      case '/dashboard':
        if (mounted) {
          setState(() {
            _currentIndex = 0;
          });
        }
        break;
      case '/daily-log-nav':
        if (mounted) {
          setState(() {
            _currentIndex = 1;
          });
        }
        break;
      case '/challenges':
        if (mounted) {
          setState(() {
            _currentIndex = 2;
          });
        }
        break;
      case '/community':
        if (mounted) {
          setState(() {
            _currentIndex = 3;
          });
        }
        break;
      case '/settings':
        if (mounted) {
          setState(() {
            _currentIndex = 4;
          });
        }
        break;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = GoRouterState.of(context).matchedLocation;
    _updateCurrentIndex(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: SafeArea(
        child: widget.child,
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: context.dashboardBackground,
        border: Border(
          top: BorderSide(color: Colors.grey, width: 0.15),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(Icons.dashboard, 'Dashboard', 0),
          _buildNavItem(Icons.eco, 'Daily Log', 1),
          _buildNavItem(Icons.emoji_events, 'Challenges', 2),
          _buildNavItem(Icons.people, 'Community', 3),
          _buildNavItem(Icons.person, 'Profile', 4),
        ],
      ),
    );
  }
Widget _buildNavItem(IconData icon, String label, int index) {
  bool isActive = _currentIndex == index;

  return Expanded(
    child: InkWell(
      onTap: () => _onNavTap(index),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isActive ? context.activeNavIconColor : Color(0xFF9EC794),
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 12,
                color: isActive ? context.activeNavIconColor : Color(0xFF9EC794),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
}