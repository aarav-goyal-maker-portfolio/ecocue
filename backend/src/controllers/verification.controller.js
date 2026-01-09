import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { getStorage } from "firebase-admin/storage";
import GeminiService from "../services/gemini.service.js";

const db = getFirestore();
const storage = getStorage();

// Verification types for different challenge categories
const VERIFICATION_CONFIG = {
  diet: {
    type: "photo_proof",
    requiresProof: true,
    aiValidation: true,
    validationPrompt: `Analyze this food photo for a sustainability challenge verification.

IMPORTANT CHECKS:
1. Does it show a real, authentic photo of food/meal (not AI-generated, not a stock photo, not a screenshot)?
2. Is the food plant-based, vegetarian, or eco-friendly/low-carbon?

REJECT if:
- The image is AI-generated (look for artifacts, unnatural textures, inconsistent lighting)
- The image is a stock photo (watermarks, overly professional staging, generic look)
- The image is a screenshot from the internet
- No food is visible in the image
- The food is clearly not plant-based/eco-friendly (e.g., large meat portions)

Return JSON only: { "isValid": boolean, "confidence": number (0-1), "categories": string[], "reasoning": string }`,
  },
  lifestyle: {
    type: "photo_proof",
    requiresProof: true,
    aiValidation: true,
    validationPrompt: `Analyze this photo for an eco-friendly lifestyle challenge verification.

IMPORTANT CHECKS:
1. Does it show a real, authentic photo (not AI-generated, not a stock photo, not a screenshot)?
2. Does it show an eco-friendly activity or sustainable lifestyle choice?

REJECT if:
- The image is AI-generated (look for artifacts, unnatural textures, inconsistent lighting)
- The image is a stock photo (watermarks, overly professional staging, generic look)
- The image is a screenshot from the internet
- No relevant eco-friendly activity is visible

Return JSON only: { "isValid": boolean, "confidence": number (0-1), "categories": string[], "reasoning": string }`,
  },
  electricity: {
    type: "daily_log",
    requiresProof: false,
    aiValidation: false,
  },
  transport: {
    type: "self_attestation",
    requiresProof: false,
    aiValidation: false,
    streakMultiplier: 1.5,
    streakBreakPenalty: 10,
  },
  digital: {
    type: "self_attestation",
    requiresProof: false,
    aiValidation: false,
    streakMultiplier: 1.2,
    streakBreakPenalty: 5,
  },
};

// Confidence thresholds for AI validation
const VALIDATION_THRESHOLDS = {
  autoApprove: 0.7,
  manualReview: 0.5,
};

/**
 * GET /api/challenges/:challengeId/verification-status
 * Get verification requirements and status for a challenge
 */
export const getVerificationStatus = async (req, res) => {
  const { uid } = req.user;
  const { challengeId } = req.params;

  try {
    // Get user's challenge participation
    const userChallengeRef = db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .doc(challengeId);

    const userChallengeDoc = await userChallengeRef.get();

    if (!userChallengeDoc.exists) {
      return res.status(404).json({
        success: false,
        error: "Not participating in this challenge",
      });
    }

    const challengeData = userChallengeDoc.data();
    const challengeType = challengeData.challengeType || "lifestyle";
    const verificationConfig = VERIFICATION_CONFIG[challengeType] || VERIFICATION_CONFIG.lifestyle;

    // Check for pending photo validations
    const today = new Date().toISOString().split("T")[0];
    const checkInsRef = userChallengeRef.collection("checkIns");
    const todayCheckIn = await checkInsRef.doc(today).get();

    // Get streak info
    const streak = challengeData.streak || { current: 0, longest: 0 };

    // Calculate streak bonus
    let streakBonus = 0;
    if (verificationConfig.streakMultiplier && streak.current >= 3) {
      streakBonus = Math.floor((streak.current - 2) * 2); // +2 points per day after 3-day streak
    }

    res.status(200).json({
      success: true,
      verification: {
        type: verificationConfig.type,
        requiresProof: verificationConfig.requiresProof,
        aiValidation: verificationConfig.aiValidation,
      },
      canCheckIn: !todayCheckIn.exists && !challengeData.isCompleted,
      alreadyCheckedIn: todayCheckIn.exists,
      streak: {
        current: streak.current,
        longest: streak.longest,
        multiplier: verificationConfig.streakMultiplier || 1,
        bonusPoints: streakBonus,
      },
      challengeType,
    });
  } catch (error) {
    console.error("Error getting verification status:", error);
    res.status(500).json({
      success: false,
      error: "Failed to get verification status",
    });
  }
};

/**
 * POST /api/challenges/:challengeId/verify/photo
 * Upload and validate a photo for challenge verification
 */
export const uploadChallengePhoto = async (req, res) => {
  const { uid } = req.user;
  const { challengeId } = req.params;

  try {
    if (!req.file) {
      return res.status(400).json({
        success: false,
        error: "No photo provided",
      });
    }

    // Get challenge data
    const userChallengeRef = db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .doc(challengeId);

    const userChallengeDoc = await userChallengeRef.get();

    if (!userChallengeDoc.exists) {
      return res.status(404).json({
        success: false,
        error: "Not participating in this challenge",
      });
    }

    const challengeData = userChallengeDoc.data();
    const challengeType = challengeData.challengeType || "lifestyle";
    const verificationConfig = VERIFICATION_CONFIG[challengeType];

    if (!verificationConfig || verificationConfig.type !== "photo_proof") {
      return res.status(400).json({
        success: false,
        error: "This challenge does not require photo verification",
      });
    }

    // Check if already has an approved photo today (rejected photos can be retried)
    const today = new Date().toISOString().split("T")[0];
    const photosRef = db
      .collection("users")
      .doc(uid)
      .collection("challengePhotos");

    const existingApprovedPhoto = await photosRef
      .where("challengeId", "==", challengeId)
      .where("date", "==", today)
      .where("aiValidation.status", "==", "approved")
      .limit(1)
      .get();

    if (!existingApprovedPhoto.empty) {
      return res.status(400).json({
        success: false,
        error: "Already verified for today",
      });
    }

    // Upload to Firebase Storage
    const bucket = storage.bucket();
    const timestamp = Date.now();
    const fileName = `challenge_photos/${uid}/${challengeId}/${timestamp}.jpg`;
    const file = bucket.file(fileName);

    await file.save(req.file.buffer, {
      metadata: {
        contentType: req.file.mimetype,
      },
    });

    // Get download URL
    const [url] = await file.getSignedUrl({
      action: "read",
      expires: "03-01-2500",
    });

    // Create photo document
    const photoData = {
      photoId: `${challengeId}_${timestamp}`,
      challengeId,
      date: today,
      uploadedAt: FieldValue.serverTimestamp(),
      storageUrl: url,
      thumbnailUrl: url, // Could generate actual thumbnail
      verificationType: challengeType,
      aiValidation: {
        status: "pending",
        confidence: null,
        categories: [],
        response: null,
        validatedAt: null,
      },
      metadata: {
        fileSize: req.file.size,
        mimeType: req.file.mimetype,
      },
    };

    const photoRef = await photosRef.add(photoData);

    // Run AI validation synchronously and wait for result
    try {
      const validationResult = await validatePhotoWithAI(
        uid,
        photoRef.id,
        url,
        verificationConfig.validationPrompt,
        challengeId
      );

      if (validationResult.status === "approved") {
        res.status(200).json({
          success: true,
          message: "Photo verified successfully! Check-in recorded.",
          photoId: photoRef.id,
          photoUrl: url,
          validationStatus: "approved",
          confidence: validationResult.confidence,
        });
      } else {
        // Photo was rejected - return error so frontend shows failure
        res.status(400).json({
          success: false,
          error: validationResult.reasoning || "Photo verification failed. Please submit a valid photo.",
          photoId: photoRef.id,
          photoUrl: url,
          validationStatus: "rejected",
          confidence: validationResult.confidence,
        });
      }
    } catch (validationError) {
      console.error("AI validation error:", validationError);
      res.status(500).json({
        success: false,
        error: "Photo validation failed. Please try again.",
        photoId: photoRef.id,
      });
    }
  } catch (error) {
    console.error("Error uploading photo:", error);
    res.status(500).json({
      success: false,
      error: "Failed to upload photo",
    });
  }
};

/**
 * Validate photo with Gemini AI
 */
async function validatePhotoWithAI(uid, photoId, photoUrl, prompt, challengeId) {
  try {
    const photoRef = db
      .collection("users")
      .doc(uid)
      .collection("challengePhotos")
      .doc(photoId);

    // Call Gemini with the photo
    const result = await GeminiService.analyzeImage(photoUrl, prompt);

    let validationResult;
    try {
      // Try to parse JSON from the response
      const jsonMatch = result.match(/\{[\s\S]*\}/);
      if (jsonMatch) {
        validationResult = JSON.parse(jsonMatch[0]);
      } else {
        validationResult = {
          isValid: false,
          confidence: 0,
          categories: [],
          reasoning: "Could not parse AI response",
        };
      }
    } catch (parseError) {
      // Fallback: be conservative - if we can't parse JSON, check for clear positive signals
      // but also check for negative signals that would override
      const lowerResult = result.toLowerCase();
      const hasPositive = lowerResult.includes("is valid") || lowerResult.includes("shows food") || lowerResult.includes("shows a meal");
      const hasNegative = lowerResult.includes("not valid") || lowerResult.includes("no food") || lowerResult.includes("not a meal") || lowerResult.includes("no meal");

      validationResult = {
        isValid: hasPositive && !hasNegative,
        confidence: 0.3, // Low confidence for fallback parsing
        categories: [],
        reasoning: result,
      };
    }

    // Determine status based on isValid AND confidence
    let status = "rejected";
    if (validationResult.isValid) {
      if (validationResult.confidence >= VALIDATION_THRESHOLDS.autoApprove) {
        status = "approved";
      } else if (validationResult.confidence >= VALIDATION_THRESHOLDS.manualReview) {
        status = "approved"; // Auto-approve with warning for medium confidence
      }
    }
    // If isValid is false, status remains "rejected" regardless of confidence

    // Update photo document
    await photoRef.update({
      "aiValidation.status": status,
      "aiValidation.confidence": validationResult.confidence,
      "aiValidation.categories": validationResult.categories || [],
      "aiValidation.response": validationResult.reasoning,
      "aiValidation.validatedAt": FieldValue.serverTimestamp(),
    });

    // If approved, trigger check-in
    if (status === "approved") {
      await processVerifiedCheckIn(uid, challengeId, photoId);
    }

    return { status, ...validationResult };
  } catch (error) {
    console.error("AI validation error:", error);

    // Update with error status
    const photoRef = db
      .collection("users")
      .doc(uid)
      .collection("challengePhotos")
      .doc(photoId);

    await photoRef.update({
      "aiValidation.status": "error",
      "aiValidation.response": error.message,
      "aiValidation.validatedAt": FieldValue.serverTimestamp(),
    });

    throw error;
  }
}

/**
 * Process a verified check-in after photo approval
 */
async function processVerifiedCheckIn(uid, challengeId, photoId) {
  const userChallengeRef = db
    .collection("users")
    .doc(uid)
    .collection("challenges")
    .doc(challengeId);

  const userChallengeDoc = await userChallengeRef.get();
  if (!userChallengeDoc.exists) return;

  const challengeData = userChallengeDoc.data();
  const today = new Date().toISOString().split("T")[0];

  // Check if already checked in
  const checkInsRef = userChallengeRef.collection("checkIns");
  const existingCheckIn = await checkInsRef.doc(today).get();
  if (existingCheckIn.exists) return;

  // Calculate day number
  const joinedAt = challengeData.joinedAt?.toDate?.() || new Date(challengeData.joinedAt);
  const daysSinceJoined = Math.floor((new Date() - joinedAt) / (1000 * 60 * 60 * 24));
  const dayNumber = daysSinceJoined + 1;

  // Create check-in with photo reference
  const checkInData = {
    date: today,
    dayNumber,
    checkedInAt: FieldValue.serverTimestamp(),
    isCompleted: true,
    verificationType: "photo_proof",
    photoId,
    verificationStatus: "approved",
  };

  // Points per check-in
  const pointsForCheckIn = 5;

  // Update progress and accumulate points
  const currentProgress = challengeData.progress || 0;
  const newProgress = currentProgress + 1;
  const targetProgress = challengeData.duration || 7;
  const isNowCompleted = newProgress >= targetProgress;

  // Track cumulative points earned during the challenge
  const currentPointsEarned = challengeData.pointsEarned || 0;
  let newPointsEarned = currentPointsEarned + pointsForCheckIn;

  // Add completion bonus if challenge is now complete
  if (isNowCompleted) {
    const completionBonus = challengeData.pointsAwarded || 0;
    newPointsEarned += completionBonus;
  }

  const batch = db.batch();

  batch.set(checkInsRef.doc(today), checkInData);
  batch.update(userChallengeRef, {
    progress: newProgress,
    lastCheckInDate: today,
    lastProgressDate: today,
    pointsEarned: newPointsEarned, // Accumulate points with each check-in
    ...(isNowCompleted && {
      isCompleted: true,
      completedAt: FieldValue.serverTimestamp(),
      badgeEarned: challengeData.badgeAwarded || null,
    }),
  });

  await batch.commit();

  // Update gamification
  const gamificationRef = db
    .collection("users")
    .doc(uid)
    .collection("gamification")
    .doc("data");

  const gamificationDoc = await gamificationRef.get();
  const pointsToAdd = isNowCompleted ? (challengeData.pointsAwarded || 0) + pointsForCheckIn : pointsForCheckIn;

  if (gamificationDoc.exists) {
    const gamificationData = gamificationDoc.data();
    await gamificationRef.update({
      ecoPoints: (gamificationData.ecoPoints || 0) + pointsToAdd,
      updatedAt: FieldValue.serverTimestamp(),
    });
  } else {
    // Create gamification doc if it doesn't exist
    await gamificationRef.set({
      ecoPoints: pointsToAdd,
      level: 1,
      badges: [],
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
  }
}

/**
 * POST /api/challenges/:challengeId/check-in/self-attest
 * Self-attestation check-in with streak bonuses
 */
export const selfAttestCheckIn = async (req, res) => {
  const { uid } = req.user;
  const { challengeId } = req.params;
  const { attestation, note } = req.body;

  try {
    if (attestation !== true) {
      return res.status(400).json({
        success: false,
        error: "Must confirm attestation",
      });
    }

    const userChallengeRef = db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .doc(challengeId);

    const userChallengeDoc = await userChallengeRef.get();

    if (!userChallengeDoc.exists) {
      return res.status(404).json({
        success: false,
        error: "Not participating in this challenge",
      });
    }

    const challengeData = userChallengeDoc.data();
    const challengeType = challengeData.challengeType || "transport";
    const verificationConfig = VERIFICATION_CONFIG[challengeType] || VERIFICATION_CONFIG.transport;

    if (verificationConfig.type !== "self_attestation") {
      return res.status(400).json({
        success: false,
        error: "This challenge requires different verification",
      });
    }

    // Check if already checked in today
    const today = new Date().toISOString().split("T")[0];
    const checkInsRef = userChallengeRef.collection("checkIns");
    const todayCheckIn = await checkInsRef.doc(today).get();

    if (todayCheckIn.exists) {
      return res.status(400).json({
        success: false,
        error: "Already checked in today",
      });
    }

    // Calculate streak
    const streak = challengeData.streak || { current: 0, longest: 0 };
    const lastCheckIn = challengeData.lastCheckInDate;
    const yesterday = new Date();
    yesterday.setDate(yesterday.getDate() - 1);
    const yesterdayStr = yesterday.toISOString().split("T")[0];

    let newStreakCurrent = 1;
    if (lastCheckIn === yesterdayStr) {
      newStreakCurrent = streak.current + 1;
    }

    const newStreakLongest = Math.max(streak.longest, newStreakCurrent);

    // Calculate streak bonus
    let streakBonus = 0;
    if (verificationConfig.streakMultiplier && newStreakCurrent >= 3) {
      streakBonus = Math.floor((newStreakCurrent - 2) * 2);
    }

    // Calculate day number
    const joinedAt = challengeData.joinedAt?.toDate?.() || new Date(challengeData.joinedAt);
    const daysSinceJoined = Math.floor((new Date() - joinedAt) / (1000 * 60 * 60 * 24));
    const dayNumber = daysSinceJoined + 1;

    // Create check-in
    const checkInData = {
      date: today,
      dayNumber,
      checkedInAt: FieldValue.serverTimestamp(),
      note: note || null,
      isCompleted: true,
      verificationType: "self_attestation",
      attestation: true,
    };

    // Update progress
    const currentProgress = challengeData.progress || 0;
    const newProgress = currentProgress + 1;
    const targetProgress = challengeData.duration || 7;
    const progressPercentage = Math.min(100, Math.round((newProgress / targetProgress) * 100));
    const isNowCompleted = newProgress >= targetProgress;

    const basePoints = 5;
    let totalPoints = basePoints + streakBonus;
    if (isNowCompleted) {
      totalPoints += challengeData.pointsAwarded || 0;
    }

    // Track cumulative points earned during the challenge
    const currentPointsEarned = challengeData.pointsEarned || 0;
    let newPointsEarned = currentPointsEarned + basePoints + streakBonus;
    if (isNowCompleted) {
      newPointsEarned += challengeData.pointsAwarded || 0;
    }

    const batch = db.batch();

    batch.set(checkInsRef.doc(today), checkInData);
    batch.update(userChallengeRef, {
      progress: newProgress,
      lastCheckInDate: today,
      lastProgressDate: today,
      pointsEarned: newPointsEarned, // Accumulate points with each check-in
      streak: {
        current: newStreakCurrent,
        longest: newStreakLongest,
        lastCheckInDate: today,
        bonusPointsEarned: (streak.bonusPointsEarned || 0) + streakBonus,
      },
      ...(isNowCompleted && {
        isCompleted: true,
        completedAt: FieldValue.serverTimestamp(),
        badgeEarned: challengeData.badgeAwarded || null,
      }),
    });

    await batch.commit();

    // Update gamification
    const gamificationRef = db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data");

    const gamificationDoc = await gamificationRef.get();
    let newEcoPoints = totalPoints;

    if (gamificationDoc.exists) {
      const gamificationData = gamificationDoc.data();
      newEcoPoints = (gamificationData.ecoPoints || 0) + totalPoints;

      await gamificationRef.update({
        ecoPoints: newEcoPoints,
        level: Math.floor(newEcoPoints / 100) + 1,
        updatedAt: FieldValue.serverTimestamp(),
        streakDays: newStreakCurrent,
        lastCheckInDate: today,
      });
    }

    res.status(200).json({
      success: true,
      message: isNowCompleted
        ? "Challenge completed! Congratulations!"
        : "Check-in recorded successfully",
      checkIn: {
        id: today,
        ...checkInData,
        checkedInAt: new Date().toISOString(),
      },
      progress: {
        current: newProgress,
        target: targetProgress,
        percentage: progressPercentage,
        daysCompleted: newProgress,
        pointsEarned: newPointsEarned, // Current points earned in this challenge
        pointsAwarded: challengeData.pointsAwarded || 0, // Total points possible (completion bonus)
      },
      streak: {
        current: newStreakCurrent,
        longest: newStreakLongest,
        bonusPoints: streakBonus,
      },
      challengeCompleted: isNowCompleted,
      gamification: {
        ecoPoints: newEcoPoints,
        pointsDelta: totalPoints,
        streakBonus,
      },
    });
  } catch (error) {
    console.error("Error in self-attest check-in:", error);
    res.status(500).json({
      success: false,
      error: "Failed to record check-in",
    });
  }
};

/**
 * GET /api/challenges/:challengeId/photos
 * Get all verification photos for a challenge
 */
export const getChallengePhotos = async (req, res) => {
  const { uid } = req.user;
  const { challengeId } = req.params;

  try {
    const photosRef = db
      .collection("users")
      .doc(uid)
      .collection("challengePhotos");

    const snapshot = await photosRef
      .where("challengeId", "==", challengeId)
      .orderBy("uploadedAt", "desc")
      .limit(30)
      .get();

    const photos = [];
    snapshot.forEach((doc) => {
      photos.push({
        id: doc.id,
        ...doc.data(),
      });
    });

    res.status(200).json({
      success: true,
      photos,
    });
  } catch (error) {
    console.error("Error getting challenge photos:", error);
    res.status(500).json({
      success: false,
      error: "Failed to get photos",
    });
  }
};

/**
 * GET /api/challenges/:challengeId/participants
 * Get participants for a challenge with their progress
 */
export const getChallengeParticipants = async (req, res) => {
  const { challengeId } = req.params;
  const { limit = 20 } = req.query;

  try {
    // Get all users who have this challenge
    const usersRef = db.collection("users");
    const usersSnapshot = await usersRef.limit(100).get();

    const participants = [];

    for (const userDoc of usersSnapshot.docs) {
      const challengeRef = userDoc.ref.collection("challenges").doc(challengeId);
      const challengeDoc = await challengeRef.get();

      if (challengeDoc.exists) {
        const challengeData = challengeDoc.data();
        const userData = userDoc.data();

        participants.push({
          odid: userDoc.id,
          displayName: userData.displayName || userData.name || "Anonymous",
          profilePicture: userData.profilePicture || userData.photoURL || null,
          progress: challengeData.progress || 0,
          duration: challengeData.duration || 7,
          progressPercentage: Math.round(
            ((challengeData.progress || 0) / (challengeData.duration || 7)) * 100
          ),
          isCompleted: challengeData.isCompleted || false,
          joinedAt: challengeData.joinedAt,
          streak: challengeData.streak?.current || 0,
        });
      }
    }

    // Sort by progress percentage descending
    participants.sort((a, b) => b.progressPercentage - a.progressPercentage);

    res.status(200).json({
      success: true,
      totalParticipants: participants.length,
      participants: participants.slice(0, parseInt(limit)),
    });
  } catch (error) {
    console.error("Error getting challenge participants:", error);
    res.status(500).json({
      success: false,
      error: "Failed to get participants",
    });
  }
};

/**
 * GET /api/challenges/:challengeId/leaderboard
 * Get leaderboard for a specific challenge
 */
export const getChallengeLeaderboard = async (req, res) => {
  const { uid } = req.user;
  const { challengeId } = req.params;
  const { limit = 10 } = req.query;

  try {
    // Get all users who have this challenge
    const usersRef = db.collection("users");
    const usersSnapshot = await usersRef.limit(200).get();

    const leaderboard = [];
    let currentUserEntry = null;
    let currentUserRank = null;

    for (const userDoc of usersSnapshot.docs) {
      const challengeRef = userDoc.ref.collection("challenges").doc(challengeId);
      const challengeDoc = await challengeRef.get();

      if (challengeDoc.exists) {
        const challengeData = challengeDoc.data();
        const userData = userDoc.data();

        // Get gamification for total points
        const gamificationRef = userDoc.ref.collection("gamification").doc("data");
        const gamificationDoc = await gamificationRef.get();
        const gamificationData = gamificationDoc.exists ? gamificationDoc.data() : {};

        const entry = {
          uid: userDoc.id,
          displayName: userData.displayName || userData.name || "Anonymous",
          profilePicture: userData.profilePicture || userData.photoURL || null,
          progress: challengeData.progress || 0,
          duration: challengeData.duration || 7,
          progressPercentage: Math.round(
            ((challengeData.progress || 0) / (challengeData.duration || 7)) * 100
          ),
          pointsEarned: challengeData.pointsEarned || 0,
          isCompleted: challengeData.isCompleted || false,
          streak: challengeData.streak?.current || 0,
          totalEcoPoints: gamificationData.ecoPoints || 0,
          isCurrentUser: userDoc.id === uid,
        };

        leaderboard.push(entry);

        if (userDoc.id === uid) {
          currentUserEntry = entry;
        }
      }
    }

    // Sort by progress percentage, then by streak, then by completion
    leaderboard.sort((a, b) => {
      if (a.isCompleted !== b.isCompleted) {
        return b.isCompleted ? 1 : -1;
      }
      if (a.progressPercentage !== b.progressPercentage) {
        return b.progressPercentage - a.progressPercentage;
      }
      if (a.streak !== b.streak) {
        return b.streak - a.streak;
      }
      return b.totalEcoPoints - a.totalEcoPoints;
    });

    // Assign ranks
    leaderboard.forEach((entry, index) => {
      entry.rank = index + 1;
      if (entry.isCurrentUser) {
        currentUserRank = index + 1;
      }
    });

    // Get top entries
    const topEntries = leaderboard.slice(0, parseInt(limit));

    // If current user not in top, add them separately
    if (currentUserEntry && currentUserRank > parseInt(limit)) {
      currentUserEntry.rank = currentUserRank;
    }

    res.status(200).json({
      success: true,
      totalParticipants: leaderboard.length,
      leaderboard: topEntries,
      currentUser: currentUserEntry
        ? {
            ...currentUserEntry,
            rank: currentUserRank,
          }
        : null,
    });
  } catch (error) {
    console.error("Error getting challenge leaderboard:", error);
    res.status(500).json({
      success: false,
      error: "Failed to get leaderboard",
    });
  }
};
