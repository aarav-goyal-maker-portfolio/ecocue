// src/controllers/notification.controller.js

import NotificationService from "../services/notification.service.js";

/**
 * Register or update FCM token for the authenticated user
 * POST /api/notifications/token
 */
export const registerFcmToken = async (req, res) => {
  try {
    const { uid } = req.user;
    const token = req.body?.token || req.body?.fcmToken;

    if (!token) {
      return res.status(400).json({ message: "FCM token is required" });
    }

    const result = await NotificationService.updateUserToken(uid, token);

    if (result.success) {
      return res.status(200).json({ message: "FCM token registered successfully" });
    } else {
      return res.status(500).json({ message: "Failed to register token", error: result.error });
    }
  } catch (error) {
    console.error("registerFcmToken error:", error);
    return res.status(500).json({ message: "Internal server error" });
  }
};

/**
 * Remove FCM token for the authenticated user (on logout)
 * DELETE /api/notifications/token
 */
export const removeFcmToken = async (req, res) => {
  try {
    const { uid } = req.user;

    const result = await NotificationService.removeUserToken(uid);

    if (result.success) {
      return res.status(200).json({ message: "FCM token removed successfully" });
    } else {
      return res.status(500).json({ message: "Failed to remove token", error: result.error });
    }
  } catch (error) {
    console.error("removeFcmToken error:", error);
    return res.status(500).json({ message: "Internal server error" });
  }
};

/**
 * Update notification preferences for the authenticated user
 * PUT /api/notifications/preferences
 */
export const updateNotificationPreferences = async (req, res) => {
  try {
    const { uid } = req.user;
    const { preferences } = req.body;

    if (!preferences || typeof preferences !== "object") {
      return res.status(400).json({ message: "Preferences object is required" });
    }

    // Validate preference keys
    const validKeys = ["enabled", "dailyLogReminders", "challengeUpdates", "gamificationMilestones"];
    const sanitizedPreferences = {};

    for (const key of validKeys) {
      if (typeof preferences[key] === "boolean") {
        sanitizedPreferences[key] = preferences[key];
      }
    }

    // Get existing preferences and merge
    const existingPrefs = await NotificationService.getNotificationPreferences(uid);
    const mergedPreferences = { ...existingPrefs, ...sanitizedPreferences };

    const result = await NotificationService.updateNotificationPreferences(uid, mergedPreferences);

    if (result.success) {
      return res.status(200).json({
        message: "Preferences updated successfully",
        preferences: mergedPreferences,
      });
    } else {
      return res.status(500).json({ message: "Failed to update preferences", error: result.error });
    }
  } catch (error) {
    console.error("updateNotificationPreferences error:", error);
    return res.status(500).json({ message: "Internal server error" });
  }
};

/**
 * Get notification preferences for the authenticated user
 * GET /api/notifications/preferences
 */
export const getNotificationPreferences = async (req, res) => {
  try {
    const { uid } = req.user;

    const preferences = await NotificationService.getNotificationPreferences(uid);

    return res.status(200).json({ preferences });
  } catch (error) {
    console.error("getNotificationPreferences error:", error);
    return res.status(500).json({ message: "Internal server error" });
  }
};

/**
 * Send a test notification to the authenticated user (for debugging)
 * POST /api/notifications/test
 */
export const sendTestNotification = async (req, res) => {
  try {
    const { uid } = req.user;

    const result = await NotificationService.sendNotification(uid, {
      title: "Test Notification",
      body: "This is a test notification from EcoCue!",
      deepLink: "/dashboard",
    });

    if (result.success) {
      return res.status(200).json({ message: "Test notification sent", messageId: result.messageId });
    } else {
      return res.status(400).json({
        message: "Failed to send notification",
        reason: result.reason,
        error: result.error || null
      });
    }
  } catch (error) {
    console.error("sendTestNotification error:", error);
    return res.status(500).json({ message: "Internal server error" });
  }
};

/**
 * Send a test notification to ALL users (for dev/testing only)
 * POST /api/notifications/test-all
 */
export const sendTestToAllUsers = async (req, res) => {
  try {
    const { title, body, deepLink } = req.body;

    const result = await NotificationService.sendToAllUsers({
      title: title || "Test Broadcast",
      body: body || "This is a test notification sent to all users!",
      deepLink: deepLink || "/dashboard",
    });

    return res.status(200).json({
      message: "Broadcast complete",
      summary: {
        totalUsers: result.totalUsers,
        successful: result.successful,
        failed: result.failed,
        skipped: result.skipped,
      },
      details: result.results,
    });
  } catch (error) {
    console.error("sendTestToAllUsers error:", error);
    return res.status(500).json({ message: "Internal server error", error: error.message });
  }
};
