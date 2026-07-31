// src/controllers/gamification.controller.js

import { db, admin } from "../config/firebase.js";
import { awardPoints } from "../services/points.service.js";
import { todayFor, todayInTz, addDays, diffDays } from "../utils/day.js";
import { countFailure } from "../utils/metrics.js";
import {
  getSnapshot,
  rebuildLeaderboards,
  currentBucketIds,
} from "../services/leaderboard.service.js";
import NotificationService from "../services/notification.service.js";

// Points configuration. The missed-day penalties are gone (U8): streaks reset,
// points never go down behind the user's back.
export const POINTS_CONFIG = {
  DAILY_LOG: 5,
  DAILY_LOG_7_DAY_STREAK: 10,
  COMMUNITY_POST: 3,
  COMMUNITY_POST_7_DAY_STREAK: 5,
};

// Fetch user gamification profile
/**
 * Streak-transparency feed (U8): the events the backend writes when it
 * touches a user's streak (streak_lost, and later streak_freeze_used), so
 * the app can SHOW what happened instead of numbers changing silently.
 */
export const getGamificationEvents = async (req, res) => {
  const { uid } = req.user;
  try {
    const limit = Math.min(Math.max(parseInt(req.query.limit) || 10, 1), 50);
    const snapshot = await db
      .collection("users")
      .doc(uid)
      .collection("events")
      .orderBy("createdAt", "desc")
      .limit(limit)
      .get();

    const events = snapshot.docs.map((doc) => {
      const data = doc.data();
      return {
        id: doc.id,
        type: data.type || "unknown",
        day: data.day || null,
        previousStreak: data.previousStreak ?? null,
        lastLogDay: data.lastLogDay || null,
        frozenDay: data.frozenDay || null,
        freezesLeft: data.freezesLeft ?? null,
        pointsDeducted: data.pointsDeducted ?? 0,
        seen: data.seen === true,
        createdAt: data.createdAt?.toDate?.()?.toISOString?.() || null,
      };
    });

    return res.status(200).json({ events });
  } catch (error) {
    console.error("getGamificationEvents error:", error);
    return res.status(500).json({ message: "Failed to fetch events" });
  }
};

export const getGamificationProfile = async (req, res) => {
  const { uid } = req.user;
  try {
    if (!uid) {
      return res.status(400).json({ message: "User ID is required" });
    }

    const gamificationRef = db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data");
    const snapshot = await gamificationRef.get();

    if (!snapshot.exists) {
      // Create default gamification profile if it doesn't exist
      const defaultGamification = {
        ecoPoints: 0,
        level: 1,
        streakFreezes: 1,
        dailyLogStreak: 0,
        communityPostStreak: 0,
        lastDailyLogDate: null,
        lastPostDate: null,
        streakStartDate: null,
        badges: [],
        streakBadges: [],
        createdAt: new Date(),
      };

      await gamificationRef.set(defaultGamification);
      return res.status(200).json({ gamification: defaultGamification });
    }

    return res.status(200).json({ gamification: snapshot.data() });
  } catch (err) {
    console.error("getGamificationProfile error:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// Update gamification via API endpoint.
//
// SECURITY: this endpoint used to mint EcoPoints from a client-supplied
// `carbonFootprint` (Math.max(0,(5-cf)*10)) and bump the streak with no real
// log — trivially exploitable. Points are now awarded server-side only, as a
// side effect of submitting a real daily log. This handler is kept (the live
// client does not call it, but old builds might) as a read-only no-op that
// returns the current profile in the original response shape.
export const updateGamificationAPI = async (req, res) => {
  try {
    const { uid } = req.user;

    if (!uid) {
      return res.status(400).json({ message: "User ID is required" });
    }

    const snapshot = await db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data")
      .get();

    return res.status(200).json({
      message: "Gamification is updated automatically when you log your day.",
      gamification: snapshot.exists ? snapshot.data() : null,
    });
  } catch (err) {
    console.error("updateGamificationAPI error:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// Reset gamification profile (optional utility)
export const resetGamificationProfile = async (req, res) => {
  const { uid } = req.user;
  try {
    const gamificationRef = db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data");
    await gamificationRef.set({
      ecoPoints: 0,
      level: 1,
      dailyLogStreak: 0,
      communityPostStreak: 0,
      lastDailyLogDate: null,
      lastPostDate: null,
      streakStartDate: null,
      badges: [],
      streakBadges: [],
    });
    return res.status(200).json({ message: "Gamification profile reset." });
  } catch (err) {
    console.error("resetGamificationProfile error:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// Update gamification after creating a community post (utility function).
// Points go through the ledger with key post_{day}: the FIRST post of a
// local calendar day mints points, further posts are structural no-ops.
export const updateGamificationAfterPost = async (uid) => {
  try {
    if (!uid) {
      console.error("updateGamificationAfterPost error: uid is required");
      return null;
    }

    const [userDoc, gamDoc] = await Promise.all([
      db.collection("users").doc(uid).get(),
      db
        .collection("users")
        .doc(uid)
        .collection("gamification")
        .doc("data")
        .get(),
    ]);
    const userData = userDoc.exists ? userDoc.data() : {};
    const gamData = gamDoc.exists ? gamDoc.data() : {};

    const today = todayFor(userData);
    const lastPostDate = gamData.lastPostDate || null;
    const currentStreak = gamData.communityPostStreak || 0;
    const badges = gamData.badges || [];

    // Post streak over the user's local calendar days
    let newStreak = 1;
    if (lastPostDate === today) {
      newStreak = currentStreak || 1;
    } else if (lastPostDate === addDays(today, -1)) {
      newStreak = currentStreak + 1;
    }

    let reason = "Community post!";
    let points = POINTS_CONFIG.COMMUNITY_POST;
    if (newStreak === 7 && lastPostDate !== today) {
      points += POINTS_CONFIG.COMMUNITY_POST_7_DAY_STREAK;
      reason = "Community post + 7-day streak bonus!";
    }

    const extra = {
      communityPostStreak: newStreak,
      lastPostDate: today,
    };
    if (newStreak >= 7 && !badges.includes("7_day_post_streak")) {
      extra.badges = admin.firestore.FieldValue.arrayUnion(
        "7_day_post_streak"
      );
    }

    const award = await awardPoints(
      uid,
      { key: `post_${today}`, points, reason, day: today },
      extra
    );

    return {
      ecoPoints: award.totalPoints,
      pointsDelta: award.points,
      reason: award.awarded ? reason : "Community post!",
      streak: { communityPosting: award.awarded ? newStreak : currentStreak },
    };
  } catch (err) {
    console.error("updateGamificationAfterPost error:", err);
    throw err;
  }
};

// Sweep for broken daily-log streaks (run hourly via cron).
//
// Phase 1 (U8): the silent -5/-10 point deduction is GONE. The sweep only
// resets the streak counter once the USER'S LOCAL calendar shows a missed
// day, writes a transparency event the dashboard can surface, and sends a
// kind nudge for streaks worth mourning (>= 3 days).
export const sweepBrokenStreaks = async () => {
  try {
    const gamSnap = await db.collectionGroup("gamification").get();
    let resetCount = 0;

    // Fast pre-check: nobody's streak can be broken unless even the world's
    // earliest local calendar (UTC+14) is 2+ days past their last log.
    const earliestToday = todayInTz("UTC+14");

    for (const doc of gamSnap.docs) {
      if (doc.id !== "data") continue;
      const data = doc.data();
      const streak = data.dailyLogStreak || 0;
      const lastDay = data.lastDailyLogDate;
      if (!streak || !lastDay) continue;
      if (diffDays(lastDay, earliestToday) <= 1) continue;

      const uid = doc.ref.path.split("/")[1];
      const userDoc = await db.collection("users").doc(uid).get();
      const userData = userDoc.exists ? userDoc.data() : {};
      const today = todayFor(userData);
      if (diffDays(lastDay, today) <= 1) continue; // still in grace locally

      // Streak freeze (Phase 5): a token silently covers exactly ONE missed
      // day for streaks worth saving (>=3). The frozen day becomes part of
      // the streak (frozenDays feeds computeStreak on the next submit) and
      // lastDailyLogDate advances so display logic sees no gap.
      const freezes = data.streakFreezes ?? 1; // pre-freeze users hold the starting token
      if (streak >= 3 && freezes > 0 && diffDays(lastDay, today) === 2) {
        const frozenDay = addDays(lastDay, 1);
        await doc.ref.update({
          streakFreezes: freezes - 1,
          frozenDays: admin.firestore.FieldValue.arrayUnion(frozenDay),
          lastDailyLogDate: frozenDay,
          updatedAt: new Date(),
        });
        await db
          .collection("users")
          .doc(uid)
          .collection("events")
          .doc(`streak_freeze_used_${frozenDay}`)
          .set(
            {
              type: "streak_freeze_used",
              previousStreak: streak,
              frozenDay,
              freezesLeft: freezes - 1,
              day: today,
              pointsDeducted: 0,
              seen: false,
              createdAt: new Date(),
            },
            { merge: true }
          );
        const freezePrefs = userData.notificationPreferences || {};
        if (freezePrefs.enabled !== false && userData.fcmToken) {
          NotificationService.sendNotification(uid, {
            title: "Streak freeze used ❄️",
            body: `We protected your ${streak}-day streak. Log today to keep it alive!`,
            deepLink: "/daily-log",
            data: { type: "streak_freeze_used", previousStreak: String(streak) },
          }).catch(() => {});
        }
        continue;
      }

      await doc.ref.update({
        dailyLogStreak: 0,
        streakStartDate: null,
        previousBestStreak: Math.max(streak, data.previousBestStreak || 0),
        lastStreakBroken: new Date(),
        updatedAt: new Date(),
      });

      // Transparency event — deterministic ID, so one break = one event.
      await db
        .collection("users")
        .doc(uid)
        .collection("events")
        .doc(`streak_lost_${lastDay}`)
        .set(
          {
            type: "streak_lost",
            previousStreak: streak,
            lastLogDay: lastDay,
            day: today,
            pointsDeducted: 0,
            seen: false,
            createdAt: new Date(),
          },
          { merge: true }
        );

      resetCount++;

      const prefs = userData.notificationPreferences || {};
      if (streak >= 3 && prefs.enabled !== false && userData.fcmToken) {
        NotificationService.sendNotification(uid, {
          title: "Your streak took a breather 🌱",
          body: `Your ${streak}-day streak ended — no points lost. Log today to start a new one!`,
          deepLink: "/daily-log",
          data: { type: "streak_lost", previousStreak: String(streak) },
        }).catch(() => {});
      }
    }

    console.log(
      `✅ Streak sweep complete. Reset ${resetCount} streaks (no penalties).`
    );
    return { success: true, resetCount, penalizedCount: 0 };
  } catch (err) {
    countFailure("streak_sweep", err);
    throw err;
  }
};

// Backwards-compatible name for existing callers.
export const checkBrokenStreaks = sweepBrokenStreaks;

// API endpoint to manually trigger streak sweep (admin only)
export const triggerStreakCheck = async (req, res) => {
  try {
    const result = await sweepBrokenStreaks();
    return res.status(200).json({
      message: "Streak sweep completed",
      ...result,
    });
  } catch (err) {
    console.error("triggerStreakCheck error:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// Get leaderboard data — served from snapshot docs rebuilt by cron (C20).
// Weekly/monthly are honest sums of that period's ledger points.
export const getLeaderboard = async (req, res) => {
  try {
    const { uid } = req.user;
    const {
      period = "all-time", // "all-time", "weekly", "monthly"
      limit = 50,
      offset = 0,
      includeUser = "true",
    } = req.query;

    const limitNum = Math.min(parseInt(limit) || 50, 100);
    const offsetNum = parseInt(offset) || 0;
    const normalized =
      period === "weekly" || period === "monthly" ? period : "all-time";

    let snapshot = await getSnapshot(normalized);
    if (!snapshot) {
      // First boot or a fresh period bucket — build synchronously once.
      await rebuildLeaderboards();
      snapshot = await getSnapshot(normalized);
    }

    const { weekStart, monthStart } = currentBucketIds();
    let periodStart = null;
    if (normalized === "weekly") {
      periodStart = new Date(`${weekStart}T00:00:00Z`);
    } else if (normalized === "monthly") {
      periodStart = new Date(`${monthStart}T00:00:00Z`);
    }

    const entries = snapshot?.entries || [];
    const totalParticipants = snapshot?.totalParticipants || 0;
    const paginatedEntries = entries.slice(offsetNum, offsetNum + limitNum);
    const hasMore = offsetNum + limitNum < entries.length;

    let currentUserRank = null;
    if (includeUser === "true" && uid) {
      const inTop = entries.find((e) => e.userId === uid);
      if (inTop) {
        currentUserRank = { ...inTop };
      } else if (snapshot?.ranks?.[uid]) {
        const [userDoc, gamDoc] = await Promise.all([
          db.collection("users").doc(uid).get(),
          db
            .collection("users")
            .doc(uid)
            .collection("gamification")
            .doc("data")
            .get(),
        ]);
        const u = userDoc.exists ? userDoc.data() : {};
        const g = gamDoc.exists ? gamDoc.data() : {};
        currentUserRank = {
          userId: uid,
          displayName: u.name || "Anonymous",
          profilePictureUrl: u.profilePictureUrl || null,
          ecoPoints: snapshot.ranks[uid].points,
          dailyLogStreak: g.dailyLogStreak || 0,
          challengesCompleted: g.totalChallengesCompleted || 0,
          rank: snapshot.ranks[uid].rank,
        };
      }
    }

    return res.status(200).json({
      success: true,
      data: {
        period,
        periodStart: periodStart ? periodStart.toISOString() : null,
        periodEnd: new Date().toISOString(),
        entries: paginatedEntries,
        totalParticipants,
        pagination: {
          limit: limitNum,
          offset: offsetNum,
          hasMore,
        },
        currentUserRank,
      },
    });
  } catch (err) {
    console.error("getLeaderboard error:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};
