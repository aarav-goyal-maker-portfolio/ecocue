// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:developer';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:ecohealth/constants/globals.dart';
import 'package:ecohealth/services/api_service.dart';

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
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  static String? _lastRegisteredToken;

  static Future<void> initialize() async {
    try {
      // Set foreground notification presentation options (iOS)
      await _firebaseMessaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // Request permission (iOS only, Android 13+ will show system dialog)
      NotificationSettings settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      log('User granted permission: ${settings.authorizationStatus}');

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        log('User granted permission');
      } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
        log('User granted provisional permission');
      } else {
        log('User declined or has not accepted permission');
        return;
      }

      // Get the token
      await _getAndLogToken();

      // Set up background message handler
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // Handle foreground messages (just log them, no local notification)
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Handle notification opened app from background/terminated
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

      // Handle notification opened app from terminated state
      RemoteMessage? initialMessage = await _firebaseMessaging.getInitialMessage();
      if (initialMessage != null) {
        log('App opened from terminated state via notification');
        _handleMessageOpenedApp(initialMessage);
      }

      // Listen for token refresh
      _firebaseMessaging.onTokenRefresh.listen(_onTokenRefresh);

    } catch (e) {
      log('Error initializing notifications: $e');
    }
  }

  static Future<void> _getAndLogToken() async {
    try {
      String? token = await _firebaseMessaging.getToken();
      if (token != null) {
        print('FCM Registration Token: $token');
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
      // On iOS, the FCM token can be null briefly until APNs registration completes.
      String? token;
      for (int attempt = 0; attempt < 3; attempt++) {
        token = await _firebaseMessaging.getToken();
        if (token != null && token.isNotEmpty) break;
        await Future.delayed(const Duration(seconds: 2));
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
      return await _firebaseMessaging.getToken();
    } catch (e) {
      print('Error getting token: $e');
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
    try {
      NotificationSettings settings = await _firebaseMessaging.getNotificationSettings();
      return settings.authorizationStatus == AuthorizationStatus.authorized;
    } catch (e) {
      log('Error checking notification settings: $e');
      return false;
    }
  }
}
