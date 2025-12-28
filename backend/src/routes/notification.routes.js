// src/routes/notification.routes.js

import express from "express";
import { verifyToken } from "../middlewares/auth.middleware.js";
import {
  registerFcmToken,
  removeFcmToken,
  updateNotificationPreferences,
  getNotificationPreferences,
  sendTestNotification,
  sendTestToAllUsers,
} from "../controllers/notification.controller.js";

const router = express.Router();

/**
 * @swagger
 * tags:
 *   name: Notifications
 *   description: Push notification management endpoints
 */

/**
 * @swagger
 * /api/notifications/token:
 *   post:
 *     summary: Register or update FCM token
 *     tags: [Notifications]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - token
 *             properties:
 *               token:
 *                 type: string
 *                 description: FCM registration token
 *     responses:
 *       200:
 *         description: Token registered successfully
 *       400:
 *         description: Token is required
 *       401:
 *         description: Unauthorized
 */
router.post("/token", verifyToken, registerFcmToken);

/**
 * @swagger
 * /api/notifications/token:
 *   delete:
 *     summary: Remove FCM token (on logout)
 *     tags: [Notifications]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Token removed successfully
 *       401:
 *         description: Unauthorized
 */
router.delete("/token", verifyToken, removeFcmToken);

/**
 * @swagger
 * /api/notifications/preferences:
 *   get:
 *     summary: Get notification preferences
 *     tags: [Notifications]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Preferences retrieved successfully
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 preferences:
 *                   type: object
 *                   properties:
 *                     enabled:
 *                       type: boolean
 *                     dailyLogReminders:
 *                       type: boolean
 *                     challengeUpdates:
 *                       type: boolean
 *                     gamificationMilestones:
 *                       type: boolean
 *       401:
 *         description: Unauthorized
 */
router.get("/preferences", verifyToken, getNotificationPreferences);

/**
 * @swagger
 * /api/notifications/preferences:
 *   put:
 *     summary: Update notification preferences
 *     tags: [Notifications]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - preferences
 *             properties:
 *               preferences:
 *                 type: object
 *                 properties:
 *                   enabled:
 *                     type: boolean
 *                   dailyLogReminders:
 *                     type: boolean
 *                   challengeUpdates:
 *                     type: boolean
 *                   gamificationMilestones:
 *                     type: boolean
 *     responses:
 *       200:
 *         description: Preferences updated successfully
 *       400:
 *         description: Invalid preferences format
 *       401:
 *         description: Unauthorized
 */
router.put("/preferences", verifyToken, updateNotificationPreferences);

/**
 * @swagger
 * /api/notifications/test:
 *   post:
 *     summary: Send a test notification (for debugging)
 *     tags: [Notifications]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Test notification sent
 *       400:
 *         description: Failed to send notification
 *       401:
 *         description: Unauthorized
 */
router.post("/test", verifyToken, sendTestNotification);

/**
 * @swagger
 * /api/notifications/test-all:
 *   post:
 *     summary: Send a test notification to ALL users (dev/testing only)
 *     tags: [Notifications]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               title:
 *                 type: string
 *                 description: Custom notification title (optional)
 *               body:
 *                 type: string
 *                 description: Custom notification body (optional)
 *               deepLink:
 *                 type: string
 *                 description: Deep link path (optional)
 *     responses:
 *       200:
 *         description: Broadcast complete with summary
 *       401:
 *         description: Unauthorized
 */
router.post("/test-all", verifyToken, sendTestToAllUsers);

// DEV ONLY: Broadcast without auth (remove in production!)
router.post("/dev-broadcast", sendTestToAllUsers);

export default router;
