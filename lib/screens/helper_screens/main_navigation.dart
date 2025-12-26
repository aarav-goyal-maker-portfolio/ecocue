import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/token_manager.dart';
import 'package:ecohealth/widgets/points_widget.dart';

class MainNavigation extends StatefulWidget {
  final Widget child;
  
  const MainNavigation({Key? key, required this.child}) : super(key: key);

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0; // Start with Dashboard page (index 0) as default
  Map<String, dynamic>? userProfile;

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
    context.go('/daily-log-nav');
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
    // Show overlay only for Dashboard (index 0) which doesn't have AppBar
    // Community (3), Daily Log (1), and Challenges (2) have their own AppBars/headers with points widget
    final showPointsOverlay = _currentIndex == 0;

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: SafeArea(
        child: Stack(
          children: [
            // Main content
            widget.child,
            // Global EcoPoints overlay (top right) - only for screens without AppBar
            if (showPointsOverlay)
              Positioned(
                top: 16,
                right: 20,
                child: const AnimatedEcoPointsWidget(showFloatingPoints: true),
              ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildBottomNavBar() {
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;
    return Container(
      decoration: BoxDecoration(
        color: context.dashboardBackground,
        border: Border(
          top: BorderSide(color: Colors.grey, width: 0.15),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomPadding * 0.4),
        child: SizedBox(
          height: 80,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(Icons.dashboard, 'Dashboard', 0),
              _buildNavItem(Icons.eco, 'Daily Log', 1),
              _buildNavItem(Icons.emoji_events, 'Challenges', 2),
              _buildNavItem(Icons.people, 'Community', 3),
              _buildNavItem(Icons.person, 'Settings', 4),
            ],
          ),
        ),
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