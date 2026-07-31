import 'package:ecohealth/constants/semantic_colors.dart';
import 'package:flutter/material.dart';

/// The one way to show a snackbar (D6). Replaces the per-screen ad-hoc
/// ScaffoldMessenger calls so feedback looks and behaves identically
/// everywhere: floating, rounded, iconed, auto-dismissing the previous one.
class AppSnackBar {
  AppSnackBar._();

  static void success(BuildContext context, String message,
      {Duration? duration, SnackBarAction? action}) {
    final eco = context.eco;
    _show(
      context,
      message,
      icon: Icons.check_circle_rounded,
      background: eco.accent,
      foreground: eco.onAccent,
      duration: duration ?? const Duration(seconds: 3),
      action: action,
    );
  }

  static void error(BuildContext context, String message,
      {Duration? duration, SnackBarAction? action}) {
    _show(
      context,
      message,
      icon: Icons.error_outline_rounded,
      background: context.eco.error,
      foreground: Colors.white,
      duration: duration ?? const Duration(seconds: 4),
      action: action,
    );
  }

  static void info(BuildContext context, String message,
      {Duration? duration, SnackBarAction? action}) {
    _show(
      context,
      message,
      icon: Icons.info_outline_rounded,
      background: null, // themed default (dark green-grey)
      foreground: Colors.white,
      duration: duration ?? const Duration(seconds: 3),
      action: action,
    );
  }

  static void _show(
    BuildContext context,
    String message, {
    required IconData icon,
    required Color? background,
    required Color foreground,
    required Duration duration,
    SnackBarAction? action,
  }) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: background,
          duration: duration,
          action: action,
          content: Row(
            children: [
              Icon(icon, color: foreground, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
