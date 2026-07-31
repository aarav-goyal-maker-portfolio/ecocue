// Challenge auto-progress from daily-log submits (Phase 1 rewrite).
//
// - Challenge type comes from the challenge doc only (C3) — no guessing from
//   challengeId substrings, no lifestyle catch-all.
// - Criteria read BOTH the v2 dailyLogData shape (trips / electricity.ac /
//   meals.dietOverride) and the legacy dailyLogAnswers shape, and understand
//   both criteria vocabularies in the wild (seeded docs: meatReduction /
//   publicTransport / dailyLogging; generated docs: dietInput /
//   transportInput / airConditionerUsage). This is C2 — the reason diet,
//   transport and electricity challenges never progressed.
// - A day advances a challenge exactly once (C1), whether it came from a
//   manual check-in or a daily log: both paths share the checkIns/{day} doc
//   (atomic create) and the challenge_day_{id}_{day} ledger key.
// - Points flow through the ledger only: +5 per challenge-day and the
//   completion bonus via challenge_complete_{id}.

import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { awardPoints } from "../services/points.service.js";
import { countFailure } from "../utils/metrics.js";
import NotificationService from "../services/notification.service.js";

const db = getFirestore();

export const CHECK_IN_POINTS = 5;

const CAR_MODES = new Set(["car", "taxi", "ride_hailing"]);
const PUBLIC_MODES = new Set(["bus", "metro", "train", "rail", "tram"]);
const ACTIVE_MODES = new Set([
  "walk",
  "walking",
  "bike",
  "bicycle",
  "cycle",
  "cycling",
  "e_bike",
  "ebike",
  "e_scooter",
  "escooter",
]);

const num = (v, fallback) => {
  const n = Number(v);
  return Number.isFinite(n) ? n : fallback;
};

/** Legacy acUsageHours answer → approximate hours. */
function legacyAcHours(acUsageHours) {
  const map = {
    0: 0,
    none: 0,
    less_than_2: 1.5,
    "2_to_4": 3,
    "4_to_6": 5,
    "4_plus": 6,
    more_than_6: 7,
  };
  return map[acUsageHours] ?? 0;
}

/**
 * Did this daily log satisfy the challenge for its day?
 * `logDoc` is the stored daily-log document (v2: dailyLogData; v1: also has
 * dailyLogAnswers with raw client answers).
 */
export function challengeCriteriaMet(challengeData, logDoc) {
  const type = challengeData.type || challengeData.challengeType || null;
  const criteria = challengeData.criteria || {};
  const v2 = logDoc.apiVersion === 2 ? logDoc.dailyLogData : null;
  const legacy = logDoc.dailyLogAnswers || null;

  switch (type) {
    case "lifestyle":
      // Logging your day is the lifestyle signal (dailyLogging /
      // wasteReduction have no finer-grained daily-log measurement).
      return true;

    case "diet": {
      if (v2) {
        // v2 logs signal diet via the per-day override.
        const dietOverride = String(v2.meals?.dietOverride || "").toLowerCase();
        if (criteria.dietInput === "vegan") return dietOverride === "vegan";
        return dietOverride === "vegan" || dietOverride === "vegetarian";
      }
      if (legacy?.diet) {
        const meals = num(legacy.diet.totalMealsToday, 0);
        const meat = num(legacy.diet.mealsWithMeat, 0);
        if (meals <= 0) return false;
        if (criteria.dietInput === "vegan") return meat === 0;
        // Target meat share, default 0% (meat-free day).
        const target = num(
          criteria.meatReduction ??
            String(criteria.meatPercentage || "").replace(/\D/g, ""),
          0
        );
        return (meat / meals) * 100 <= target;
      }
      return false;
    }

    case "transport": {
      const wantCycling = criteria.transportInput === "cycling";
      if (v2) {
        const trips = Array.isArray(v2.trips) ? v2.trips : [];
        if (trips.length === 0) return false; // no travel signal today
        const modes = trips.map((t) => String(t.mode || "").toLowerCase());
        if (modes.some((m) => CAR_MODES.has(m))) return false;
        if (wantCycling) return modes.every((m) => ACTIVE_MODES.has(m));
        return modes.some((m) => PUBLIC_MODES.has(m) || ACTIVE_MODES.has(m));
      }
      if (legacy?.transport) {
        const mode = String(
          legacy.transport.primaryTransportMode || ""
        ).toLowerCase();
        if (wantCycling) return ACTIVE_MODES.has(mode);
        return (
          PUBLIC_MODES.has(mode) ||
          ACTIVE_MODES.has(mode) ||
          mode === "work_from_home"
        );
      }
      return false;
    }

    case "electricity": {
      const maxAcHours = num(criteria.airConditionerUsage, 4);
      if (v2) {
        const elec = v2.electricity || {};
        if (String(elec.overallLevel || "typical") === "high") return false;
        return num(elec.ac?.hours, 0) <= maxAcHours;
      }
      if (legacy?.electricity) {
        return legacyAcHours(legacy.electricity.acUsageHours) <= maxAcHours;
      }
      return false;
    }

    default:
      countFailure(
        "challenge_unknown_type",
        new Error(`challenge ${challengeData.challengeId} has type "${type}"`)
      );
      return false;
  }
}

/**
 * Advance a challenge by one day, exactly once per day, and award points via
 * the ledger. Shared by daily-log auto-progress and manual check-ins.
 *
 * @returns {{advanced: boolean, progress?: number, target?: number,
 *   completed?: boolean, pointsDelta?: number, totalPoints?: number,
 *   level?: number}}
 */
export async function advanceChallengeDay(
  uid,
  challengeRef,
  challengeData,
  day,
  source,
  checkInExtras = {}
) {
  // Atomic per-day gate: create() throws if this day already advanced the
  // challenge (via the other path or a resubmit).
  try {
    await challengeRef.collection("checkIns").doc(day).create({
      date: day,
      source,
      checkedInAt: new Date(),
      isCompleted: true,
      ...checkInExtras,
    });
  } catch (err) {
    return { advanced: false };
  }

  // Resolve target duration (challenge doc → main challenge doc → 7).
  let target = challengeData.duration;
  if (!target && challengeData.challengeId) {
    try {
      const mainDoc = await db
        .collection("challenges")
        .doc(challengeData.challengeId)
        .get();
      if (mainDoc.exists) target = mainDoc.data().duration;
    } catch (err) {
      // fall through to default
    }
  }
  if (!target) target = 7;

  const progress = (challengeData.progress || 0) + 1;
  const completed = progress >= target;
  const completionBonus = completed ? challengeData.pointsAwarded || 0 : 0;

  const updateData = {
    progress,
    lastProgressDate: day,
    lastCheckInDate: day,
    updatedAt: new Date(),
    pointsEarned: FieldValue.increment(CHECK_IN_POINTS + completionBonus),
  };
  if (completed) {
    updateData.isCompleted = true;
    updateData.status = "completed";
    updateData.completedAt = new Date();
    updateData.badgeEarned = challengeData.badgeAwarded || null;
  }
  await challengeRef.update(updateData);

  const name = challengeData.challengeName || challengeRef.id;
  const dayAward = await awardPoints(uid, {
    key: `challenge_day_${challengeRef.id}_${day}`,
    points: CHECK_IN_POINTS,
    reason: `Challenge day: ${name}`,
    refId: challengeRef.id,
    day,
  });

  let totalPoints = dayAward.totalPoints;
  let level = dayAward.level;
  let pointsDelta = dayAward.points;

  if (completed) {
    const completionAward = await awardPoints(
      uid,
      {
        key: `challenge_complete_${challengeRef.id}`,
        points: completionBonus,
        reason: `Challenge completed: ${name}`,
        refId: challengeRef.id,
        day,
      },
      {
        totalChallengesCompleted: FieldValue.increment(1),
        ...(challengeData.badgeAwarded
          ? { badges: FieldValue.arrayUnion(challengeData.badgeAwarded) }
          : {}),
      }
    );
    totalPoints = completionAward.totalPoints;
    level = completionAward.level;
    pointsDelta += completionAward.points;

    const content = NotificationService.getNotificationContent(
      "challenge_completed",
      { challengeTitle: name, points: challengeData.pointsAwarded }
    );
    NotificationService.sendNotification(uid, {
      title: content.title,
      body: content.body,
      deepLink: content.deepLink,
      data: {
        type: "challenge_completed",
        challengeId: challengeRef.id,
        pointsEarned: challengeData.pointsAwarded,
      },
    }).catch((err) =>
      console.error(
        "Failed to send challenge completed notification:",
        err.message
      )
    );
  }

  return { advanced: true, progress, target, completed, pointsDelta, totalPoints, level };
}

/**
 * Auto-progress all active challenges from a submitted daily log.
 * `opts.day` is the log's calendar day (the day the activity happened).
 */
export const updateChallengeProgressFixed = async (uid, logDoc, opts = {}) => {
  try {
    const day = opts.day || logDoc.date;
    if (!day) return { success: false, error: "No log day" };

    const challengesSnapshot = await db
      .collection("users")
      .doc(uid)
      .collection("challenges")
      .where("isCompleted", "==", false)
      .get();

    if (challengesSnapshot.empty) {
      return { success: true, updatesCount: 0, advancedChallenges: [] };
    }

    let updatesCount = 0;
    const advancedChallenges = [];

    for (const challengeDoc of challengesSnapshot.docs) {
      const challengeData = challengeDoc.data();
      if (challengeData.status === "expired") continue;

      let met = false;
      try {
        met = challengeCriteriaMet(challengeData, logDoc);
      } catch (err) {
        countFailure("challenge_criteria_eval", err);
      }
      if (!met) continue;

      const result = await advanceChallengeDay(
        uid,
        challengeDoc.ref,
        challengeData,
        day,
        "daily_log"
      );
      if (result.advanced) {
        updatesCount++;
        advancedChallenges.push({
          challengeId: challengeDoc.id,
          challengeName: challengeData.challengeName || challengeDoc.id,
          progress: result.progress,
          target: result.target,
          completed: result.completed,
        });
      }
    }

    return { success: true, updatesCount, advancedChallenges };
  } catch (err) {
    countFailure("challenge_auto_progress", err);
    return { success: false, error: err.message };
  }
};
