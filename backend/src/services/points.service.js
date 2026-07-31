// Append-only points ledger (Design B). Every EcoPoints mutation goes through
// awardPoints with a deterministic key, so duplicate triggers — same-day
// resubmit, challenge check-in after auto-progress, request retries — are
// structural no-ops instead of double counts.
//
// Deterministic keys in use:
//   daily_log_{day}                 +1 per logged day
//   streak_badge_{badge}            streak milestone bonuses
//   challenge_day_{id}_{day}        +5 per challenge-day (check-in OR auto)
//   challenge_complete_{id}         completion bonus
//   post_{day}                      community post (first of the day)
//   referral_{uid} / referral_welcome
//   legacy_balance                  one-time backfill of pre-ledger points

import { db, admin } from "../config/firebase.js";
import { isoWeekOf, monthOf } from "../utils/day.js";

const GAMIFICATION_DEFAULTS = {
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
};

/**
 * Award points exactly once per ledger key, in a single transaction.
 *
 * If the key already exists this is a no-op ({awarded: false, points: 0}).
 * Otherwise it creates the ledger entry and updates the user's gamification
 * doc: ecoPoints, level, plus any `extraGamification` fields (which may use
 * FieldValue.increment / arrayUnion). Extra fields ride along ONLY when the
 * award actually happens.
 *
 * `day` stamps the entry with isoWeek/month buckets for period leaderboards;
 * pass null for awards that shouldn't count toward weekly/monthly boards.
 *
 * @returns {{awarded: boolean, points: number, totalPoints: number, level: number}}
 */
export async function awardPoints(
  uid,
  { key, points, reason, refId = null, day = null },
  extraGamification = {}
) {
  if (!uid || !key || !Number.isFinite(points)) {
    throw new Error(`awardPoints: bad args (uid=${uid}, key=${key}, points=${points})`);
  }

  const ledgerRef = db
    .collection("users")
    .doc(uid)
    .collection("pointsLedger")
    .doc(key);
  const gamificationRef = db
    .collection("users")
    .doc(uid)
    .collection("gamification")
    .doc("data");

  return db.runTransaction(async (tx) => {
    const [ledgerSnap, gamSnap] = await Promise.all([
      tx.get(ledgerRef),
      tx.get(gamificationRef),
    ]);

    const gamData = gamSnap.exists ? gamSnap.data() : {};
    const currentPoints = gamData.ecoPoints || 0;

    if (ledgerSnap.exists) {
      return {
        awarded: false,
        points: 0,
        totalPoints: currentPoints,
        level: gamData.level || Math.floor(currentPoints / 100) + 1,
      };
    }

    const newTotal = currentPoints + points;
    const level = Math.floor(newTotal / 100) + 1;

    tx.set(ledgerRef, {
      points,
      reason: reason || key,
      refId,
      day,
      isoWeek: day ? isoWeekOf(day) : null,
      month: day ? monthOf(day) : null,
      createdAt: new Date(),
    });

    const gamUpdate = {
      ecoPoints: newTotal,
      level,
      updatedAt: new Date(),
      ...extraGamification,
    };

    if (gamSnap.exists) {
      tx.update(gamificationRef, gamUpdate);
    } else {
      tx.set(gamificationRef, {
        ...GAMIFICATION_DEFAULTS,
        ...gamUpdate,
        createdAt: new Date(),
      });
    }

    return { awarded: true, points, totalPoints: newTotal, level };
  });
}
