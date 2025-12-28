import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import '../services/notification_service.dart';

class AppStartup {
  static Future<void>? _initFuture;

  static Future<void> ensureInitialized() {
    return _initFuture ??= _initialize();
  }

  static Future<void> _initialize() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await NotificationService.initialize();
  }
}
