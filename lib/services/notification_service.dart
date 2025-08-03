// ignore_for_file: avoid_print

import 'dart:developer';
import 'package:firebase_messaging/firebase_messaging.dart';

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
  
  static Future<void> initialize() async {
    try {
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

    } catch (e) {
      log('Error initializing notifications: $e');
    }
  }

  static Future<void> _getAndLogToken() async {
    try {
      String? token = await _firebaseMessaging.getToken();
      if (token != null) {
        print('🔥FCM Registration Token: $token');
        // TODO: Send this token to your server
      }
    } catch (e) {
      log('Error getting FCM token: $e');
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
      _handleNotificationTap(message.data.toString());
    }
  }

  static void _handleNotificationTap(String? payload) {
    if (payload != null) {
      log('Notification tapped with payload: $payload');
      
      // TODO: Add your navigation logic here
      // Example: Navigate to specific screen based on payload data
      // Example: Get.toNamed('/notification-details', arguments: payload);
    }
  }

  // Get current FCM token
  static Future<String?> getToken() async {
    try {
      return await _firebaseMessaging.getToken();
    } catch (e) {
      print('🔥Error getting token: $e');
      return null;
    }
  }

  // Subscribe to topic
  static Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      log('🔥Successfully subscribed to topic: $topic');
    } catch (e) {
      log('🔥Error subscribing to topic $topic: $e');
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