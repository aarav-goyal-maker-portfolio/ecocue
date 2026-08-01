import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/widgets/common/eco_nav_bar.dart';

/// Tab shell around the StatefulShellRoute branches. The shell's Scaffold
/// also serves ChallengesScreen (which has no Scaffold of its own).
class MainNavigation extends StatelessWidget {
  final StatefulNavigationShell shell;

  const MainNavigation({super.key, required this.shell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.eco.background,
      body: SafeArea(child: shell),
      bottomNavigationBar: EcoNavBar(
        selectedIndex: shell.currentIndex,
        onTabSelected: (index) {
          if (index < 4) {
            // Re-tapping the active tab pops that branch to its root — the
            // platform convention.
            shell.goBranch(
              index,
              initialLocation: index == shell.currentIndex,
            );
          } else {
            // Settings is an action, not a tab: it pushes over the shell
            // and never renders as selected.
            context.push('/settings');
          }
        },
      ),
    );
  }
}
