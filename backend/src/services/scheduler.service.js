import cron from "node-cron";
import AITipsService from "./aiTips.service.js";
import { checkBrokenStreaks } from "../controllers/gamification.controller.js";
import { checkExpiredChallenges } from "../controllers/challenges.controller.js";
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

    // Challenge expiration check job (runs every 6 hours as fallback)
    // Primary expiration check happens on-demand in getMyChallenges()
    // This job catches users who haven't opened the app recently
    const challengeExpirationJob = cron.schedule(
      "0 */6 * * *",
      async () => {
        await this.runChallengeExpirationCheck();
      },
      {
        scheduled: true,
        timezone: "Asia/Kolkata",
      }
    );

    // Daily log reminder job - runs every 15 minutes to support all timezone offsets
    // (including 30-min and 45-min offsets like India, Nepal, Iran, etc.)
    // Sends reminders at 7 PM local time by querying users with matching notificationTimeUTC
    const dailyLogReminderJob = cron.schedule(
      "*/15 * * * *", // Run every 15 minutes (at :00, :15, :30, :45)
      async () => {
        await this.runDailyLogReminders();
      },
      {
        scheduled: true,
        timezone: "UTC",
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
        name: "Challenge Expiration Check",
        job: challengeExpirationJob,
        schedule: "Every 6 hours (fallback)",
        isActive: true,
      },
      {
        name: "Daily Log Reminders",
        job: dailyLogReminderJob,
        schedule: "Every 15 min (7 PM user local time)",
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
   * Challenge expiration check job - removes expired challenges from users' active lists
   */
  async runChallengeExpirationCheck() {
    const startTime = new Date();
    console.log(
      `⏰ [${startTime.toISOString()}] Running challenge expiration check...`
    );

    try {
      const result = await checkExpiredChallenges();

      if (result.success) {
        console.log(
          `✅ Challenge expiration check completed: ${result.expiredCount} challenges expired`
        );
      } else {
        console.error(`❌ Challenge expiration check failed`);
      }

      const duration = Math.round((new Date() - startTime) / 1000);
      console.log(`⏱️  Challenge expiration check completed in ${duration} seconds\n`);
    } catch (error) {
      console.error("💥 Critical error in challenge expiration check:", error);
    }
  }

  /**
   * Daily log reminder job - sends smart escalating reminders at 7 PM user local time.
   *
   * OPTIMIZED: Instead of iterating all users, we query only users whose
   * notificationTimeUTC matches the current UTC time slot. This is O(users in time slot)
   * instead of O(all users).
   *
   * Runs every 15 minutes to support 30/45-minute offset timezones (e.g., India, Nepal, Iran).
   */
  async runDailyLogReminders() {
    const startTime = new Date();
    const currentTimeSlot = SchedulerService.getCurrentUTCTimeSlot();

    console.log(
      `📬 [${startTime.toISOString()}] Running daily log reminder check (UTC time slot: ${currentTimeSlot})...`
    );

    try {
      const today = new Date();

      // Query only users whose 7 PM falls in the current UTC time slot
      // This is much more efficient than iterating all users!
      const usersSnapshot = await db
        .collection("users")
        .where("notificationTimeUTC", "==", currentTimeSlot)
        .get();

      let remindersSent = 0;
      let usersChecked = 0;
      let usersEligible = 0;

      console.log(`   Found ${usersSnapshot.size} users in time slot ${currentTimeSlot}`);

      for (const doc of usersSnapshot.docs) {
        usersChecked++;
        const userData = doc.data();
        const uid = doc.id;

        // Skip if no FCM token
        if (!userData.fcmToken || userData.fcmToken.length < 50) {
          continue;
        }

        // Check notification preferences
        const prefs = userData.notificationPreferences || {};
        if (prefs.enabled === false || prefs.dailyLogReminders === false) {
          continue;
        }

        usersEligible++;

        // Get gamification data to check last daily log date
        const gamificationDoc = await db
          .collection("users")
          .doc(uid)
          .collection("gamification")
          .doc("data")
          .get();

        if (!gamificationDoc.exists) {
          continue; // No gamification data, skip
        }

        const gamificationData = gamificationDoc.data();
        const lastDailyLogDate = gamificationData.lastDailyLogDate;

        // Calculate days since last activity (last log or account creation for new users)
        let daysSinceLog;

        if (lastDailyLogDate) {
          // User has logged before - calculate days since last log
          const lastLogDate = new Date(lastDailyLogDate + "T00:00:00");
          daysSinceLog = Math.floor(
            (today - lastLogDate) / (1000 * 60 * 60 * 24)
          );
        } else {
          // New user who hasn't logged yet - use account creation date
          const createdAt = userData.createdAt?.toDate
            ? userData.createdAt.toDate()
            : null;
          if (!createdAt) {
            continue; // No creation date available, skip
          }
          daysSinceLog = Math.floor(
            (today - createdAt) / (1000 * 60 * 60 * 24)
          );
        }

        // Skip if logged recently (within 2 days)
        if (daysSinceLog < 2) {
          continue;
        }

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
              `  📤 Sent reminder to user ${uid} (${daysSinceLog} days inactive, reminder #${remindersSentCount + 1})`
            );
          }
        }
      }

      const duration = Math.round((new Date() - startTime) / 1000);
      console.log(
        `✅ Daily log reminders complete: ${remindersSent} sent, ${usersEligible} eligible, ${usersChecked} in time slot, ${duration}s\n`
      );

      return { success: true, remindersSent, usersChecked, usersEligible };
    } catch (error) {
      console.error("💥 Critical error in daily log reminders:", error);
      return { success: false, error: error.message };
    }
  }

  /**
   * Get the current hour in a specific timezone
   */
  getLocalHour(timezone) {
    try {
      const now = new Date();
      const options = { timeZone: timezone, hour: "numeric", hour12: false };
      const localHour = parseInt(new Intl.DateTimeFormat("en-US", options).format(now), 10);
      return localHour;
    } catch (e) {
      console.error(`Error getting local hour for timezone ${timezone}:`, e);
      return -1; // Return invalid hour on error
    }
  }

  /**
   * Calculate the UTC time slot for 7 PM (19:00) in a given timezone.
   * Returns a string like "13:30" representing when 7 PM occurs in UTC.
   * This accounts for 30-minute and 45-minute offset timezones.
   *
   * @param {string} timezone - IANA timezone string (e.g., "Asia/Kolkata", "America/New_York")
   * @returns {string} UTC time in "HH:MM" format when it's 7 PM in the given timezone
   */
  static calculateNotificationTimeUTC(timezone) {
    try {
      // Create a reference date (use a fixed date to avoid DST edge cases during calculation)
      const referenceDate = new Date("2024-06-15T19:00:00");

      // Format the reference time in the target timezone to get the offset
      const formatter = new Intl.DateTimeFormat("en-US", {
        timeZone: timezone,
        year: "numeric",
        month: "2-digit",
        day: "2-digit",
        hour: "2-digit",
        minute: "2-digit",
        second: "2-digit",
        hour12: false,
      });

      // Get timezone offset by comparing local time interpretation
      const parts = formatter.formatToParts(referenceDate);
      const getPart = (type) => parts.find(p => p.type === type)?.value;

      // Reconstruct the date as interpreted in the timezone
      const localDateStr = `${getPart("year")}-${getPart("month")}-${getPart("day")}T${getPart("hour")}:${getPart("minute")}:${getPart("second")}`;

      // Calculate offset in minutes
      const localDate = new Date(localDateStr + "Z"); // Treat as UTC to get raw values
      const offsetMs = localDate.getTime() - referenceDate.getTime();
      const offsetMinutes = Math.round(offsetMs / (1000 * 60));

      // 7 PM (19:00) in local time = 19:00 - offset in UTC
      // If timezone is UTC+5:30, offset is +330 minutes, so 19:00 local = 13:30 UTC
      let utcMinutes = 19 * 60 - offsetMinutes;

      // Normalize to 0-1440 range (handle day wraparound)
      while (utcMinutes < 0) utcMinutes += 24 * 60;
      while (utcMinutes >= 24 * 60) utcMinutes -= 24 * 60;

      const utcHour = Math.floor(utcMinutes / 60);
      const utcMin = utcMinutes % 60;

      return `${utcHour.toString().padStart(2, "0")}:${utcMin.toString().padStart(2, "0")}`;
    } catch (e) {
      console.error(`Error calculating notification time for timezone ${timezone}:`, e);
      // Default to 13:30 UTC (7 PM in Asia/Kolkata)
      return "13:30";
    }
  }

  /**
   * Get the current UTC time slot (rounded to 15-minute intervals)
   * @returns {string} Current UTC time in "HH:MM" format, rounded to :00, :15, :30, or :45
   */
  static getCurrentUTCTimeSlot() {
    const now = new Date();
    const utcHour = now.getUTCHours();
    const utcMinutes = now.getUTCMinutes();

    // Round down to nearest 15-minute slot
    const roundedMinutes = Math.floor(utcMinutes / 15) * 15;

    return `${utcHour.toString().padStart(2, "0")}:${roundedMinutes.toString().padStart(2, "0")}`;
  }

  /**
   * Migrate existing users to add notificationTimeUTC field.
   * This runs once on startup and only updates users who don't have the field.
   */
  async migrateUsersNotificationTime() {
    console.log("🔄 Checking for users needing notificationTimeUTC migration...");

    try {
      // Query users who don't have notificationTimeUTC set
      const usersSnapshot = await db.collection("users").get();

      let migratedCount = 0;
      const batch = db.batch();
      let batchCount = 0;
      const MAX_BATCH_SIZE = 500; // Firestore batch limit

      for (const doc of usersSnapshot.docs) {
        const userData = doc.data();

        // Skip if already has notificationTimeUTC
        if (userData.notificationTimeUTC) {
          continue;
        }

        const timezone = userData.timezone || "Asia/Kolkata";
        const notificationTimeUTC = SchedulerService.calculateNotificationTimeUTC(timezone);

        batch.update(doc.ref, { notificationTimeUTC });
        batchCount++;
        migratedCount++;

        // Commit batch if we hit the limit
        if (batchCount >= MAX_BATCH_SIZE) {
          await batch.commit();
          batchCount = 0;
        }
      }

      // Commit any remaining updates
      if (batchCount > 0) {
        await batch.commit();
      }

      if (migratedCount > 0) {
        console.log(`✅ Migrated ${migratedCount} users with notificationTimeUTC`);
      } else {
        console.log("✅ All users already have notificationTimeUTC set");
      }

      return { success: true, migratedCount };
    } catch (error) {
      console.error("💥 Migration error:", error);
      return { success: false, error: error.message };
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
    console.log("🚀 Running initial setup...");

    // Run migration for notificationTimeUTC field
    await this.migrateUsersNotificationTime();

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

// Export both the instance (default) and the class (named) for static method access
export { SchedulerService };
export default schedulerService;
