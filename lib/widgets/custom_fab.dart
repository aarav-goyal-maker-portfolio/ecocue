import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Dashboard FAB: the fastest path into today's log. (This used to open
/// About Us — the main screen's primary action now matches the app's
/// primary loop.)
class LogTodayFab extends StatelessWidget {
  const LogTodayFab({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () {
        context.push('/daily-log');
      },
      tooltip: 'Log today\'s activities',
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      icon: const Icon(Icons.edit_calendar_rounded),
      label: const Text('Log today'),
    );
  }
}
