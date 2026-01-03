// src/controllers/dailyLogs.controller.js

import { getFirestore } from "firebase-admin/firestore";
import { calculateCarbonFootprintFromDailyLog } from "../utils/carbonLogic.js";
import { calculateDailyLogCarbonFootprint } from "../utils/dailyLogCarbonCalculation.js";
import { updateGamificationAfterDailyLog } from "./gamification.controller.js";
import { updateChallengeProgressFixed } from "./challenges.controller.fixed.js";
import NotificationService from "../services/notification.service.js";

const db = getFirestore();

/**
 * Check if request is using new API format (v2)
 * New format has: trips, electricity.overallLevel, meals, water
 */
function isNewApiFormat(body) {
  return (
    body.trips !== undefined ||
    body.electricity?.overallLevel !== undefined ||
    body.meals !== undefined ||
    body.water !== undefined
  );
}

export const submitDailyLog = async (req, res) => {
  const { uid } = req.user;
  const body = req.body;
  const { date, aiTipId } = body;

  if (!date) return res.status(400).json({ message: "Date is required" });

  try {
    // ✅ Fetch user profile for calculations and defaults
    let userProfile = null;
    try {
      const onboardingRef = db
        .collection("users")
        .doc(uid)
        .collection("onboardingProfile")
        .doc("data");
      const onboardingDoc = await onboardingRef.get();

      if (onboardingDoc.exists) {
        userProfile = onboardingDoc.data();
      }
    } catch (profileError) {
      console.log("User profile not found, continuing without it");
    }

    let carbonFootprint;
    let documentData;

    // Check if using new API format
    if (isNewApiFormat(body)) {
      // ============================================
      // NEW API FORMAT (v2) - Full daily log spec
      // ============================================
      console.log("Processing daily log with NEW API format (v2)");

      // Build new format daily log data
      const newDailyLogData = {
        trips: body.trips || [],
        electricity: body.electricity || { overallLevel: "typical" },
        homeFuels: body.homeFuels || null,
        meals: body.meals || { count: 3 },
        flights: body.flights || [],
        hotels: body.hotels || [],
        water: body.water || { level: "typical" },
      };

      // Calculate carbon footprint using new calculation function
      carbonFootprint = await calculateDailyLogCarbonFootprint(newDailyLogData, userProfile);

      // Build document data for new format
      documentData = {
        date,
        apiVersion: 2,
        calculatedDailyCarbonFootprint: carbonFootprint.total,
        carbonBreakdown: carbonFootprint.breakdown,
        dailyLogData: {
          trips: newDailyLogData.trips,
          electricity: newDailyLogData.electricity,
          homeFuels: newDailyLogData.homeFuels,
          meals: newDailyLogData.meals,
          flights: newDailyLogData.flights,
          hotels: newDailyLogData.hotels,
          water: newDailyLogData.water,
        },
        updatedAt: new Date(),
      };
    } else {
      // ============================================
      // LEGACY API FORMAT (v1) - Backwards compatible
      // ============================================
      console.log("Processing daily log with LEGACY API format (v1)");

      const {
        totalDistanceTraveled,
        primaryTransportMode,
        totalMealsToday,
        mealsWithMeat,
        ateOutsideOrOrdered,
        acUsageHours,
        highPowerAppliances,
      } = body;

      // Build legacy daily log data structure
      const legacyDailyLogData = {
        transport: {},
        diet: {},
        electricity: {},
        lifestyle: {},
      };

      // ⬇️ Transport
      if (totalDistanceTraveled) {
        legacyDailyLogData.transport.totalDistance = totalDistanceTraveled;
      }
      if (primaryTransportMode) {
        const transportModeMapping = {
          car: "personal_car",
          bike: "two_wheeler",
          metro: "metro_train",
          bus: "bus",
          walking: "walking",
          work_from_home: "work_from_home",
        };
        legacyDailyLogData.transport.primaryMode =
          transportModeMapping[primaryTransportMode] || primaryTransportMode;
      }

      // ⬇️ Diet
      if (totalMealsToday !== undefined) {
        legacyDailyLogData.diet.mealsToday = totalMealsToday;
      }
      if (mealsWithMeat !== undefined) {
        legacyDailyLogData.diet.meatMeals = mealsWithMeat;
      }
      if (ateOutsideOrOrdered !== undefined) {
        legacyDailyLogData.diet.ateOutside = ateOutsideOrOrdered;
      }

      // ⬇️ Electricity
      if (acUsageHours) {
        const acUsageMapping = {
          0: "0",
          less_than_2: "less_2",
          "2_to_4": "2_4",
          "4_plus": "4plus",
        };
        legacyDailyLogData.electricity.acHours = acUsageMapping[acUsageHours];
      }
      if (highPowerAppliances && Array.isArray(highPowerAppliances)) {
        legacyDailyLogData.electricity.appliances = highPowerAppliances;
      }

      // Calculate carbon footprint using legacy function
      carbonFootprint = calculateCarbonFootprintFromDailyLog(legacyDailyLogData);

      // Build document data for legacy format
      documentData = {
        date,
        apiVersion: 1,
        calculatedDailyCarbonFootprint: carbonFootprint.total,
        carbonBreakdown: carbonFootprint.breakdown,
        dailyLogAnswers: {
          transport: { totalDistanceTraveled, primaryTransportMode },
          diet: { totalMealsToday, mealsWithMeat, ateOutsideOrOrdered },
          electricity: {
            acUsageHours,
            highPowerAppliances: highPowerAppliances || [],
          },
          lifestyle: {},
        },
        dailyLogData: legacyDailyLogData,
        updatedAt: new Date(),
      };
    }

    if (aiTipId !== undefined) documentData.aiTipId = aiTipId;

    const dailyLogRef = db
      .collection("users")
      .doc(uid)
      .collection("dailyLogs")
      .doc(date);

    await dailyLogRef.set(documentData, { merge: true });

    // ✅ Update daily log streak and award points/badges
    let streakResult = null;
    try {
      streakResult = await updateDailyLogStreak(uid, date);
    } catch (streakError) {
      console.error("Error updating daily log streak:", streakError);
      // Don't fail the daily log submission if streak update fails
    }

    // NOTE: updateGamificationAfterDailyLog is NOT called here because
    // updateDailyLogStreak already handles all gamification updates
    // Calling both would cause conflicts and override our streak data

    // Challenge
    try {
      await updateChallengeProgressFixed(uid, documentData);
    } catch (challengeError) {
      console.error("Challenge update error:", challengeError);
    }

    // Prepare response data
    const response = {
      message: "Daily log submitted",
      carbonFootprint: carbonFootprint.total,
      breakdown: carbonFootprint.breakdown,
    };

    // Add gamification block to response (new format for frontend animations)
    if (streakResult) {
      response.gamification = {
        ecoPoints: streakResult.totalPoints,
        pointsDelta: streakResult.pointsAwarded,
        reason: streakResult.badgeAwarded
          ? `Daily log + ${streakResult.badgeAwarded} badge!`
          : "Daily log submitted",
        streak: {
          dailyLog: streakResult.streak,
        },
        badgeAwarded: streakResult.badgeAwarded || null,
      };

      // Keep legacy streak format for backwards compatibility
      response.streak = {
        currentStreak: streakResult.streak,
        pointsAwarded: streakResult.pointsAwarded,
        badgeAwarded: streakResult.badgeAwarded,
        totalPoints: streakResult.totalPoints,
      };
    }

    // Add user profile to response if available
    if (userProfile) {
      response.profile = {
        transport: userProfile.transport || {},
        diet: userProfile.diet || {},
        electricity: userProfile.electricity || {},
        lifestyle: userProfile.lifestyle || {},
      };
    }

    res.status(200).json(response);
  } catch (err) {
    console.error("Daily log error:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// GET /api/daily-logs/:date
export const getDailyLog = async (req, res) => {
  const { uid } = req.user;
  const { date } = req.params;

  try {
    const doc = await db
      .collection("users")
      .doc(uid)
      .collection("dailyLogs")
      .doc(date)
      .get();

    if (!doc.exists) return res.status(404).json({ message: "No log found" });

    res.status(200).json(doc.data());
  } catch (err) {
    console.error("Error fetching daily log:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// GET /api/daily-logs/weekly-summary
export const getWeeklySummary = async (req, res) => {
  const { uid } = req.user;
  const today = new Date();
  const oneWeekAgo = new Date();
  oneWeekAgo.setDate(today.getDate() - 6);

  try {
    const snapshot = await db
      .collection("users")
      .doc(uid)
      .collection("dailyLogs")
      .where("date", ">=", oneWeekAgo.toISOString().split("T")[0])
      .orderBy("date", "desc")
      .get();

    const logs = [];
    let totalCarbonFootprint = 0;
    let daysWithData = 0;

    snapshot.forEach((doc) => {
      const data = doc.data();
      logs.push(data);

      // Calculate aggregated stats
      if (data.calculatedDailyCarbonFootprint) {
        totalCarbonFootprint += data.calculatedDailyCarbonFootprint;
        daysWithData++;
      }
    });

    // Calculate averages
    const averageCarbonFootprint =
      daysWithData > 0
        ? parseFloat((totalCarbonFootprint / daysWithData).toFixed(2))
        : 0;

    // Create weekly summary (even if no logs exist)
    const weeklySummary = {
      dateRange: {
        from: oneWeekAgo.toISOString().split("T")[0],
        to: today.toISOString().split("T")[0],
      },
      totalDays: logs.length,
      daysWithCarbonData: daysWithData,
      aggregatedStats: {
        totalCarbonFootprint: parseFloat(totalCarbonFootprint.toFixed(2)),
        averageCarbonFootprint,
      },
      dailyLogs: logs,
      message:
        logs.length === 0
          ? "No daily logs found for the past week"
          : `Found ${logs.length} daily log(s) for the past week`,
    };

    res.status(200).json({ weeklySummary });
  } catch (err) {
    console.error("Error fetching weekly summary:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// GET /api/daily-logs/history?days=30
export const getLogHistory = async (req, res) => {
  const { uid } = req.user;
  const days = parseInt(req.query.days) || 30; // Default to 30 days

  // Limit to max 90 days for performance
  const limitedDays = Math.min(Math.max(days, 1), 90);

  const today = new Date();
  const startDate = new Date();
  startDate.setDate(today.getDate() - (limitedDays - 1)); // -29 for 30 days including today

  try {
    const snapshot = await db
      .collection("users")
      .doc(uid)
      .collection("dailyLogs")
      .where("date", ">=", startDate.toISOString().split("T")[0])
      .orderBy("date", "desc")
      .get();

    const logs = [];
    let totalCarbonFootprint = 0;
    let daysWithData = 0;

    snapshot.forEach((doc) => {
      const data = doc.data();
      logs.push(data);

      if (data.calculatedDailyCarbonFootprint) {
        totalCarbonFootprint += data.calculatedDailyCarbonFootprint;
        daysWithData++;
      }
    });

    const averageCarbonFootprint =
      daysWithData > 0
        ? parseFloat((totalCarbonFootprint / daysWithData).toFixed(2))
        : 0;

    const response = {
      dateRange: {
        from: startDate.toISOString().split("T")[0],
        to: today.toISOString().split("T")[0],
      },
      requestedDays: limitedDays,
      totalLogs: logs.length,
      daysWithCarbonData: daysWithData,
      aggregatedStats: {
        totalCarbonFootprint: parseFloat(totalCarbonFootprint.toFixed(2)),
        averageCarbonFootprint,
      },
      dailyLogs: logs,
      message:
        logs.length === 0
          ? `No daily logs found for the past ${limitedDays} days`
          : `Found ${logs.length} daily log(s) for the past ${limitedDays} days`,
    };

    res.status(200).json(response);
  } catch (err) {
    console.error("Error fetching log history:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// GET /api/daily-logs/all (Debug endpoint)
export const getAllDailyLogs = async (req, res) => {
  const { uid } = req.user;

  try {
    const snapshot = await db
      .collection("users")
      .doc(uid)
      .collection("dailyLogs")
      .orderBy("date", "desc")
      .get();

    const logs = [];
    snapshot.forEach((doc) => {
      logs.push({
        id: doc.id,
        ...doc.data(),
      });
    });

    res.status(200).json({
      totalLogs: logs.length,
      logs,
    });
  } catch (err) {
    console.error("Error fetching all daily logs:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// ✅ Function to update daily log streak and award points/badges
const updateDailyLogStreak = async (uid, currentDate) => {
  try {
    console.log(`🔥 UPDATING DAILY LOG STREAK for ${uid} on ${currentDate}`);

    const gamificationRef = db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data");

    const gamificationDoc = await gamificationRef.get();
    let gamificationData = gamificationDoc.exists ? gamificationDoc.data() : {};

    // Initialize streak data if not exists
    const currentStreak = gamificationData.dailyLogStreak || 0;
    const lastLogDate = gamificationData.lastDailyLogDate || null;
    const streakBadges = gamificationData.streakBadges || [];
    const currentEcoPoints = gamificationData.ecoPoints || 0;

    console.log(
      `📊 Current streak data: streak=${currentStreak}, lastDate=${lastLogDate}, points=${currentEcoPoints}`
    );

    let newStreak = currentStreak;
    let streakBroken = false;

    // Check if this is continuation of streak or new/broken streak
    if (!lastLogDate) {
      // First daily log ever
      newStreak = 1;
      console.log("🎉 First daily log! Starting streak at 1");
    } else {
      // Use string date comparison for accuracy
      const todayString = currentDate; // Already in YYYY-MM-DD format
      const lastDateString = lastLogDate; // Should be in YYYY-MM-DD format

      console.log(
        `📅 Date comparison: last=${lastDateString}, today=${todayString}`
      );

      // Convert to Date objects for day difference calculation
      const lastDate = new Date(lastDateString + "T00:00:00");
      const todayDate = new Date(todayString + "T00:00:00");
      const daysDifference = Math.floor(
        (todayDate - lastDate) / (1000 * 60 * 60 * 24)
      );

      console.log(`📊 Days difference: ${daysDifference}`);

      if (daysDifference === 0) {
        // Same day - don't update streak, just award daily point
        console.log("📅 Same day log - no streak change");
        newStreak = currentStreak;
      } else if (daysDifference === 1) {
        // Consecutive day - increment streak
        newStreak = currentStreak + 1;
        console.log(
          `🔥 Consecutive day! Streak: ${currentStreak} → ${newStreak}`
        );
      } else {
        // Gap in days - reset streak to 1 (starting fresh)
        newStreak = 1;
        streakBroken = true;
        console.log(
          `💔 Streak broken after ${currentStreak} days (gap of ${daysDifference} days). Starting fresh with new streak.`
        );
      }
    }

    // Award daily point for logging (always given)
    const updatedEcoPoints = currentEcoPoints + 1;
    console.log(
      `💰 Daily log point awarded: ${currentEcoPoints} + 1 = ${updatedEcoPoints}`
    );

    // Check for streak milestone badges
    let badgeAwarded = null;
    let bonusPoints = 0;

    if (newStreak === 7 && !streakBadges.includes("7_day_streak")) {
      // 7-day streak badge
      badgeAwarded = "7_day_streak";
      bonusPoints = 30;
      streakBadges.push("7_day_streak");
      console.log("🏆 7-DAY STREAK BADGE EARNED! +30 bonus points");
    } else if (newStreak === 14 && !streakBadges.includes("14_day_streak")) {
      // 14-day streak badge
      badgeAwarded = "14_day_streak";
      bonusPoints = 50;
      streakBadges.push("14_day_streak");
      console.log("🏆 14-DAY STREAK BADGE EARNED! +50 bonus points");
    } else if (newStreak === 30 && !streakBadges.includes("30_day_streak")) {
      // 30-day streak badge
      badgeAwarded = "30_day_streak";
      bonusPoints = 100;
      streakBadges.push("30_day_streak");
      console.log("🏆 30-DAY STREAK BADGE EARNED! +100 bonus points");
    }

    const finalEcoPoints = updatedEcoPoints + bonusPoints;

    // Update gamification data
    const updateData = {
      ecoPoints: finalEcoPoints,
      dailyLogStreak: newStreak,
      lastDailyLogDate: currentDate,
      streakBadges: streakBadges,
      updatedAt: new Date(),
    };

    // Set streak start date logic
    if (newStreak === 1 || streakBroken) {
      // New streak starting or streak was broken - set start date to today
      updateData.streakStartDate = currentDate;
    } else if (!gamificationData.streakStartDate && newStreak > 1) {
      // Existing streak but no start date recorded (for backward compatibility)
      // Only calculate if we're confident the streak is continuous
      const startDateObj = new Date(currentDate);
      startDateObj.setDate(startDateObj.getDate() - newStreak + 1);
      updateData.streakStartDate = startDateObj.toISOString().split("T")[0];
    }

    // Save previous best streak if current streak is broken and was longer
    if (
      streakBroken &&
      currentStreak > (gamificationData.previousBestStreak || 0)
    ) {
      updateData.previousBestStreak = currentStreak;
      console.log(`🏆 New personal best streak record: ${currentStreak} days`);
    }

    // Update level based on new points
    const previousLevel = gamificationData.level || 1;
    updateData.level = Math.floor(finalEcoPoints / 100) + 1;
    const leveledUp = updateData.level > previousLevel;

    // Add new badge to general badges list if earned
    if (badgeAwarded) {
      const allBadges = gamificationData.badges || [];
      if (!allBadges.includes(badgeAwarded)) {
        allBadges.push(badgeAwarded);
        updateData.badges = allBadges;
      }
    }

    // Handle streak broken case
    if (streakBroken) {
      updateData.lastStreakBroken = new Date();
      updateData.previousBestStreak = Math.max(
        currentStreak,
        gamificationData.previousBestStreak || 0
      );
    }

    // Update or create gamification document
    if (gamificationDoc.exists) {
      await gamificationRef.update(updateData);
      console.log(
        `💾 Updated existing gamification doc with streak=${newStreak}, lastDate=${currentDate}`
      );
    } else {
      await gamificationRef.set({
        ...updateData,
        totalDailyLogsSubmitted: 1,
        createdAt: new Date(),
      });
      console.log(
        `💾 Created new gamification doc with streak=${newStreak}, lastDate=${currentDate}`
      );
    }

    console.log(
      `✅ STREAK UPDATED: ${newStreak} days | Points: ${finalEcoPoints} | Badge: ${
        badgeAwarded || "none"
      }`
    );

    // Reset reminder counters when user submits a daily log
    try {
      await db.collection("users").doc(uid).update({
        remindersSentCount: 0,
        lastReminderSent: null,
      });
      console.log(`🔄 Reset reminder counters for ${uid}`);
    } catch (resetError) {
      // Don't fail the submission if reset fails
      console.log(`⚠️ Could not reset reminder counters: ${resetError.message}`);
    }

    // Send notifications for gamification milestones (async, don't block)
    try {
      // Check notification preferences
      const userDoc = await db.collection("users").doc(uid).get();
      const prefs = userDoc.exists
        ? userDoc.data().notificationPreferences || {}
        : {};

      if (prefs.enabled !== false && prefs.gamificationMilestones !== false) {
        // Level up notification
        if (leveledUp) {
          const content = NotificationService.getNotificationContent("level_up", {
            level: updateData.level,
          });
          NotificationService.sendNotification(uid, {
            title: content.title,
            body: content.body,
            deepLink: content.deepLink,
            data: { type: "level_up", level: String(updateData.level) },
          }).catch((err) =>
            console.log(`⚠️ Level-up notification failed: ${err.message}`)
          );
          console.log(`🎉 Level up notification queued for ${uid}: Level ${updateData.level}`);
        }

        // Badge earned notification
        if (badgeAwarded) {
          const badgeName = NotificationService.formatBadgeName(badgeAwarded);
          const content = NotificationService.getNotificationContent("badge_earned", {
            badgeName,
          });
          NotificationService.sendNotification(uid, {
            title: content.title,
            body: content.body,
            deepLink: content.deepLink,
            data: { type: "badge_earned", badge: badgeAwarded },
          }).catch((err) =>
            console.log(`⚠️ Badge notification failed: ${err.message}`)
          );
          console.log(`🏆 Badge notification queued for ${uid}: ${badgeName}`);
        }
      }
    } catch (notifError) {
      // Don't fail the submission if notification fails
      console.log(`⚠️ Notification error: ${notifError.message}`);
    }

    return {
      success: true,
      streak: newStreak,
      pointsAwarded: 1 + bonusPoints,
      badgeAwarded,
      totalPoints: finalEcoPoints,
    };
  } catch (error) {
    console.error("❌ Error updating daily log streak:", error);
    throw error;
  }
};
