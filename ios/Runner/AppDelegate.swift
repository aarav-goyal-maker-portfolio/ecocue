import UIKit
import Flutter
import Firebase
import FirebaseMessaging
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  @objc private func clearAppIconBadge() {
    UIApplication.shared.applicationIconBadgeNumber = 0
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    
    // Configure Firebase
    FirebaseApp.configure()

    // With FirebaseAppDelegateProxyEnabled=false nothing auto-registers with
    // APNs, and FCM's getToken() waits forever for an APNS token that never
    // arrives. Registering here is safe pre-permission (no user prompt) and
    // makes the token available the moment permission is granted.
    application.registerForRemoteNotifications()

    // Configure UNUserNotificationCenter delegate.
    // Notification permission is requested from Flutter (NotificationService.requestPermission)
    // so the iOS system prompt appears on the dedicated permission page.
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self
    }

    // Ensure any previously-set badge (e.g., from older push payloads) is cleared
    // when the app launches or returns to foreground.
    application.applicationIconBadgeNumber = 0
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(clearAppIconBadge),
      name: UIApplication.willEnterForegroundNotification,
      object: nil
    )
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(clearAppIconBadge),
      name: UIApplication.didBecomeActiveNotification,
      object: nil
    )

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // UIScene creates Flutter's engine after application launch. Register plugins
  // against that engine instead of the legacy UIApplicationDelegate registry.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
  
  // Handle notification when app is in foreground
  @available(iOS 10, *)
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    let userInfo = notification.request.content.userInfo
    
    // Print message ID if it exists
    if let messageID = userInfo["gcm.message_id"] {
      print("Message ID: \(messageID)")
    }
    
    // Print full message
    print(userInfo)
    
    // Show notification even when app is in foreground
    if #available(iOS 14.0, *) {
      completionHandler([[.banner, .badge, .sound]])
    } else {
      completionHandler([[.alert, .badge, .sound]])
    }
  }
  
  // Handle notification tap
  @available(iOS 10, *)
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let userInfo = response.notification.request.content.userInfo
    
    // Print message ID if it exists
    if let messageID = userInfo["gcm.message_id"] {
      print("Message ID: \(messageID)")
    }
    
    // Print full message
    print(userInfo)
    
    completionHandler()
  }
  
  // Handle APNs registration
  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)

    // With swizzling disabled you must set the APNs token here
    Messaging.messaging().apnsToken = deviceToken
  }

  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
    print("Failed to register for remote notifications: \(error)")
  }
}
