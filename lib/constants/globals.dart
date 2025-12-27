library globals;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Global navigator key for accessing navigation from anywhere in the app
/// Used by notification service for deep linking
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Global router reference for deep linking from notifications
GoRouter? globalRouter;