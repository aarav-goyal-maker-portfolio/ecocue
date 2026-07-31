import { getFirestore } from "firebase-admin/firestore";
import GeminiService from "../services/gemini.service.js";
import challengeCacheService from "../services/challengeCache.service.js";
import NotificationService from "../services/notification.service.js";
import {
  advanceChallengeDay,
  CHECK_IN_POINTS,
} from "./challenges.controller.fixed.js";
import { todayFor, addDays } from "../utils/day.js";

const db = getFirestore();

export const getChallenges = async (req, res) => {
  try {
    const snapshot = await db.collection("challenges").get();
    const challenges = [];

    snapshot.forEach((doc) => {
      challenges.push({
        id: doc.id,
        ...doc.data(),
      });
    });

    res.status(200).json({
      message: "Challenges retrieved successfully",
      challenges,
    });
  } catch (err) {
    console.error("Error fetching challenges:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// Generate personalized challenges using smart caching
export const generatePersonalizedChallenges = async (req, res) => {
  const { uid } = req.user;

  try {
    // Get user's onboarding profile
    const onboardingRef = db
      .collection("users")
      .doc(uid)
      .collection("onboardingProfile")
      .doc("data");
    const onboardingDoc = await onboardingRef.get();

    if (!onboardingDoc.exists) {
      return res.status(400).json({
        error:
          "User must complete onboarding before generating personalized challenges",
      });
    }

    // Get user's current carbon footprint
    const carbonRef = db
      .collection("users")
      .doc(uid)
      .collection("carbonProfile")
      .doc("baseline");
    const carbonDoc = await carbonRef.get();

    const currentCarbonFootprint = carbonDoc.exists
      ? carbonDoc.data().totalCarbonFootprint || 20
      : 20;

    const userProfile = onboardingDoc.data();

    // Use smart caching service to get challenges
    const challengeResult = await challengeCacheService.getCachedChallenges(
      uid,
      userProfile,
      currentCarbonFootprint
    );

    return res.status(200).json({
      message: "Personalized challenges generated successfully",
      challenges: challengeResult.challenges,
      metadata: {
        fromCache: challengeResult.fromCache || false,
        cacheAge: challengeResult.cacheAge || 0,
        carbonFootprint: currentCarbonFootprint,
        generationMethod: challengeResult.fromCache ? "cached" : "ai-generated",
      },
    });
  } catch (error) {
    console.error("Error generating personalized challenges:", error);

    // Fallback to static challenges
    const fallbackChallenges = GeminiService.getFallbackChallenges();

    return res.status(200).json({
      message: "Generated fallback challenges due to error",
      challenges: fallbackChallenges.challenges,
      metadata: {
        fromCache: false,
        generationMethod: "fallback",
        error: error.message,
      },
    });
  }
};

// Refresh challenges manually (force new generation)
export const refreshPersonalizedChallenges = async (req, res) => {
  const { uid } = req.user;

  try {
    // Get user's onboarding profile
    const onboardingRef = db
      .collection("users")
      .doc(uid)
      .collection("onboardingProfile")
      .doc("data");
    const onboardingDoc = await onboardingRef.get();

    if (!onboardingDoc.exists) {
      return res.status(400).json({
        error: "User must complete onboarding before generating challenges",
      });
    }

    // Get user's current carbon footprint
    const carbonRef = db
      .collection("users")
      .doc(uid)
      .collection("carbonProfile")
      .doc("baseline");
    const carbonDoc = await carbonRef.get();

    const currentCarbonFootprint = carbonDoc.exists
      ? carbonDoc.data().totalCarbonFootprint || 20
      : 20;

    const userProfile = onboardingDoc.data();

    // Force refresh challenges
    const challengeResult = await challengeCacheService.refreshChallenges(
      uid,
      userProfile,
      currentCarbonFootprint
    );

    return res.status(200).json({
      message: "Challenges refreshed successfully",
      challenges: challengeResult.challenges,
      metadata: {
        fromCache: false,
        generationMethod: "ai-generated-fresh",
        carbonFootprint: currentCarbonFootprint,
      },
    });
  } catch (error) {
    console.error("Error refreshing challenges:", error);
    return res.status(500).json({
      error: "Failed to refresh challenges",
      details: error.message,
    });
  }
};

// Get API usage statistics (admin only)
export const getApiUsageStats = async (req, res) => {
  try {
    const stats = await challengeCacheService.getApiUsageStats();

    return res.status(200).json({
      message: "API usage statistics retrieved",
      stats: {
        ...stats,
        estimatedMonthlyCost: stats.totalApiCalls * 0.002, // Rough estimate
        cacheEfficiency:
          stats.totalUsers > 0
            ? (
                ((stats.totalUsers - stats.totalApiCalls) / stats.totalUsers) *
                100
              ).toFixed(1) + "%"
            : "N/A",
      },
    });
  } catch (error) {
    console.error("Error getting API stats:", error);
    return res.status(500).json({
      error: "Failed to get API usage statistics",
      details: error.message,
    });
  }
};

export const joinChallenge = async (req, res) => {
  const { uid } = req.user;
  const { challengeId } = req.params;

  try {
    const challengeDoc = await db
      .collection("challenges")
      .doc(challengeId)
      .get();
    if (!challengeDoc.exists) {
      return res.status(404).json({ message: "Challenge not found" });
    }

    const userChallengeDoc = await db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .doc(challengeId)
      .get();

    // An expired participation doesn't block rejoining — the old doc is
    // overwritten with a fresh run (C14: expiry marks, never deletes).
    if (
      userChallengeDoc.exists &&
      userChallengeDoc.data().status !== "expired"
    ) {
      return res
        .status(400)
        .json({ message: "Already participating in this challenge" });
    }

    const challengeData = challengeDoc.data();
    const joinedAt = new Date();
    const duration = challengeData.duration || 7; // Default to 7 days if not set
    // Calculate endDate based on when user joins + challenge duration
    const endDate = new Date(joinedAt.getTime() + duration * 24 * 60 * 60 * 1000);

    const userChallengeData = {
      challengeId,
      joinedAt,
      progress: 0,
      status: "active",
      isCompleted: false,
      completedAt: null,
      pointsEarned: 0,
      badgeEarned: null,
      challengeName: challengeData.name || "Challenge",
      challengeType: challengeData.type || "lifestyle",
      pointsAwarded: challengeData.pointsAwarded || 0,
      badgeAwarded: challengeData.badgeAwarded || null,
      criteria: challengeData.criteria || {},
      duration,
      endDate,
    };

    await db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .doc(challengeId)
      .set(userChallengeData);

    // Send notification for joining challenge (non-blocking)
    const notificationContent = NotificationService.getNotificationContent("challenge_joined", {
      challengeTitle: challengeData.name,
    });
    NotificationService.sendNotification(uid, {
      title: notificationContent.title,
      body: notificationContent.body,
      deepLink: notificationContent.deepLink,
      data: { type: "challenge_joined", challengeId },
    }).catch((err) => console.error("Failed to send challenge joined notification:", err.message));

    res.status(200).json({
      message: "Successfully joined challenge",
      challenge: userChallengeData,
    });
  } catch (err) {
    console.error("Error joining challenge:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

export const leaveChallenge = async (req, res) => {
  const { uid } = req.user;
  const { challengeId } = req.params;

  try {
    // Check if user is participating
    const userChallengeDoc = await db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .doc(challengeId)
      .get();

    if (!userChallengeDoc.exists) {
      return res
        .status(404)
        .json({ message: "Not participating in this challenge" });
    }

    const challengeData = userChallengeDoc.data();
    if (challengeData.isCompleted) {
      return res
        .status(400)
        .json({ message: "Cannot leave a completed challenge" });
    }

    // Remove user from challenge
    await db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .doc(challengeId)
      .delete();

    res.status(200).json({
      message: "Successfully left challenge",
    });
  } catch (err) {
    console.error("Error leaving challenge:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// GET /api/challenges/my-challenges - Get user's active and completed challenges
export const getMyChallenges = async (req, res) => {
  const { uid } = req.user;

  try {
    const snapshot = await db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .orderBy("joinedAt", "desc")
      .get();

    const challenges = [];
    const now = new Date();
    const expiredChallengeIds = [];

    for (const doc of snapshot.docs) {
      const userChallengeData = doc.data();

      // Already marked expired (C14) — kept for history, not shown as active.
      if (userChallengeData.status === "expired") continue;

      // Check if challenge has expired (on-demand expiration check)
      if (!userChallengeData.isCompleted) {
        const endDate = userChallengeData.endDate?.toDate
          ? userChallengeData.endDate.toDate()
          : userChallengeData.endDate
          ? new Date(userChallengeData.endDate)
          : null;

        if (endDate && endDate < now) {
          // Challenge expired - mark it (not delete) and notify user
          expiredChallengeIds.push({
            docId: doc.id,
            challengeName: userChallengeData.challengeName,
          });
          continue; // Don't include in response
        }
      }

      const mainChallengeDoc = await db
        .collection("challenges")
        .doc(userChallengeData.challengeId)
        .get();

      const mainChallengeData = mainChallengeDoc.exists
        ? mainChallengeDoc.data()
        : {};

      challenges.push({
        id: doc.id,
        ...userChallengeData,
        description:
          mainChallengeData.description || "No description available",
        difficulty: mainChallengeData.difficulty || "medium",
      });
    }

    // Mark expired challenges in the background (non-blocking). Marking
    // instead of deleting (C14) preserves history and ledger integrity.
    if (expiredChallengeIds.length > 0) {
      Promise.all(
        expiredChallengeIds.map(async ({ docId, challengeName }) => {
          await db
            .collection("users")
            .doc(uid)
            .collection("challenges")
            .doc(docId)
            .update({ status: "expired", expiredAt: new Date() });

          // Send notification
          const notificationContent = NotificationService.getNotificationContent(
            "challenge_expired",
            { challengeTitle: challengeName }
          );
          await NotificationService.sendNotification(uid, {
            title: notificationContent.title,
            body: notificationContent.body,
            deepLink: notificationContent.deepLink,
            data: { type: "challenge_expired", challengeId: docId },
          });
        })
      ).catch((err) =>
        console.error("Error cleaning up expired challenges:", err.message)
      );
    }

    const activeChallenges = challenges.filter(
      (challenge) => !challenge.isCompleted
    );
    const completedChallenges = challenges.filter(
      (challenge) => challenge.isCompleted
    );

    res.status(200).json({
      message: "User challenges retrieved successfully",
      activeChallenges,
      completedChallenges,
      totalChallenges: challenges.length,
      expiredCount: expiredChallengeIds.length,
    });
  } catch (err) {
    console.error("Error fetching user challenges:", err);
    res.status(500).json({ message: "Internal server error" });
  }
};

// Get detailed challenge progress and statistics
export const getChallengeStats = async (req, res) => {
  const { uid } = req.user;

  try {
    // Get all user challenges
    const challengesSnapshot = await db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .get();

    // Get gamification data
    const gamificationDoc = await db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data")
      .get();

    const gamificationData = gamificationDoc.exists
      ? gamificationDoc.data()
      : {
          ecoPoints: 0,
          level: 1,
          badges: [],
          totalChallengesCompleted: 0,
        };

    const challenges = [];
    let totalPointsEarned = 0;
    let completedCount = 0;
    let activeCount = 0;

    challengesSnapshot.forEach((doc) => {
      const challengeData = { id: doc.id, ...doc.data() };
      challenges.push(challengeData);

      if (challengeData.isCompleted) {
        completedCount++;
        totalPointsEarned += challengeData.pointsEarned || 0;
      } else {
        activeCount++;
      }
    });

    // Calculate completion rate
    const totalChallenges = challenges.length;
    const completionRate =
      totalChallenges > 0
        ? ((completedCount / totalChallenges) * 100).toFixed(1)
        : 0;

    // Get recent achievements (last 7 days)
    const sevenDaysAgo = new Date();
    sevenDaysAgo.setDate(sevenDaysAgo.getDate() - 7);

    const recentAchievements = challenges.filter(
      (challenge) =>
        challenge.isCompleted &&
        challenge.completedAt &&
        new Date(
          challenge.completedAt.toDate
            ? challenge.completedAt.toDate()
            : challenge.completedAt
        ) > sevenDaysAgo
    );

    res.status(200).json({
      message: "Challenge statistics retrieved successfully",
      stats: {
        totalChallenges,
        completedChallenges: completedCount,
        activeChallenges: activeCount,
        completionRate: `${completionRate}%`,
        totalPointsFromChallenges: totalPointsEarned,
        recentAchievements: recentAchievements.length,
      },
      gamification: {
        currentPoints: gamificationData.ecoPoints,
        currentLevel: gamificationData.level,
        totalBadges: gamificationData.badges.length,
        badges: gamificationData.badges,
        totalCompletedChallenges:
          gamificationData.totalChallengesCompleted || 0,
      },
      recentAchievements: recentAchievements.map((achievement) => ({
        name: achievement.challengeName,
        completedAt: achievement.completedAt,
        pointsEarned: achievement.pointsEarned,
        badgeEarned: achievement.badgeEarned,
        type: achievement.challengeType,
      })),
    });
  } catch (error) {
    console.error("Error getting challenge stats:", error);
    res.status(500).json({
      error: "Failed to get challenge statistics",
      details: error.message,
    });
  }
};

// Get detailed progress for a specific challenge
export const getChallengeProgress = async (req, res) => {
  const { uid } = req.user;
  const { challengeId } = req.params;

  try {
    const challengeDoc = await db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .doc(challengeId)
      .get();

    if (!challengeDoc.exists) {
      return res.status(404).json({
        message: "Challenge not found or user not participating",
      });
    }

    const challengeData = challengeDoc.data();
    const targetProgress = challengeData.duration || 7;
    const currentProgress = challengeData.progress || 0;
    const progressPercentage = (
      (currentProgress / targetProgress) *
      100
    ).toFixed(1);

    // Calculate days remaining
    const endDate = challengeData.endDate?.toDate
      ? challengeData.endDate.toDate()
      : new Date(challengeData.endDate);
    const today = new Date();
    const daysRemaining = Math.max(
      0,
      Math.ceil((endDate - today) / (1000 * 60 * 60 * 24))
    );

    // Get check-in history for this challenge
    const checkInsSnapshot = await db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .doc(challengeId)
      .collection("checkIns")
      .orderBy("dayNumber", "asc")
      .get();

    const checkInHistory = [];
    checkInsSnapshot.forEach((doc) => {
      checkInHistory.push({
        id: doc.id,
        ...doc.data(),
      });
    });

    // Check if user can check in today
    const todayDateStr = new Date().toISOString().split("T")[0];
    const canCheckInToday =
      !challengeData.isCompleted &&
      !checkInHistory.some((c) => c.date === todayDateStr);

    // Get recent progress (daily progress tracking) from daily logs
    const dailyLogsSnapshot = await db
      .collection("users")
      .doc(uid)
      .collection("dailyLogs")
      .where(
        "date",
        ">=",
        challengeData.joinedAt?.toDate
          ? challengeData.joinedAt.toDate().toISOString().split("T")[0]
          : challengeData.joinedAt.split("T")[0]
      )
      .orderBy("date", "desc")
      .limit(7)
      .get();

    const recentProgress = [];
    dailyLogsSnapshot.forEach((doc) => {
      recentProgress.push({
        date: doc.data().date,
        contributed: true,
      });
    });

    // Get current gamification data for the response
    const gamificationRef = db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data");
    const gamificationDoc = await gamificationRef.get();
    const gamificationData = gamificationDoc.exists
      ? gamificationDoc.data()
      : { ecoPoints: 0, level: 1, badges: [] };

    res.status(200).json({
      message: "Challenge progress retrieved successfully",
      challenge: {
        id: challengeDoc.id,
        name: challengeData.challengeName,
        description: challengeData.description,
        type: challengeData.challengeType,
        difficulty: challengeData.difficulty,
        duration: challengeData.duration || targetProgress,
        isCompleted: challengeData.isCompleted,
        completedAt: challengeData.completedAt,
        joinedAt: challengeData.joinedAt,
        endDate: challengeData.endDate,
        pointsAwarded: challengeData.pointsAwarded,
        badgeAwarded: challengeData.badgeAwarded,
      },
      progress: {
        current: currentProgress,
        target: targetProgress,
        percentage: `${progressPercentage}%`,
        daysRemaining,
        daysCompleted: currentProgress,
        lastProgressDate: challengeData.lastProgressDate,
        lastCheckInDate: challengeData.lastCheckInDate,
      },
      rewards: {
        pointsAwarded: challengeData.pointsAwarded,
        badgeAwarded: challengeData.badgeAwarded,
        pointsEarned: challengeData.pointsEarned || 0,
        badgeEarned: challengeData.badgeEarned || null,
      },
      criteria: challengeData.criteria,
      checkInHistory,
      canCheckInToday,
      recentActivity: recentProgress,
      // Include current gamification state
      gamification: {
        ecoPoints: gamificationData.ecoPoints || 0,
        level: gamificationData.level || 1,
        dailyLogStreak: gamificationData.dailyLogStreak || 0,
        communityPostStreak: gamificationData.communityPostStreak || 0,
      },
    });
  } catch (error) {
    console.error("Error getting challenge progress:", error);
    res.status(500).json({
      error: "Failed to get challenge progress",
      details: error.message,
    });
  }
};

// Get all available badges and user's earned badges
export const getBadgesInfo = async (req, res) => {
  const { uid } = req.user;

  try {
    // Get all available challenges to see all possible badges
    const allChallengesSnapshot = await db.collection("challenges").get();
    const availableBadges = [];

    allChallengesSnapshot.forEach((doc) => {
      const challengeData = doc.data();
      if (challengeData.badgeAwarded) {
        availableBadges.push({
          name: challengeData.badgeAwarded,
          challengeName: challengeData.name,
          challengeType: challengeData.type,
          difficulty: challengeData.difficulty,
          pointsRequired: challengeData.pointsAwarded,
        });
      }
    });

    // Get user's earned badges
    const gamificationDoc = await db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data")
      .get();

    const earnedBadges = gamificationDoc.exists
      ? gamificationDoc.data().badges || []
      : [];

    // Get user's completed challenges for badge details
    const completedChallengesSnapshot = await db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .where("isCompleted", "==", true)
      .get();

    const earnedBadgeDetails = [];
    completedChallengesSnapshot.forEach((doc) => {
      const challengeData = doc.data();
      if (challengeData.badgeEarned) {
        earnedBadgeDetails.push({
          name: challengeData.badgeEarned,
          challengeName: challengeData.challengeName,
          earnedAt: challengeData.completedAt,
          pointsEarned: challengeData.pointsEarned,
          challengeType: challengeData.challengeType,
        });
      }
    });

    res.status(200).json({
      message: "Badges information retrieved successfully",
      summary: {
        totalAvailableBadges: availableBadges.length,
        earnedBadges: earnedBadges.length,
        completionRate:
          availableBadges.length > 0
            ? `${((earnedBadges.length / availableBadges.length) * 100).toFixed(
                1
              )}%`
            : "0%",
      },
      availableBadges,
      earnedBadges: earnedBadgeDetails,
      unearnedBadges: availableBadges.filter(
        (badge) => !earnedBadges.includes(badge.name)
      ),
    });
  } catch (error) {
    console.error("Error getting badges info:", error);
    res.status(500).json({
      error: "Failed to get badges information",
      details: error.message,
    });
  }
};

// Seed default challenges for the system
export const seedDefaultChallenges = async (req, res) => {
  try {
    const defaultChallenges = [
      {
        challengeId: "meat_free_monday",
        name: "Meat-Free Monday",
        description: "Go vegetarian or vegan for a day!",
        type: "diet",
        difficulty: "easy",
        duration: 1,
        pointsAwarded: 20,
        badgeAwarded: "Meat-Free Master",
        criteria: {
          meatReduction: 0,
        },
        startDate: new Date(),
        endDate: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
        isPersonalized: false,
        createdAt: new Date(),
      },
      {
        challengeId: "public_transport_week",
        name: "Public Transport Week",
        description:
          "Use public transport, cycling, or walking for your daily commute for 5 days",
        type: "transport",
        difficulty: "medium",
        duration: 5,
        pointsAwarded: 40,
        badgeAwarded: "Eco Commuter",
        criteria: {
          publicTransport: true,
          carbonReduction: 20,
        },
        startDate: new Date(),
        endDate: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
        isPersonalized: false,
        createdAt: new Date(),
      },
      {
        challengeId: "energy_saver_challenge",
        name: "Energy Saver Challenge",
        description: "Reduce your electricity usage by 15% for one week",
        type: "electricity",
        difficulty: "medium",
        duration: 7,
        pointsAwarded: 35,
        badgeAwarded: "Energy Guardian",
        criteria: {
          electricityReduction: 15,
          mindfulUsage: true,
        },
        startDate: new Date(),
        endDate: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
        isPersonalized: false,
        createdAt: new Date(),
      },
      {
        challengeId: "zero_waste_warrior",
        name: "Zero Waste Warrior",
        description:
          "Practice zero waste living for 3 days - reduce, reuse, recycle everything",
        type: "lifestyle",
        difficulty: "hard",
        duration: 3,
        pointsAwarded: 50,
        badgeAwarded: "Zero Waste Champion",
        criteria: {
          wasteReduction: true,
          targetReduction: "10%",
        },
        startDate: new Date(),
        endDate: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
        isPersonalized: false,
        createdAt: new Date(),
      },
      {
        challengeId: "carbon_tracker_daily",
        name: "Daily Carbon Tracker",
        description: "Log your daily carbon footprint for 7 consecutive days",
        type: "lifestyle",
        difficulty: "easy",
        duration: 7,
        pointsAwarded: 25,
        badgeAwarded: "Data Detective",
        criteria: {
          dailyLogging: 7,
        },
        startDate: new Date(),
        endDate: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
        isPersonalized: false,
        createdAt: new Date(),
      },
    ];

    const batch = db.batch();

    for (const challenge of defaultChallenges) {
      const challengeRef = db
        .collection("challenges")
        .doc(challenge.challengeId);
      batch.set(challengeRef, challenge);
    }

    await batch.commit();

    res.status(200).json({
      message: "Default challenges seeded successfully",
      challengesCreated: defaultChallenges.length,
      challenges: defaultChallenges.map((c) => ({
        id: c.challengeId,
        name: c.name,
        type: c.type,
      })),
    });
  } catch (error) {
    console.error("Error seeding default challenges:", error);
    res.status(500).json({
      error: "Failed to seed default challenges",
      details: error.message,
    });
  }
};

// Create a new challenge (Admin only)
export const createChallenge = async (req, res) => {
  try {
    const { uid } = req.user;

    const {
      challengeId,
      name,
      description,
      type,
      difficulty = "medium",
      duration = 7,
      pointsAwarded,
      badgeAwarded,
      criteria,
      isActive = true,
    } = req.body;

    // Validate required fields
    if (
      !challengeId ||
      !name ||
      !description ||
      !type ||
      !pointsAwarded ||
      !badgeAwarded ||
      !criteria
    ) {
      return res.status(400).json({
        error:
          "Missing required fields: challengeId, name, description, type, pointsAwarded, badgeAwarded, criteria",
      });
    }

    // Check if challenge already exists
    const existingChallenge = await db
      .collection("challenges")
      .doc(challengeId)
      .get();
    if (existingChallenge.exists) {
      return res.status(400).json({
        error: "Challenge with this ID already exists",
      });
    }

    // Validate challenge type
    const validTypes = ["diet", "transport", "electricity", "lifestyle"];
    if (!validTypes.includes(type)) {
      return res.status(400).json({
        error:
          "Invalid challenge type. Must be one of: diet, transport, electricity, lifestyle",
      });
    }

    // Validate difficulty
    const validDifficulties = ["easy", "medium", "hard"];
    if (!validDifficulties.includes(difficulty)) {
      return res.status(400).json({
        error: "Invalid difficulty level. Must be one of: easy, medium, hard",
      });
    }

    const newChallenge = {
      challengeId,
      name,
      description,
      type,
      difficulty,
      duration,
      pointsAwarded,
      badgeAwarded,
      criteria,
      isActive,
      startDate: new Date(),
      endDate: new Date(Date.now() + duration * 24 * 60 * 60 * 1000),
      isPersonalized: false,
      createdAt: new Date(),
      createdBy: uid,
    };

    await db.collection("challenges").doc(challengeId).set(newChallenge);

    res.status(201).json({
      message: "Challenge created successfully",
      challenge: {
        id: challengeId,
        ...newChallenge,
      },
    });
  } catch (error) {
    console.error("Error creating challenge:", error);
    res.status(500).json({
      error: "Failed to create challenge",
      details: error.message,
    });
  }
};

// Update an existing challenge (Admin only)
export const updateChallenge = async (req, res) => {
  try {
    const { uid } = req.user;
    const { challengeId } = req.params;

    // Check if challenge exists
    const challengeRef = db.collection("challenges").doc(challengeId);
    const challengeDoc = await challengeRef.get();

    if (!challengeDoc.exists) {
      return res.status(404).json({
        error: "Challenge not found",
      });
    }

    const updateData = {};
    const allowedFields = [
      "name",
      "description",
      "type",
      "difficulty",
      "duration",
      "pointsAwarded",
      "badgeAwarded",
      "criteria",
      "isActive",
    ];

    // Only include fields that are provided in the request body
    allowedFields.forEach((field) => {
      if (req.body[field] !== undefined) {
        updateData[field] = req.body[field];
      }
    });

    // Validate type if provided
    if (updateData.type) {
      const validTypes = ["diet", "transport", "electricity", "lifestyle"];
      if (!validTypes.includes(updateData.type)) {
        return res.status(400).json({
          error:
            "Invalid challenge type. Must be one of: diet, transport, electricity, lifestyle",
        });
      }
    }

    // Validate difficulty if provided
    if (updateData.difficulty) {
      const validDifficulties = ["easy", "medium", "hard"];
      if (!validDifficulties.includes(updateData.difficulty)) {
        return res.status(400).json({
          error: "Invalid difficulty level. Must be one of: easy, medium, hard",
        });
      }
    }

    // Update the endDate if duration is changed
    if (updateData.duration) {
      const currentChallenge = challengeDoc.data();
      const startDate = currentChallenge.startDate.toDate();
      updateData.endDate = new Date(
        startDate.getTime() + updateData.duration * 24 * 60 * 60 * 1000
      );
    }

    updateData.updatedAt = new Date();
    updateData.updatedBy = uid;

    await challengeRef.update(updateData);

    // Get the updated challenge
    const updatedChallengeDoc = await challengeRef.get();
    const updatedChallenge = {
      id: challengeId,
      ...updatedChallengeDoc.data(),
    };

    res.status(200).json({
      message: "Challenge updated successfully",
      challenge: updatedChallenge,
    });
  } catch (error) {
    console.error("Error updating challenge:", error);
    res.status(500).json({
      error: "Failed to update challenge",
      details: error.message,
    });
  }
};

// Delete a challenge (Admin only)
export const deleteChallenge = async (req, res) => {
  try {
    const { uid } = req.user;
    const { challengeId } = req.params;

    // Check if challenge exists
    const challengeRef = db.collection("challenges").doc(challengeId);
    const challengeDoc = await challengeRef.get();

    if (!challengeDoc.exists) {
      return res.status(404).json({
        error: "Challenge not found",
      });
    }

    const challengeData = challengeDoc.data();

    // Check if there are any active participants
    const usersSnapshot = await db
      .collectionGroup("challenges")
      .where("challengeId", "==", challengeId)
      .where("isCompleted", "==", false)
      .get();

    if (!usersSnapshot.empty) {
      return res.status(409).json({
        error:
          "Cannot delete challenge with active participants. Please wait for all participants to complete or leave the challenge.",
        activeParticipants: usersSnapshot.size,
      });
    }

    // Delete the challenge
    await challengeRef.delete();

    res.status(200).json({
      message: "Challenge deleted successfully",
      deletedChallenge: {
        challengeId,
        name: challengeData.name,
      },
    });
  } catch (error) {
    console.error("Error deleting challenge:", error);
    res.status(500).json({
      error: "Failed to delete challenge",
      details: error.message,
    });
  }
};

/**
 * Check for expired challenges and remove them from users' active challenges.
 * Called by the scheduler daily. Users can re-join these challenges later.
 */
export const checkExpiredChallenges = async () => {
  console.log("🔄 Checking for expired challenges...");

  try {
    const now = new Date();
    let expiredCount = 0;
    let notificationsSent = 0;

    // Get all users
    const usersSnapshot = await db.collection("users").get();

    for (const userDoc of usersSnapshot.docs) {
      const uid = userDoc.id;

      // Get user's active challenges
      const challengesSnapshot = await db
        .collection("users")
        .doc(uid)
        .collection("challenges")
        .where("isCompleted", "==", false)
        .get();

      for (const challengeDoc of challengesSnapshot.docs) {
        const challengeData = challengeDoc.data();

        // Already marked — don't re-notify.
        if (challengeData.status === "expired") continue;

        const endDate = challengeData.endDate?.toDate
          ? challengeData.endDate.toDate()
          : challengeData.endDate
          ? new Date(challengeData.endDate)
          : null;

        // Skip if no endDate or not yet expired
        if (!endDate || endDate > now) {
          continue;
        }

        // Challenge has expired — mark it (C14), keep the history.
        await challengeDoc.ref.update({
          status: "expired",
          expiredAt: new Date(),
        });

        expiredCount++;

        // Send notification to user
        const notificationContent = NotificationService.getNotificationContent(
          "challenge_expired",
          { challengeTitle: challengeData.challengeName }
        );

        NotificationService.sendNotification(uid, {
          title: notificationContent.title,
          body: notificationContent.body,
          deepLink: notificationContent.deepLink,
          data: {
            type: "challenge_expired",
            challengeId: challengeDoc.id,
          },
        })
          .then((result) => {
            if (result.success) notificationsSent++;
          })
          .catch((err) =>
            console.error(
              `Failed to send expiration notification to ${uid}:`,
              err.message
            )
          );

        console.log(
          `  ⏰ Expired challenge '${challengeData.challengeName}' for user ${uid}`
        );
      }
    }

    console.log(
      `✅ Challenge expiration check complete: ${expiredCount} challenges expired, ${notificationsSent} notifications queued`
    );
    return { success: true, expiredCount, notificationsSent };
  } catch (error) {
    console.error("💥 Error checking expired challenges:", error);
    return { success: false, error: error.message };
  }
};

// POST /api/challenges/:challengeId/check-in - Daily check-in for a challenge.
// The day is the USER'S local calendar day (C4), and progress/points share
// their idempotency keys with daily-log auto-progress (C1): whichever path
// runs first counts the day; the other becomes a no-op.
export const checkInChallenge = async (req, res) => {
  const { uid } = req.user;
  const { challengeId } = req.params;
  const { note } = req.body; // Optional note for the check-in

  try {
    const userChallengeRef = db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .doc(challengeId);

    const [userChallengeDoc, userDoc] = await Promise.all([
      userChallengeRef.get(),
      db.collection("users").doc(uid).get(),
    ]);

    if (!userChallengeDoc.exists) {
      return res.status(404).json({
        success: false,
        error: "Not participating in this challenge",
      });
    }

    const challengeData = userChallengeDoc.data();

    if (challengeData.isCompleted) {
      return res.status(400).json({
        success: false,
        error: "Challenge is already completed",
      });
    }

    if (challengeData.status === "expired") {
      return res.status(400).json({
        success: false,
        error: "This challenge has expired",
      });
    }

    // The user's local calendar day (C4) — not UTC.
    const userData = userDoc.exists ? userDoc.data() : {};
    const today = todayFor(userData);

    // Day number within the challenge (from join date, for display)
    const joinedAt = challengeData.joinedAt?.toDate
      ? challengeData.joinedAt.toDate()
      : new Date(challengeData.joinedAt);
    const dayNumber =
      Math.floor((new Date() - joinedAt) / (1000 * 60 * 60 * 24)) + 1;

    const result = await advanceChallengeDay(
      uid,
      userChallengeRef,
      challengeData,
      today,
      "check_in",
      { note: note || null, dayNumber }
    );

    if (!result.advanced) {
      const existing = await userChallengeRef
        .collection("checkIns")
        .doc(today)
        .get();
      return res.status(400).json({
        success: false,
        error: "Already checked in today",
        checkIn: {
          date: today,
          ...(existing.exists ? existing.data() : {}),
        },
      });
    }

    const { progress, target, completed, pointsDelta, totalPoints, level } =
      result;
    const progressPercentage = Math.min(
      100,
      Math.round((progress / target) * 100)
    );

    // Check-in streak bookkeeping (display only — points went via the ledger)
    const gamificationRef = db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data");
    const gamificationDoc = await gamificationRef.get();
    const gamificationData = gamificationDoc.exists
      ? gamificationDoc.data()
      : {};
    const lastCheckIn = gamificationData.lastCheckInDate;
    const yesterday = addDays(today, -1);
    let streakDays = gamificationData.streakDays || 0;
    if (lastCheckIn === yesterday) {
      streakDays += 1;
    } else if (lastCheckIn !== today) {
      streakDays = 1;
    }
    await gamificationRef.set(
      {
        lastCheckInDate: today,
        streakDays,
        updatedAt: new Date(),
      },
      { merge: true }
    );

    const pointsEarnedInChallenge =
      (challengeData.pointsEarned || 0) +
      CHECK_IN_POINTS +
      (completed ? challengeData.pointsAwarded || 0 : 0);

    return res.status(200).json({
      success: true,
      message: completed
        ? "Challenge completed! Congratulations!"
        : "Check-in recorded successfully",
      checkIn: {
        id: today,
        date: today,
        dayNumber,
        checkedInAt: new Date(),
        note: note || null,
        isCompleted: true,
      },
      progress: {
        current: progress,
        target,
        percentage: progressPercentage,
        daysCompleted: progress,
        pointsEarned: pointsEarnedInChallenge, // Points earned in this challenge
        pointsAwarded: challengeData.pointsAwarded || 0, // Completion bonus available
      },
      challengeCompleted: completed,
      gamification: {
        ecoPoints: totalPoints,
        pointsDelta,
        reason: completed
          ? `Challenge completed: ${challengeData.challengeName}`
          : "Daily challenge check-in",
        level,
        streakDays,
        badgeEarned: completed ? challengeData.badgeAwarded || null : null,
      },
    });
  } catch (error) {
    console.error("Error checking in to challenge:", error);
    res.status(500).json({
      success: false,
      error: "Failed to check in",
      details: error.message,
    });
  }
};
