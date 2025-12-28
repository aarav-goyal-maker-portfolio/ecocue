// src/services/notification.service.js

import { admin, db } from "../config/firebase.js";

/**
 * Notification Service for sending FCM push notifications
 * Handles token management and notification sending
 */
class NotificationService {
  /**
   * Send a notification to a specific user by UID
   * @param {string} uid - User ID
   * @param {Object} notification - Notification details
   * @param {string} notification.title - Notification title
   * @param {string} notification.body - Notification body text
   * @param {string} [notification.deepLink] - Deep link path (e.g., "/daily-log")
   * @param {Object} [notification.data] - Additional data payload
   */
  static async sendNotification(uid, { title, body, deepLink, data = {} }) {
    try {
      // Get user's FCM token
      const userDoc = await db.collection("users").doc(uid).get();

      if (!userDoc.exists) {
        console.log(`⚠️ User ${uid} not found, skipping notification`);
        return { success: false, reason: "user_not_found" };
      }

      const userData = userDoc.data();
      const fcmToken = userData.fcmToken;

      // Check if notifications are enabled
      const notificationPrefs = userData.notificationPreferences || {};
      if (notificationPrefs.enabled === false) {
        console.log(`⚠️ Notifications disabled for user ${uid}`);
        return { success: false, reason: "notifications_disabled" };
      }

      if (!fcmToken) {
        console.log(`⚠️ No FCM token for user ${uid}, skipping notification`);
        return { success: false, reason: "no_token" };
      }

      // NOTE: Do not log FCM tokens (sensitive).


      // Build the message payload
      const message = {
        token: fcmToken,
        notification: {
          title,
          body,
        },
        data: {
          ...data,
          deepLink: deepLink || "",
          click_action: "FLUTTER_NOTIFICATION_CLICK",
        },
        android: {
          priority: "high",
          notification: {
            channelId: "ecohealth_notifications",
            icon: "ic_notification",
          },
        },
        apns: {
          payload: {
            aps: {
              badge: 1,
              sound: "default",
            },
          },
        },
      };

      // Send the notification
      const response = await admin.messaging().send(message);
      console.log(`✅ Notification sent to ${uid}: ${title}`);

      return { success: true, messageId: response };
    } catch (error) {
      // Handle invalid token errors
      if (
        error.code === "messaging/invalid-registration-token" ||
        error.code === "messaging/registration-token-not-registered"
      ) {
        console.log(`🗑️ Removing invalid token for user ${uid}`);
        await this.removeUserToken(uid);
        return { success: false, reason: "invalid_token" };
      }

      console.error(`❌ Failed to send notification to ${uid}:`, error.message);
      return { success: false, reason: "send_failed", error: error.message };
    }
  }

  /**
   * Send notifications to multiple users (batch)
   * @param {Array} notifications - Array of { uid, title, body, deepLink, data }
   */
  static async sendBatchNotifications(notifications) {
    const results = [];

    for (const notification of notifications) {
      const result = await this.sendNotification(notification.uid, {
        title: notification.title,
        body: notification.body,
        deepLink: notification.deepLink,
        data: notification.data,
      });
      results.push({ uid: notification.uid, ...result });
    }

    const successful = results.filter((r) => r.success).length;
    console.log(`📬 Batch complete: ${successful}/${notifications.length} sent`);

    return results;
  }

  /**
   * Update or register FCM token for a user
   * @param {string} uid - User ID
   * @param {string} token - FCM registration token
   */
  static async updateUserToken(uid, token) {
    try {
      // NOTE: Do not log FCM tokens (sensitive).

      await db
        .collection("users")
        .doc(uid)
        .set(
          {
            fcmToken: token,
            fcmTokenUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
            lastUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true }
        );
      return { success: true };
    } catch (error) {
      console.error(`❌ Failed to update FCM token for ${uid}:`, error.message);
      return { success: false, error: error.message };
    }
  }

  /**
   * Remove FCM token for a user (on logout or invalid token)
   * @param {string} uid - User ID
   */
  static async removeUserToken(uid) {
    try {
      await db
        .collection("users")
        .doc(uid)
        .set(
          {
            fcmToken: admin.firestore.FieldValue.delete(),
            fcmTokenUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
            lastUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true }
        );
      return { success: true };
    } catch (error) {
      console.error(`❌ Failed to remove FCM token for ${uid}:`, error.message);
      return { success: false, error: error.message };
    }
  }

  /**
   * Update notification preferences for a user
   * @param {string} uid - User ID
   * @param {Object} preferences - Notification preferences
   */
  static async updateNotificationPreferences(uid, preferences) {
    try {
      await db.collection("users").doc(uid).update({
        notificationPreferences: preferences,
      });
      console.log(`⚙️ Notification preferences updated for user ${uid}`);
      return { success: true };
    } catch (error) {
      console.error(`❌ Failed to update preferences for ${uid}:`, error.message);
      return { success: false, error: error.message };
    }
  }

  /**
   * Get notification preferences for a user
   * @param {string} uid - User ID
   */
  static async getNotificationPreferences(uid) {
    try {
      const userDoc = await db.collection("users").doc(uid).get();
      if (!userDoc.exists) {
        return this.getDefaultPreferences();
      }
      return userDoc.data().notificationPreferences || this.getDefaultPreferences();
    } catch (error) {
      console.error(`❌ Failed to get preferences for ${uid}:`, error.message);
      return this.getDefaultPreferences();
    }
  }

  /**
   * Get default notification preferences
   */
  static getDefaultPreferences() {
    return {
      enabled: true,
      dailyLogReminders: true,
      challengeUpdates: true,
      gamificationMilestones: true,
    };
  }

  /**
   * Get notification content by type
   * @param {string} type - Notification type
   * @param {Object} params - Parameters for the notification
   */
  static getNotificationContent(type, params = {}) {
    const templates = {
      // Daily log reminders (escalating)
      daily_log_reminder_1: {
        title: "Time to Log Your Day!",
        body: `You haven't logged in ${params.daysMissed || 2} days. Keep tracking your eco impact!`,
        deepLink: "/daily-log",
      },
      daily_log_reminder_2: {
        title: "We Miss You!",
        body: "Don't lose your progress - log today to stay on track!",
        deepLink: "/daily-log",
      },
      daily_log_reminder_3: {
        title: "Quick Check-in?",
        body: "A quick daily log helps track your carbon footprint journey",
        deepLink: "/daily-log",
      },

      // Gamification
      level_up: {
        title: "Level Up!",
        body: `You've reached Level ${params.level}! Keep up the great work!`,
        deepLink: "/dashboard",
      },
      badge_earned: {
        title: "New Badge Earned!",
        body: `You've earned the '${params.badgeName}' badge!`,
        deepLink: "/dashboard",
      },
      points_milestone: {
        title: "Points Milestone!",
        body: `Congratulations! You've reached ${params.points} eco points!`,
        deepLink: "/dashboard",
      },

      // Challenges
      challenge_joined: {
        title: "Challenge Joined!",
        body: `You've joined '${params.challengeTitle}'. Good luck!`,
        deepLink: "/challenges",
      },
      challenge_completed: {
        title: "Challenge Completed!",
        body: `You completed '${params.challengeTitle}' and earned ${params.points} points!`,
        deepLink: "/challenges",
      },
    };

    return templates[type] || { title: "EcoCue", body: "You have a new notification", deepLink: "/" };
  }

  /**
   * Format badge name for display
   * @param {string} badgeId - Badge identifier
   */
  static formatBadgeName(badgeId) {
    const badgeNames = {
      "7_day_streak": "7-Day Streak",
      "14_day_streak": "14-Day Streak",
      "30_day_streak": "30-Day Streak",
      "100_points": "Century Club",
      "500_points": "Eco Champion",
      "1000_points": "Eco Master",
      "7_day_post_streak": "Community Regular",
      "first_challenge": "Challenge Accepted",
    };
    return badgeNames[badgeId] || badgeId.replace(/_/g, " ").replace(/\b\w/g, (c) => c.toUpperCase());
  }

  /**
   * Send a notification to ALL users (for testing/broadcast)
   * @param {Object} notification - Notification details
   * @param {string} notification.title - Notification title
   * @param {string} notification.body - Notification body text
   * @param {string} [notification.deepLink] - Deep link path
   */
  static async sendToAllUsers({ title, body, deepLink }) {
    console.log(`📢 Broadcasting notification to all users: "${title}"`);

    try {
      // Get all users with FCM tokens
      const usersSnapshot = await db.collection("users").get();

      const results = [];
      let successful = 0;
      let failed = 0;
      let skipped = 0;

      for (const doc of usersSnapshot.docs) {
        const uid = doc.id;
        const userData = doc.data();

        // Skip users without FCM tokens
        if (!userData.fcmToken || userData.fcmToken.length < 50) {
          skipped++;
          results.push({ uid, status: "skipped", reason: "no_token" });
          continue;
        }

        // Skip users with notifications disabled
        const prefs = userData.notificationPreferences || {};
        if (prefs.enabled === false) {
          skipped++;
          results.push({ uid, status: "skipped", reason: "notifications_disabled" });
          continue;
        }

        // Send notification
        const result = await this.sendNotification(uid, {
          title,
          body,
          deepLink,
          data: { type: "broadcast_test" },
        });

        if (result.success) {
          successful++;
          results.push({ uid, status: "sent", messageId: result.messageId });
        } else {
          failed++;
          results.push({ uid, status: "failed", reason: result.reason });
        }
      }

      console.log(`📬 Broadcast complete: ${successful} sent, ${failed} failed, ${skipped} skipped`);

      return {
        totalUsers: usersSnapshot.size,
        successful,
        failed,
        skipped,
        results,
      };
    } catch (error) {
      console.error("❌ Broadcast failed:", error.message);
      throw error;
    }
  }
}

export default NotificationService;
