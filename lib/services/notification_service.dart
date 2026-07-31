// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:developer';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:ecohealth/constants/globals.dart';
import 'package:ecohealth/services/api_service.dart';
import 'package:flutter/foundation.dart';

/// Debug-only logger: these traces used to be raw print() calls that
/// shipped OAuth/FCM tokens and full response bodies into release logs.
void _log(Object? message) {
  if (kDebugMode) {
    debugPrint('$message');
  }
}

// Top-level function to handle background messages
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // If you're going to use other Firebase services in the background, such as Firestore,
  // make sure you call `initializeApp` before using other Firebase services.
  // await Firebase.initializeApp();

  log('Handling a background message: ${message.messageId}');
  log('Message data: ${message.data}');
  log('Message notification: ${message.notification?.title}');
}

class NotificationService {
  static FirebaseMessaging get _firebaseMessaging => FirebaseMessaging.instance;
  static String? _lastRegisteredToken;

  static bool _handlersInitialized = false;

  static bool get _isApplePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static bool _isAuthorized(NotificationSettings settings) {
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  /// Returns true if the OS-level notification permission is granted
  /// (including iOS provisional authorization).
  static Future<bool> isPermissionGranted() async {
    try {
      final settings = await _firebaseMessaging.getNotificationSettings();
      return _isAuthorized(settings);
    } catch (e) {
      log('Error checking notification permission: $e');
      return false;
    }
  }

  /// Initialize Firebase only (no notification setup).
  /// Call this during app startup. Does NOT trigger permission dialog.
  static Future<void> initialize() async {
    // Firebase is initialized in AppStartup, nothing else needed here
    // All notification handlers will be set up after permission is granted
    log('NotificationService.initialize() called - Firebase ready');
  }

  /// Set up notification handlers. Only call after permission is granted.
  static Future<void> _setupHandlers() async {
    if (_handlersInitialized) return;
    _handlersInitialized = true;

    try {
      // Set foreground notification presentation options (iOS)
      await _firebaseMessaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // Set up background message handler
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      // Handle foreground messages (just log them, no local notification)
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Handle notification opened app from background/terminated
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

      // Handle notification opened app from terminated state.
      // Bounded: this call had a race on scene-based iOS (fixed in
      // firebase_messaging 16.4.0) — it must never hang callers, and right
      // after a permission grant there is no initial message anyway.
      RemoteMessage? initialMessage;
      try {
        initialMessage = await _firebaseMessaging
            .getInitialMessage()
            .timeout(const Duration(seconds: 5));
      } on TimeoutException {
        initialMessage = null;
      }
      if (initialMessage != null) {
        log('App opened from terminated state via notification');
        _handleMessageOpenedApp(initialMessage);
      }

      // Listen for token refresh
      _firebaseMessaging.onTokenRefresh.listen(_onTokenRefresh);

      log('Notification handlers initialized');
    } catch (e) {
      log('Error setting up notification handlers: $e');
    }
  }

  /// Initialize handlers for returning users who already granted permission.
  /// Call this after confirming permission was already granted.
  static Future<void> initializeForReturningUser() async {
    try {
      final settings = await _firebaseMessaging.getNotificationSettings();
      if (_isAuthorized(settings)) {
        await _setupHandlers();
        await _getAndLogToken();
      }
    } catch (e) {
      log('Error initializing for returning user: $e');
    }
  }

  /// Request notification permission from the user.
  /// Call this from a dedicated permission screen for better UX.
  /// Returns true if permission was granted.
  static Future<bool> requestPermission() async {
    try {
      // Backstop timeout: scene-era plugin bugs have dropped this method
      // channel result, leaving the future hanging forever. Generous because
      // the future legitimately stays open while the user reads the iOS
      // prompt; on timeout, ask the OS for the outcome directly — the user
      // may have answered even if the original result got lost.
      NotificationSettings settings = await _firebaseMessaging
          .requestPermission(
            alert: true,
            announcement: false,
            badge: true,
            carPlay: false,
            criticalAlert: false,
            provisional: false,
            sound: true,
          )
          .timeout(
            const Duration(seconds: 60),
            onTimeout: () => _firebaseMessaging
                .getNotificationSettings()
                .timeout(const Duration(seconds: 5)),
          );

      log('User granted permission: ${settings.authorizationStatus}');

      if (_isAuthorized(settings)) {
        log('User granted permission');
        await _setupHandlers();
        await _getAndLogToken();
        return true;
      } else {
        log('User declined or has not accepted permission');
        return false;
      }
    } catch (e) {
      log('Error requesting notification permission: $e');
      return false;
    }
  }

  /// Check if notification permission has already been determined (granted or denied).
  /// Returns true if permission was already requested before.
  static Future<bool> hasPermissionBeenRequested() async {
    try {
      final settings = await _firebaseMessaging.getNotificationSettings();
      return settings.authorizationStatus != AuthorizationStatus.notDetermined;
    } catch (e) {
      log('Error checking notification permission status: $e');
      return false;
    }
  }

  static Future<void> _getAndLogToken() async {
    try {
      String? token = await getToken();
      if (token != null) {
        _log('FCM Registration Token: $token');
        // Token will be registered when user is authenticated
      }
    } catch (e) {
      log('Error getting FCM token: $e');
    }
  }

  /// Called when FCM token is refreshed
  static void _onTokenRefresh(String newToken) {
    log('FCM token refreshed: $newToken');
    unawaited(_registerTokenWithBackend(newToken));
  }

  /// Register FCM token with the backend
  /// Call this after user authentication
  static Future<void> registerTokenWithBackend() async {
    try {
      if (_isApplePlatform) {
        final settings = await _firebaseMessaging.getNotificationSettings();
        if (!_isAuthorized(settings)) return;
      }

      String? token;
      try {
        token = await getToken();
      } catch (_) {
        token = null;
      }
      if (token != null && token.isNotEmpty) {
        await _registerTokenWithBackend(token);
      }
    } catch (e) {
      log('Error registering FCM token with backend: $e');
    }
  }

  static Future<void> _registerTokenWithBackend(String token) async {
    try {
      if (_lastRegisteredToken == token) {
        return;
      }

      final success = await ApiService.registerFcmToken(token);
      if (success) {
        _lastRegisteredToken = token;
        log('FCM token registered with backend successfully');
      } else {
        log('Failed to register FCM token with backend');
      }
    } catch (e) {
      log('Error registering FCM token: $e');
    }
  }

  /// Remove FCM token from backend (call on logout)
  static Future<void> unregisterToken() async {
    try {
      await ApiService.removeFcmToken();
      _lastRegisteredToken = null;
      log('FCM token unregistered from backend');
    } catch (e) {
      log('Error unregistering FCM token: $e');
    }
  }

  static Future<void> _handleForegroundMessage(RemoteMessage message) async {
    log('Got a message whilst in the foreground!');
    log('Message data: ${message.data}');

    if (message.notification != null) {
      log('Message also contained a notification: ${message.notification}');
      // Note: No notification will be shown when app is in foreground
      // Only background/terminated notifications will show automatically
    }
  }

  static void _handleMessageOpenedApp(RemoteMessage message) {
    log('A new onMessageOpenedApp event was published!');
    log('Message data: ${message.data}');

    // Handle navigation based on message data
    if (message.data.isNotEmpty) {
      _handleNotificationTap(message.data);
    }
  }

  /// Handle notification tap with deep linking
  static void _handleNotificationTap(Map<String, dynamic> data) {
    log('Notification tapped with data: $data');

    final deepLink = data['deepLink'] as String?;
    if (deepLink != null && deepLink.isNotEmpty) {
      log('Deep linking to: $deepLink');

      // Use global router for navigation
      if (globalRouter != null) {
        // Small delay to ensure app is fully loaded
        Future.delayed(const Duration(milliseconds: 500), () {
          try {
            globalRouter!.go(deepLink);
            log('Successfully navigated to: $deepLink');
          } catch (e) {
            log('Navigation error: $e');
          }
        });
      } else {
        log('Global router not available for deep linking');
      }
    }
  }

  // Get current FCM token
  static Future<String?> getToken() async {
    try {
      if (_isApplePlatform) {
        final settings = await _firebaseMessaging.getNotificationSettings();
        if (!_isAuthorized(settings)) return null;
        // On iOS getToken() waits indefinitely for the APNS token, which can
        // hang callers (and any spinner tied to them) forever. Wait for it
        // ourselves, bounded; onTokenRefresh registers the token later if it
        // shows up after we gave up.
        String? apnsToken = await _firebaseMessaging.getAPNSToken();
        for (var i = 0; apnsToken == null && i < 16; i++) {
          await Future.delayed(const Duration(milliseconds: 500));
          apnsToken = await _firebaseMessaging.getAPNSToken();
        }
        if (apnsToken == null) {
          log('APNS token unavailable — skipping FCM token fetch');
          return null;
        }
      }
      return await _firebaseMessaging
          .getToken()
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      _log('Error getting token: $e');
      return null;
    }
  }

  // Subscribe to topic
  static Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      log('Successfully subscribed to topic: $topic');
    } catch (e) {
      log('Error subscribing to topic $topic: $e');
    }
  }

  // Unsubscribe from topic
  static Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      log('Successfully unsubscribed from topic: $topic');
    } catch (e) {
      log('Error unsubscribing from topic $topic: $e');
    }
  }

  // Delete FCM token
  static Future<void> deleteToken() async {
    try {
      await _firebaseMessaging.deleteToken();
      log('FCM token deleted successfully');
    } catch (e) {
      log('Error deleting FCM token: $e');
    }
  }

  // Check if notifications are enabled
  static Future<bool> areNotificationsEnabled() async {
    return isPermissionGranted();
  }
}
