import cron from "node-cron";
import AITipsService from "./aiTips.service.js";
import { checkBrokenStreaks } from "../controllers/gamification.controller.js";
import NotificationService from "./notification.service.js";
import { db } from "../config/firebase.js";

/**
 * Scheduler Service for Automated AI Tips Generation
 * Automatically generates 25 new tips daily at 12:00 AM
 */
class SchedulerService {
  constructor() {
    this.jobs = [];
    this.isInitialized = false;
  }

  /**
   * Start all scheduled jobs
   */
  startScheduledJobs() {
    if (this.isInitialized) {
      console.log("⚠️  Scheduler already initialized, skipping...");
      return;
    }

    console.log("🕐 Starting scheduled jobs...");

    // Daily tips generation at 12:00 AM (midnight)
    const dailyTipsJob = cron.schedule(
      "0 0 * * *",
      async () => {
        await this.runDailyTipsGeneration();
      },
      {
        scheduled: true,
        timezone: "Asia/Kolkata", // Set your timezone
      }
    );

    // Weekly cleanup job (runs every Sunday at 2:00 AM)
    const weeklyCleanupJob = cron.schedule(
      "0 2 * * 0",
      async () => {
        await this.runWeeklyCleanup();
      },
      {
        scheduled: true,
        timezone: "Asia/Kolkata",
      }
    );

    // Health check job (runs every 6 hours)
    const healthCheckJob = cron.schedule(
      "0 */6 * * *",
      async () => {
        await this.runHealthCheck();
      },
      {
        scheduled: true,
        timezone: "Asia/Kolkata",
      }
    );

    // Streak penalty check job (runs daily at 12:05 AM)
    const streakCheckJob = cron.schedule(
      "5 0 * * *",
      async () => {
        await this.runStreakPenaltyCheck();
      },
      {
        scheduled: true,
        timezone: "Asia/Kolkata",
      }
    );

    // Daily log reminder job (runs at 7:00 PM daily)
    const dailyLogReminderJob = cron.schedule(
      "0 19 * * *",
      async () => {
        await this.runDailyLogReminders();
      },
      {
        scheduled: true,
        timezone: "Asia/Kolkata",
      }
    );

    // TEST: One-time test notification at 10:35 PM Dubai time
    const testNotificationJob = cron.schedule(
      "35 22 * * *",
      async () => {
        await this.sendTestNotificationToAllUsers();
      },
      {
        scheduled: true,
        timezone: "Asia/Dubai",
      }
    );

    this.jobs.push(
      {
        name: "Daily Tips Generation",
        job: dailyTipsJob,
        schedule: "12:00 AM daily",
        isActive: true,
      },
      {
        name: "Weekly Cleanup",
        job: weeklyCleanupJob,
        schedule: "2:00 AM every Sunday",
        isActive: true,
      },
      {
        name: "Health Check",
        job: healthCheckJob,
        schedule: "Every 6 hours",
        isActive: true,
      },
      {
        name: "Streak Penalty Check",
        job: streakCheckJob,
        schedule: "12:05 AM daily",
        isActive: true,
      },
      {
        name: "Daily Log Reminders",
        job: dailyLogReminderJob,
        schedule: "7:00 PM daily",
        isActive: true,
      },
      {
        name: "TEST Notification",
        job: testNotificationJob,
        schedule: "10:35 PM Dubai time",
        isActive: true,
      }
    );

    this.isInitialized = true;

    console.log("✅ Scheduled jobs started:");
    this.jobs.forEach(({ name, schedule }) => {
      console.log(`   📅 ${name}: ${schedule}`);
    });

    // Run initial tip generation if no tips exist for today
    this.runInitialSetup();
  }

  /**
   * Daily tips generation job
   */
  async runDailyTipsGeneration() {
    const startTime = new Date();
    console.log(
      `🌙 [${startTime.toISOString()}] Running automatic daily tips generation...`
    );

    try {
      const result = await AITipsService.generateAndStoreDailyTips();

      if (result.success) {
        console.log(`✅ Daily tips generated successfully: ${result.message}`);
        if (result.tipsCount) {
          console.log(
            `   📊 Generated ${result.tipsCount} tips for ${
              new Date().toISOString().split("T")[0]
            }`
          );
        }
      } else {
        console.error(`❌ Daily tips generation failed: ${result.message}`);
      }

      // Also run cleanup of old user tips
      try {
        const cleanupResult = await AITipsService.cleanupOldUserTips();
        if (cleanupResult.success && cleanupResult.deletedCount > 0) {
          console.log(
            `🧹 Cleaned up ${cleanupResult.deletedCount} old user tips`
          );
        }
      } catch (cleanupError) {
        console.error(
          "⚠️  Cleanup failed during daily generation:",
          cleanupError.message
        );
      }

      const duration = Math.round((new Date() - startTime) / 1000);
      console.log(`⏱️  Daily generation completed in ${duration} seconds\n`);
    } catch (error) {
      console.error("💥 Critical error in daily tips generation:", error);

      // Could add notification/alerting here for production
      // await this.sendAlert('Daily Tips Generation Failed', error.message);
    }
  }

  /**
   * Streak penalty check job - applies penalties for broken daily log streaks
   */
  async runStreakPenaltyCheck() {
    const startTime = new Date();
    console.log(
      `⚡ [${startTime.toISOString()}] Running streak penalty check...`
    );

    try {
      const result = await checkBrokenStreaks();

      if (result.success) {
        console.log(`✅ Streak check completed: ${result.penalizedCount} users penalized`);
      } else {
        console.error(`❌ Streak check failed`);
      }

      const duration = Math.round((new Date() - startTime) / 1000);
      console.log(`⏱️  Streak check completed in ${duration} seconds\n`);
    } catch (error) {
      console.error("💥 Critical error in streak penalty check:", error);
    }
  }

  /**
   * Daily log reminder job - sends smart escalating reminders
   * Runs at 7:00 PM daily
   */
  async runDailyLogReminders() {
    const startTime = new Date();
    console.log(
      `📬 [${startTime.toISOString()}] Running daily log reminder check...`
    );

    try {
      const today = new Date();
      const todayStr = today.toISOString().split("T")[0];

      // Get all users with gamification data to check lastDailyLogDate
      const gamificationSnapshot = await db.collectionGroup("gamification").get();

      let remindersSent = 0;
      let usersChecked = 0;

      for (const doc of gamificationSnapshot.docs) {
        // Only process the "data" documents
        if (doc.id !== "data") continue;

        usersChecked++;
        const data = doc.data();
        const lastDailyLogDate = data.lastDailyLogDate;

        // Skip if no log history (new user)
        if (!lastDailyLogDate) continue;

        // Calculate days since last log
        const lastLogDate = new Date(lastDailyLogDate + "T00:00:00");
        const daysSinceLog = Math.floor(
          (today - lastLogDate) / (1000 * 60 * 60 * 24)
        );

        // Skip if logged recently (within 2 days)
        if (daysSinceLog < 2) continue;

        // Get the user ID from the document path
        const uid = doc.ref.parent.parent.id;

        // Get user document to check notification preferences
        const userDoc = await db.collection("users").doc(uid).get();
        if (!userDoc.exists) continue;

        const userData = userDoc.data();
        const prefs = userData.notificationPreferences || {};

        // Skip if notifications disabled or daily log reminders disabled
        if (prefs.enabled === false || prefs.dailyLogReminders === false) continue;

        // Skip if no FCM token
        if (!userData.fcmToken) continue;

        // Get reminder tracking info
        const remindersSentCount = userData.remindersSentCount || 0;
        const lastReminderSent = userData.lastReminderSent?.toDate
          ? userData.lastReminderSent.toDate()
          : null;

        // Smart escalating logic:
        // - 1st reminder: 2+ days missed
        // - 2nd reminder: 4+ days missed (after 1st reminder sent)
        // - 3rd+ reminders: every 7 days max
        let shouldSendReminder = false;
        let reminderType = "daily_log_reminder_1";

        if (remindersSentCount === 0 && daysSinceLog >= 2) {
          // First reminder after 2 days
          shouldSendReminder = true;
          reminderType = "daily_log_reminder_1";
        } else if (remindersSentCount === 1 && daysSinceLog >= 4) {
          // Second reminder after 4 days
          // Check if at least 2 days since last reminder
          if (!lastReminderSent || (today - lastReminderSent) >= 2 * 24 * 60 * 60 * 1000) {
            shouldSendReminder = true;
            reminderType = "daily_log_reminder_2";
          }
        } else if (remindersSentCount >= 2 && daysSinceLog >= 7) {
          // Subsequent reminders every 7 days max
          if (!lastReminderSent || (today - lastReminderSent) >= 7 * 24 * 60 * 60 * 1000) {
            shouldSendReminder = true;
            reminderType = "daily_log_reminder_3";
          }
        }

        if (shouldSendReminder) {
          // Get notification content
          const content = NotificationService.getNotificationContent(reminderType, {
            daysMissed: daysSinceLog,
          });

          // Send the notification
          const result = await NotificationService.sendNotification(uid, {
            title: content.title,
            body: content.body,
            deepLink: content.deepLink,
            data: { type: "daily_log_reminder" },
          });

          if (result.success) {
            // Update reminder tracking
            await db.collection("users").doc(uid).update({
              remindersSentCount: remindersSentCount + 1,
              lastReminderSent: new Date(),
            });

            remindersSent++;
            console.log(
              `  📤 Sent reminder to user (${daysSinceLog} days inactive, reminder #${remindersSentCount + 1})`
            );
          }
        }
      }

      const duration = Math.round((new Date() - startTime) / 1000);
      console.log(
        `✅ Daily log reminders complete: ${remindersSent} reminders sent to ${usersChecked} users checked in ${duration}s\n`
      );

      return { success: true, remindersSent, usersChecked };
    } catch (error) {
      console.error("💥 Critical error in daily log reminders:", error);
      return { success: false, error: error.message };
    }
  }

  /**
   * TEST: Send test notification to all users with FCM tokens
   * REMOVE THIS AFTER TESTING
   */
  async sendTestNotificationToAllUsers() {
    console.log(`🧪 [${new Date().toISOString()}] SENDING TEST NOTIFICATION TO ALL USERS...`);

    try {
      // Get all users with FCM tokens
      const usersSnapshot = await db.collection("users").get();
      let sent = 0;

      for (const doc of usersSnapshot.docs) {
        const userData = doc.data();
        if (userData.fcmToken && userData.fcmToken.length > 50) {
          const result = await NotificationService.sendNotification(doc.id, {
            title: "🎉 TEST NOTIFICATION",
            body: "If you see this, notifications are working! 10:33 PM Dubai time.",
            deepLink: "/dashboard",
            data: { type: "test" },
          });

          if (result.success) {
            sent++;
            console.log(`  ✅ Sent to user ${doc.id}`);
          } else {
            console.log(`  ❌ Failed for user ${doc.id}: ${result.reason}`);
          }
        }
      }

      console.log(`🧪 TEST COMPLETE: Sent ${sent} notifications`);
    } catch (error) {
      console.error("💥 Test notification error:", error);
    }
  }

  /**
   * Weekly cleanup job
   */
  async runWeeklyCleanup() {
    console.log(`🧹 [${new Date().toISOString()}] Running weekly cleanup...`);

    try {
      const cleanupResult = await AITipsService.cleanupOldUserTips();

      if (cleanupResult.success) {
        console.log(`✅ Weekly cleanup completed: ${cleanupResult.message}`);
        if (cleanupResult.deletedCount > 0) {
          console.log(
            `   🗑️  Deleted ${cleanupResult.deletedCount} old records`
          );
        }
      } else {
        console.error(`❌ Weekly cleanup failed: ${cleanupResult.message}`);
      }
    } catch (error) {
      console.error("💥 Weekly cleanup error:", error);
    }
  }

  /**
   * Health check job
   */
  async runHealthCheck() {
    try {
      const todaysTips = await AITipsService.getTodaysTipsFromDB();
      const hasValidTips = Array.isArray(todaysTips) && todaysTips.length >= 20;

      if (!hasValidTips) {
        console.log(
          `⚠️  [${new Date().toISOString()}] Health check warning: Insufficient tips (${
            todaysTips.length
          })`
        );

        // Auto-generate tips if none exist
        console.log("🔄 Auto-generating missing tips...");
        await AITipsService.generateAndStoreDailyTips();
        console.log("✅ Missing tips generated automatically");
      } else {
        console.log(
          `💚 [${new Date().toISOString()}] Health check passed: ${
            todaysTips.length
          } tips available`
        );
      }
    } catch (error) {
      console.error(
        `💔 [${new Date().toISOString()}] Health check failed:`,
        error.message
      );
    }
  }

  /**
   * Run initial setup when server starts
   */
  async runInitialSetup() {
    console.log("🚀 Running initial tips setup...");

    try {
      // Check if we have tips for today
      const todaysTips = await AITipsService.getTodaysTipsFromDB();

      if (!todaysTips || todaysTips.length < 20) {
        console.log(
          "📝 No sufficient tips found for today, generating initial set..."
        );
        const result = await AITipsService.generateAndStoreDailyTips();

        if (result.success) {
          console.log(`✅ Initial tips generated: ${result.tipsCount} tips`);
        } else {
          console.log(`⚠️  Initial generation message: ${result.message}`);
        }
      } else {
        console.log(
          `✅ Tips already available for today: ${todaysTips.length} tips`
        );
      }
    } catch (error) {
      console.error("❌ Initial setup failed:", error.message);
    }
  }

  /**
   * Stop all scheduled jobs
   */
  stopAllJobs() {
    console.log("🛑 Stopping all scheduled jobs...");

    this.jobs.forEach(({ name, job }) => {
      job.stop();
      console.log(`   ❌ Stopped: ${name}`);
    });

    this.jobs = [];
    this.isInitialized = false;
    console.log("✅ All scheduled jobs stopped");
  }

  /**
   * Get status of all jobs
   */
  getJobsStatus() {
    return this.jobs.map(({ name, schedule, isActive }) => ({
      name,
      schedule,
      running: isActive,
      scheduled: isActive,
    }));
  }

  /**
   * Manually trigger daily tips generation (for testing)
   */
  async triggerDailyGeneration() {
    console.log("🔄 Manually triggering daily tips generation...");
    await this.runDailyTipsGeneration();
  }

  /**
   * Get next scheduled run times
   */
  getNextRunTimes() {
    return this.jobs.map(({ name, job }) => ({
      name,
      nextRun: job.nextDate ? job.nextDate().format() : "Not scheduled",
      status: job.running ? "Running" : job.scheduled ? "Scheduled" : "Stopped",
    }));
  }
}

// Create singleton instance
const schedulerService = new SchedulerService();

export default schedulerService;
