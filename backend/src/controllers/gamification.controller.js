// src/controllers/gamification.controller.js

import { db } from "../config/firebase.js";

// Points configuration
export const POINTS_CONFIG = {
  DAILY_LOG: 5,
  DAILY_LOG_7_DAY_STREAK: 10,
  COMMUNITY_POST: 3,
  COMMUNITY_POST_7_DAY_STREAK: 5,
  MISSED_DAILY_LOG_PENALTY: 5,
  MISSED_DAILY_LOG_PENALTY_LONG_STREAK: 10, // Penalty if had 7+ day streak
};

// Fetch user gamification profile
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

// Update ecoPoints, level, streaks, and badges after daily log (utility function)
export const updateGamificationAfterDailyLog = async (uid, carbonFootprint) => {
  try {
    if (!uid) {
      console.error("updateGamificationAfterDailyLog error: uid is required");
      return;
    }

    const gamificationRef = db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data");
    const snapshot = await gamificationRef.get();

    let ecoPoints = 0;
    let level = 1;
    let dailyLogStreak = 0;
    let lastDailyLogDate = null;
    let streakStartDate = null;
    let badges = [];

    if (snapshot.exists) {
      const data = snapshot.data();
      ecoPoints = data.ecoPoints || 0;
      level = data.level || 1;
      dailyLogStreak = data.dailyLogStreak || 0;
      lastDailyLogDate = data.lastDailyLogDate || null;
      streakStartDate = data.streakStartDate || null;
      badges = data.badges || [];
    }

    // Calculate points based on carbon footprint reduction (simplified logic)
    const pointsEarned = Math.max(0, Math.round((5 - carbonFootprint) * 10));
    ecoPoints += pointsEarned;

    // Level up every 100 points (example logic)
    level = Math.floor(ecoPoints / 100) + 1;

    // Update streaks
    const today = new Date().toISOString().split("T")[0];
    if (lastDailyLogDate === today) {
      // Already logged today, no change
    } else if (
      lastDailyLogDate ===
      new Date(Date.now() - 86400000).toISOString().split("T")[0]
    ) {
      // Increment streak
      dailyLogStreak += 1;
      lastDailyLogDate = today;
      // Set start date if it doesn't exist (for existing streaks that didn't have start date)
      if (!streakStartDate) {
        // Calculate start date based on current streak count
        const startDateObj = new Date();
        startDateObj.setDate(startDateObj.getDate() - dailyLogStreak + 1);
        streakStartDate = startDateObj.toISOString().split("T")[0];
      }
    } else {
      // Reset streak
      dailyLogStreak = 1;
      lastDailyLogDate = today;
      streakStartDate = today;
    }

    // Update badges
    if (ecoPoints >= 100 && !badges.includes("100_points")) {
      badges.push("100_points");
    }
    if (dailyLogStreak >= 7 && !badges.includes("7_day_streak")) {
      badges.push("7_day_streak");
    }

    await gamificationRef.set(
      {
        ecoPoints,
        level,
        dailyLogStreak,
        lastDailyLogDate,
        streakStartDate,
        badges,
      },
      { merge: true }
    );

    return {
      ecoPoints,
      level,
      pointsEarned,
      streakInfo: {
        count: dailyLogStreak,
        lastDate: lastDailyLogDate,
        startDate: streakStartDate,
      },
      badges,
    };
  } catch (err) {
    console.error("updateGamificationAfterDailyLog error:", err);
    throw err;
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

// Update gamification after creating a community post (utility function)
export const updateGamificationAfterPost = async (uid) => {
  try {
    if (!uid) {
      console.error("updateGamificationAfterPost error: uid is required");
      return null;
    }

    const gamificationRef = db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data");
    const snapshot = await gamificationRef.get();

    let ecoPoints = 0;
    let level = 1;
    let communityPostStreak = 0;
    let lastPostDate = null;
    let badges = [];

    if (snapshot.exists) {
      const data = snapshot.data();
      ecoPoints = data.ecoPoints || 0;
      level = data.level || 1;
      communityPostStreak = data.communityPostStreak || 0;
      lastPostDate = data.lastPostDate || null;
      badges = data.badges || [];
    }

    const today = new Date().toISOString().split("T")[0];
    let pointsDelta = POINTS_CONFIG.COMMUNITY_POST;
    let newStreak = 1;
    let reason = "Community post!";

    if (lastPostDate) {
      const lastDate = new Date(lastPostDate + "T00:00:00");
      const todayDate = new Date(today + "T00:00:00");
      const daysDiff = Math.floor(
        (todayDate - lastDate) / (1000 * 60 * 60 * 24)
      );

      if (daysDiff === 0) {
        // Multiple posts same day - still give points but don't increase streak
        newStreak = communityPostStreak;
        reason = "Community post!";
      } else if (daysDiff === 1) {
        // Consecutive day - increase streak
        newStreak = communityPostStreak + 1;
        if (newStreak === 7) {
          pointsDelta += POINTS_CONFIG.COMMUNITY_POST_7_DAY_STREAK;
          reason = "Community post + 7-day streak bonus!";
        }
      }
      // If daysDiff > 1, streak resets to 1 (already set above)
    }

    const newEcoPoints = ecoPoints + pointsDelta;
    const newLevel = Math.floor(newEcoPoints / 100) + 1;

    // Check for streak badges
    if (newStreak === 7 && !badges.includes("7_day_post_streak")) {
      badges.push("7_day_post_streak");
    }

    await gamificationRef.set(
      {
        ecoPoints: newEcoPoints,
        level: newLevel,
        communityPostStreak: newStreak,
        lastPostDate: today,
        badges,
        updatedAt: new Date(),
      },
      { merge: true }
    );

    return {
      ecoPoints: newEcoPoints,
      pointsDelta,
      reason,
      streak: {
        communityPosting: newStreak,
      },
    };
  } catch (err) {
    console.error("updateGamificationAfterPost error:", err);
    throw err;
  }
};

// Check for broken daily log streaks and apply penalties (run via cron job)
export const checkBrokenStreaks = async () => {
  try {
    console.log("🔄 Running broken streak check...");

    const twoDaysAgo = new Date();
    twoDaysAgo.setDate(twoDaysAgo.getDate() - 2);
    const twoDaysAgoStr = twoDaysAgo.toISOString().split("T")[0];

    // Get all users with gamification data
    const usersSnapshot = await db.collectionGroup("gamification").get();

    let penalizedCount = 0;

    for (const doc of usersSnapshot.docs) {
      // Only process the "data" documents (user gamification profiles)
      if (doc.id !== "data") continue;

      const data = doc.data();
      const lastDailyLogDate = data.lastDailyLogDate;
      const dailyLogStreak = data.dailyLogStreak || 0;
      const ecoPoints = data.ecoPoints || 0;

      // Skip if no streak or already processed
      if (dailyLogStreak === 0 || !lastDailyLogDate) continue;

      // Check if last log was 2+ days ago
      if (lastDailyLogDate < twoDaysAgoStr) {
        // Calculate penalty based on streak length
        const penalty =
          dailyLogStreak >= 7
            ? POINTS_CONFIG.MISSED_DAILY_LOG_PENALTY_LONG_STREAK
            : POINTS_CONFIG.MISSED_DAILY_LOG_PENALTY;

        const newPoints = Math.max(0, ecoPoints - penalty); // Don't go negative

        await doc.ref.update({
          ecoPoints: newPoints,
          dailyLogStreak: 0,
          previousBestStreak: Math.max(
            dailyLogStreak,
            data.previousBestStreak || 0
          ),
          lastStreakBroken: new Date(),
          streakPenaltyApplied: penalty,
          updatedAt: new Date(),
        });

        penalizedCount++;
      }
    }

    console.log(`✅ Broken streak check complete. Penalized ${penalizedCount} users.`);
    return { success: true, penalizedCount };
  } catch (err) {
    console.error("checkBrokenStreaks error:", err);
    throw err;
  }
};

// API endpoint to manually trigger streak check (admin only)
export const triggerStreakCheck = async (req, res) => {
  try {
    const result = await checkBrokenStreaks();
    return res.status(200).json({
      message: "Streak check completed",
      ...result,
    });
  } catch (err) {
    console.error("triggerStreakCheck error:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// Get leaderboard data with optional time period filtering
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

    // Calculate date thresholds for filtering
    const now = new Date();
    let periodStart = null;
    let periodEnd = now;
    let periodStartStr = null;

    if (period === "weekly") {
      periodStart = new Date(now);
      periodStart.setDate(periodStart.getDate() - 7);
      periodStartStr = periodStart.toISOString().split("T")[0];
    } else if (period === "monthly") {
      periodStart = new Date(now);
      periodStart.setDate(periodStart.getDate() - 30);
      periodStartStr = periodStart.toISOString().split("T")[0];
    }

    // OPTIMIZED: Use collectionGroup to get all gamification data in ONE query
    const gamificationSnapshot = await db.collectionGroup("gamification").get();

    // Build a map of userId -> gamification data (only "data" documents)
    const gamificationMap = new Map();
    for (const doc of gamificationSnapshot.docs) {
      if (doc.id !== "data") continue;

      // Extract userId from the document path: users/{userId}/gamification/data
      const pathParts = doc.ref.path.split("/");
      const oderId = pathParts[1];
      const data = doc.data();

      // Skip users with no points
      if (!data.ecoPoints || data.ecoPoints <= 0) continue;

      // For weekly/monthly, filter by last activity
      if (periodStartStr) {
        const lastDailyLogDate = data.lastDailyLogDate || "";
        const lastPostDate = data.lastPostDate || "";
        const lastActivity = lastDailyLogDate > lastPostDate ? lastDailyLogDate : lastPostDate;

        // Skip if no recent activity in the period
        if (!lastActivity || lastActivity < periodStartStr) continue;
      }

      gamificationMap.set(oderId, data);
    }

    // Only fetch user profiles for users that have gamification data
    const userIds = Array.from(gamificationMap.keys());

    if (userIds.length === 0) {
      return res.status(200).json({
        success: true,
        data: {
          period,
          periodStart: periodStart ? periodStart.toISOString() : null,
          periodEnd: periodEnd.toISOString(),
          entries: [],
          totalParticipants: 0,
          pagination: { limit: limitNum, offset: offsetNum, hasMore: false },
          currentUserRank: null,
        },
      });
    }

    // Fetch user profiles in batches of 10 (Firestore 'in' query limit)
    const leaderboardEntries = [];
    const batchSize = 10;

    for (let i = 0; i < userIds.length; i += batchSize) {
      const batchIds = userIds.slice(i, i + batchSize);
      const usersSnapshot = await db
        .collection("users")
        .where("__name__", "in", batchIds)
        .get();

      for (const userDoc of usersSnapshot.docs) {
        const userData = userDoc.data();
        const gamificationData = gamificationMap.get(userDoc.id);

        if (!gamificationData) continue;

        leaderboardEntries.push({
          userId: userDoc.id,
          displayName: userData.name || "Anonymous",
          profilePictureUrl: userData.profilePictureUrl || null,
          ecoPoints: gamificationData.ecoPoints,
          dailyLogStreak: gamificationData.dailyLogStreak || 0,
          challengesCompleted: gamificationData.challengesCompleted || 0,
        });
      }
    }

    // Sort by ecoPoints descending
    leaderboardEntries.sort((a, b) => b.ecoPoints - a.ecoPoints);

    // Assign ranks
    leaderboardEntries.forEach((entry, index) => {
      entry.rank = index + 1;
    });

    // Find current user's rank (before pagination)
    let currentUserRank = null;
    if (includeUser === "true" && uid) {
      const userEntry = leaderboardEntries.find((e) => e.userId === uid);
      if (userEntry) {
        currentUserRank = { ...userEntry };
      }
    }

    // Apply pagination
    const totalParticipants = leaderboardEntries.length;
    const paginatedEntries = leaderboardEntries.slice(
      offsetNum,
      offsetNum + limitNum
    );
    const hasMore = offsetNum + limitNum < totalParticipants;

    return res.status(200).json({
      success: true,
      data: {
        period,
        periodStart: periodStart ? periodStart.toISOString() : null,
        periodEnd: periodEnd.toISOString(),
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
