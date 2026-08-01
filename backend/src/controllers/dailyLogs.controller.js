// src/controllers/dailyLogs.controller.js

import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { calculateCarbonFootprintFromDailyLog } from "../utils/carbonLogic.js";
import { computeDailyLog } from "../services/carbon/dailyLog.js";
import { getEf } from "../services/carbon/efLookup.js";
import { updateChallengeProgressFixed } from "./challenges.controller.fixed.js";
import NotificationService from "../services/notification.service.js";
import {
  isValidDay,
  isValidTimezone,
  todayInTz,
  todayFor,
  diffDays,
} from "../utils/day.js";
import { computeStreak } from "../utils/streak.js";
import { awardPoints } from "../services/points.service.js";
import { countFailure } from "../utils/metrics.js";
import { SchedulerService } from "../services/scheduler.service.js";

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

/**
 * Submit window (Design A). Clients that send their IANA timezone get the
 * exact local window [today-1, today] (yesterday backfill allowed). Legacy
 * 3.6.1 clients send no tz — allow [utcToday-2, utcToday+1], wide enough for
 * any timezone but still blocking backfill/future-date abuse (the date is
 * used verbatim as a Firestore doc ID).
 */
function isWithinSubmitWindow(date, tz) {
  if (isValidTimezone(tz)) {
    const diff = diffDays(date, todayInTz(tz)); // 0 = today, 1 = yesterday
    return diff >= 0 && diff <= 1;
  }
  const diff = diffDays(todayInTz("UTC"), date);
  return diff >= -2 && diff <= 1;
}

/**
 * Preview the footprint for a daily-log body WITHOUT persisting anything.
 * Runs the identical methodology-v2 engine and profile as submit, so the
 * client's live counter always matches the eventual submit result. No date
 * validation (nothing is stored), no gamification, no writes.
 */
export const previewDailyLog = async (req, res) => {
  const { uid } = req.user;
  try {
    let userProfile = null;
    try {
      const onboardingDoc = await db
        .collection("users")
        .doc(uid)
        .collection("onboardingProfile")
        .doc("data")
        .get();
      if (onboardingDoc.exists) userProfile = onboardingDoc.data();
    } catch (profileError) {
      // Preview works without a profile, same as submit.
    }

    const body = req.body || {};
    const dailyLogData = {
      trips: body.trips || [],
      electricity: body.electricity || { overallLevel: "typical" },
      homeFuels: body.homeFuels || null,
      meals: body.meals || { count: 3 },
      flights: body.flights || [],
      hotels: body.hotels || [],
      water: body.water || { level: "typical" },
    };

    const carbonFootprint = await computeDailyLog(dailyLogData, userProfile, getEf);
    return res.status(200).json({
      total: carbonFootprint.total,
      breakdown: carbonFootprint.breakdown,
    });
  } catch (error) {
    countFailure("daily_log_preview", error);
    return res.status(500).json({ message: "Preview unavailable" });
  }
};

export const submitDailyLog = async (req, res) => {
  const { uid } = req.user;
  const body = req.body;
  const { date, aiTipId, tz } = body;

  if (!isValidDay(date) || !isWithinSubmitWindow(date, tz)) {
    return res.status(400).json({ message: "Invalid or out-of-range date." });
  }

  try {
    // User doc: timezone drives all day math; persist a newly-submitted tz
    // (and its reminder slot) so the rest of the backend can use it.
    let userData = {};
    try {
      const userSnap = await db.collection("users").doc(uid).get();
      if (userSnap.exists) userData = userSnap.data();
      if (isValidTimezone(tz) && userData.timezone !== tz) {
        const notificationTimeUTC =
          SchedulerService.calculateNotificationTimeUTC(tz);
        await db
          .collection("users")
          .doc(uid)
          .set({ timezone: tz, notificationTimeUTC }, { merge: true });
        userData.timezone = tz;
      }
    } catch (userErr) {
      countFailure("submit_user_fetch", userErr);
    }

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
      // User profile not found, continue without it
    }

    let carbonFootprint;
    let documentData;

    // Check if using new API format
    if (isNewApiFormat(body)) {
      // ============================================
      // NEW API FORMAT (v2) - Full daily log spec
      // ============================================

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

      // Methodology v2 engine (services/carbon/dailyLog.js): responsive
      // electricity, /3 per-meal food, unit-safe fuels, no embodied
      // amortization — flights/hotels count today, comparableDaily doesn't
      // include them so dashboards can compare like with like.
      carbonFootprint = await computeDailyLog(newDailyLogData, userProfile, getEf);

      // Build document data for new format
      documentData = {
        date,
        apiVersion: 2,
        methodologyVersion: 2,
        calculatedDailyCarbonFootprint: carbonFootprint.total,
        carbonBreakdown: carbonFootprint.breakdown,
        comparableDaily: carbonFootprint.comparableDaily,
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

      // C12/C13 patch: carbonLogic reads the RAW client field names
      // (totalDistanceTraveled / acUsageHours / totalMealsToday …) and its own
      // mode/AC keys — the remapped structure above never matched, so v1 logs
      // computed ~0 kg in every category. Feed it what it actually expects,
      // with an explicit baseline. This path serves only surviving 3.6.1
      // traffic and dies at the 3.7.0 forced update.
      const legacyModeMap = {
        car: "car_petrol",
        bike: "two_wheeler",
        metro: "metro_train",
        bus: "bus",
        walking: "walking",
        work_from_home: "work_from_home",
      };
      const legacyAcMap = {
        0: "none",
        less_than_2: "less_than_2",
        "2_to_4": "2_to_4",
        "4_plus": "4_to_6",
      };
      carbonFootprint = calculateCarbonFootprintFromDailyLog(
        {
          transport: {
            totalDistanceTraveled,
            primaryTransportMode:
              legacyModeMap[primaryTransportMode] || primaryTransportMode,
          },
          diet: { totalMealsToday, mealsWithMeat, ateOutsideOrOrdered },
          electricity: {
            acUsageHours: legacyAcMap[acUsageHours] ?? acUsageHours,
            highPowerAppliances: highPowerAppliances || [],
          },
        },
        { foodPerMeal: 1.2 }
      );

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

    // ✅ Gamification: idempotent ledger award + streak from log-day IDs
    let streakResult = null;
    try {
      streakResult = await applyDailyLogGamification(uid, userData, date);
    } catch (streakError) {
      countFailure("daily_log_gamification", streakError);
      // Don't fail the daily log submission if gamification fails
    }

    // Challenge auto-progress (per-day idempotent, keyed on the log's day).
    // The advanced list goes into the response so the app can SHOW that a
    // log moved challenges forward (Phase 5) instead of it happening silently.
    let challengesAdvanced = [];
    try {
      const challengeResult = await updateChallengeProgressFixed(
        uid,
        documentData,
        { day: date }
      );
      if (challengeResult?.advancedChallenges?.length) {
        challengesAdvanced = challengeResult.advancedChallenges;
      }
    } catch (challengeError) {
      countFailure("daily_log_challenge_progress", challengeError);
    }

    // Prepare response data
    const response = {
      message: "Daily log submitted",
      carbonFootprint: carbonFootprint.total,
      breakdown: carbonFootprint.breakdown,
      challengesAdvanced,
      // Additive v2 fields (absent on the surviving legacy-format path)
      ...(carbonFootprint.comparableDaily
        ? {
            methodologyVersion: 2,
            comparableDaily: carbonFootprint.comparableDaily,
            events: carbonFootprint.events,
          }
        : {}),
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

  if (!isValidDay(date)) {
    return res.status(400).json({ message: "Invalid date format." });
  }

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

// ✅ Gamification after a daily-log submit: exactly-once points via the
// ledger, streak recomputed from the set of logged days. Same-day resubmits
// and edits award nothing and can't corrupt the streak.
const applyDailyLogGamification = async (uid, userData, logDay) => {
  const gamificationRef = db
    .collection("users")
    .doc(uid)
    .collection("gamification")
    .doc("data");

  const gamificationDoc = await gamificationRef.get();
  const gamificationData = gamificationDoc.exists ? gamificationDoc.data() : {};
  const previousLevel = gamificationData.level || 1;
  const streakBadges = gamificationData.streakBadges || [];

  // Streak = pure function of logged-day doc IDs (Design A). listDocuments()
  // returns refs without reading document contents.
  const logDayRefs = await db
    .collection("users")
    .doc(uid)
    .collection("dailyLogs")
    .listDocuments();
  const today = todayFor(userData);
  // Frozen days (streak-freeze tokens spent by the sweep) count as logged.
  const { streak, lastDay, startDay } = computeStreak(
    [...logDayRefs.map((d) => d.id), ...(gamificationData.frozenDays || [])],
    today
  );

  // +1 point per logged day, exactly once.
  const award = await awardPoints(uid, {
    key: `daily_log_${logDay}`,
    points: 1,
    reason: "Daily log",
    day: logDay,
  });

  // Streak milestone badges — once each, via their own ledger keys.
  const milestones = {
    7: ["7_day_streak", 30],
    14: ["14_day_streak", 50],
    30: ["30_day_streak", 100],
  };
  let badgeAwarded = null;
  let bonusPoints = 0;
  let totalPoints = award.totalPoints;
  let level = award.level;

  if (milestones[streak] && !streakBadges.includes(milestones[streak][0])) {
    const [badge, bonus] = milestones[streak];
    const badgeAward = await awardPoints(
      uid,
      {
        key: `streak_badge_${badge}`,
        points: bonus,
        reason: `${badge} badge`,
        day: logDay,
      },
      {
        streakBadges: FieldValue.arrayUnion(badge),
        badges: FieldValue.arrayUnion(badge),
      }
    );
    if (badgeAward.awarded) {
      badgeAwarded = badge;
      bonusPoints = bonus;
    }
    totalPoints = badgeAward.totalPoints;
    level = badgeAward.level;
  }

  // Streak bookkeeping on the profile (display fields; the ledger stays the
  // source of truth for points).
  const streakUpdate = {
    dailyLogStreak: streak,
    lastDailyLogDate: lastDay,
    streakStartDate: startDay,
    updatedAt: new Date(),
  };
  if (award.awarded) {
    streakUpdate.totalDailyLogsSubmitted = FieldValue.increment(1);
  }

  // Streak-freeze tokens (Phase 5): +1 per completed 7-day stretch, cap 2.
  // freezeMilestonesEarned is monotonic so same-day resubmits can't re-earn.
  const currentFreezes = gamificationData.streakFreezes ?? 1;
  const milestonesEarned = gamificationData.freezeMilestonesEarned ?? 0;
  const milestone = Math.floor(streak / 7);
  if (milestone > milestonesEarned) {
    streakUpdate.freezeMilestonesEarned = milestone;
    streakUpdate.streakFreezes = Math.min(
      2,
      currentFreezes + (milestone - milestonesEarned)
    );
  } else if (gamificationData.streakFreezes === undefined) {
    streakUpdate.streakFreezes = 1; // everyone starts with one token
  }
  await gamificationRef.set(streakUpdate, { merge: true });

  // Reset reminder counters when user submits a daily log
  try {
    await db.collection("users").doc(uid).update({
      remindersSentCount: 0,
      lastReminderSent: null,
    });
  } catch (resetError) {
    // Don't fail the submission if reset fails
  }

  // Send notifications for gamification milestones (async, don't block)
  try {
    const prefs = userData.notificationPreferences || {};
    if (prefs.enabled !== false && prefs.gamificationMilestones !== false) {
      if (level > previousLevel) {
        const content = NotificationService.getNotificationContent("level_up", {
          level,
        });
        NotificationService.sendNotification(uid, {
          title: content.title,
          body: content.body,
          deepLink: content.deepLink,
          data: { type: "level_up", level: String(level) },
        }).catch(() => {});
      }

      if (badgeAwarded) {
        const badgeName = NotificationService.formatBadgeName(badgeAwarded);
        const content = NotificationService.getNotificationContent(
          "badge_earned",
          { badgeName }
        );
        NotificationService.sendNotification(uid, {
          title: content.title,
          body: content.body,
          deepLink: content.deepLink,
          data: { type: "badge_earned", badge: badgeAwarded },
        }).catch(() => {});
      }
    }
  } catch (notifError) {
    // Don't fail the submission if notification fails
  }

  return {
    success: true,
    streak,
    pointsAwarded: award.points + bonusPoints,
    badgeAwarded,
    totalPoints,
  };
};
