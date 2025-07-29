import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:ecohealth/core/theme/app_theme.dart';

class MainNavigation extends StatefulWidget {
  final Widget child;
  
  const MainNavigation({Key? key, required this.child}) : super(key: key);

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0; // Start with Dashboard page (index 0) as default

  void _onNavTap(int index) {
    setState(() {
      _currentIndex = index;
    });

    switch (index) {
      case 0:
        context.go('/dashboard');
        break;
      case 1:
        context.go('/track');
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

  // Update current index based on current route
  void _updateCurrentIndex(String route) {
    switch (route) {
      case '/dashboard':
        _currentIndex = 0;
        break;
      case '/track':
        _currentIndex = 1;
        break;
      case '/challenges':
        _currentIndex = 2;
        break;
      case '/community':
        _currentIndex = 3;
        break;
      case '/settings':
        _currentIndex = 4;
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
          _buildNavItem(Icons.eco, 'Track', 1),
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
      child: GestureDetector(
        onTap: () => _onNavTap(index),
        child: Container(
          height: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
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