// Leaderboard snapshots (Design B / C20). A 15-minute cron rebuilds three
// snapshot docs — leaderboards/{all_time, weekly_{isoWeek}, monthly_{ym}} —
// so reads are one doc get instead of a full collection-group scan per
// request. Weekly/monthly are honest sums of period ledger points, not
// all-time points among the recently active.

import { db } from "../config/firebase.js";
import { todayInTz, isoWeekOf, monthOf, startOfIsoWeek } from "../utils/day.js";
import { countFailure } from "../utils/metrics.js";

const TOP_N = 100;
// Full rank map kept in the snapshot for "your rank" lookups. Capped to stay
// far below the 1 MB doc limit; users beyond the cap get rank: null.
const MAX_RANKS = 2000;

export function currentBucketIds() {
  const today = todayInTz("UTC");
  return {
    week: isoWeekOf(today),
    month: monthOf(today),
    weekStart: startOfIsoWeek(today),
    monthStart: `${monthOf(today)}-01`,
  };
}

export function snapshotDocId(period) {
  const { week, month } = currentBucketIds();
  if (period === "weekly") return `weekly_${week}`;
  if (period === "monthly") return `monthly_${month}`;
  return "all_time";
}

/**
 * Sum ledger points per user for one period bucket, via a single
 * collection-group query. Requires a collection-group index on the field
 * (see backend/firestore.indexes.json); until that exists, falls back to
 * one query per user (correct, just slower) and logs the index link loudly.
 */
async function sumPeriodPoints(field, value, allUids) {
  try {
    const snap = await db
      .collectionGroup("pointsLedger")
      .where(field, "==", value)
      .get();
    const byUid = new Map();
    snap.forEach((doc) => {
      const uid = doc.ref.path.split("/")[1];
      byUid.set(uid, (byUid.get(uid) || 0) + (doc.data().points || 0));
    });
    return byUid;
  } catch (err) {
    countFailure("leaderboard_collection_group_query", err);
    console.error(
      `[leaderboard] collection-group query on pointsLedger.${field} failed — ` +
        `probably a missing collection-group index (the Firestore error above usually ` +
        `contains a one-click creation link, or deploy backend/firestore.indexes.json). ` +
        `Falling back to per-user queries.`
    );
    const byUid = new Map();
    for (const uid of allUids) {
      const snap = await db
        .collection("users")
        .doc(uid)
        .collection("pointsLedger")
        .where(field, "==", value)
        .get();
      let sum = 0;
      snap.forEach((doc) => (sum += doc.data().points || 0));
      if (sum > 0) byUid.set(uid, sum);
    }
    return byUid;
  }
}

/** Fetch display fields for a set of uids (chunked `in` queries). */
async function fetchProfiles(uids) {
  const profiles = new Map();
  const ids = [...uids];
  for (let i = 0; i < ids.length; i += 10) {
    const batchIds = ids.slice(i, i + 10);
    const snap = await db
      .collection("users")
      .where("__name__", "in", batchIds)
      .get();
    snap.forEach((doc) => {
      const d = doc.data();
      profiles.set(doc.id, {
        displayName: d.name || "Anonymous",
        profilePictureUrl: d.profilePictureUrl || null,
      });
    });
  }
  return profiles;
}

function buildBoard(pointsByUid, gamByUid, profiles) {
  const sorted = [...pointsByUid.entries()]
    .filter(([, pts]) => pts > 0)
    .sort((a, b) => b[1] - a[1]);

  const entries = sorted.slice(0, TOP_N).map(([uid, pts], i) => {
    const gam = gamByUid.get(uid) || {};
    const profile = profiles.get(uid) || {};
    return {
      userId: uid,
      displayName: profile.displayName || "Anonymous",
      profilePictureUrl: profile.profilePictureUrl || null,
      ecoPoints: pts,
      dailyLogStreak: gam.dailyLogStreak || 0,
      challengesCompleted:
        gam.totalChallengesCompleted || gam.challengesCompleted || 0,
      rank: i + 1,
    };
  });

  const ranks = {};
  sorted.slice(0, MAX_RANKS).forEach(([uid, pts], i) => {
    ranks[uid] = { rank: i + 1, points: pts };
  });

  return { entries, ranks, totalParticipants: sorted.length };
}

/**
 * Rebuild all three snapshot docs. Called by the 15-minute cron; also invoked
 * inline once if a read finds no snapshot (first boot).
 */
export async function rebuildLeaderboards() {
  const gamSnap = await db.collectionGroup("gamification").get();

  const gamByUid = new Map();
  const allTimePoints = new Map();
  for (const doc of gamSnap.docs) {
    if (doc.id !== "data") continue;
    const uid = doc.ref.path.split("/")[1];
    const data = doc.data();
    gamByUid.set(uid, data);
    if (data.ecoPoints > 0) allTimePoints.set(uid, data.ecoPoints);
  }

  const allUids = [...gamByUid.keys()];
  const { week, month } = currentBucketIds();
  const weeklyPoints = await sumPeriodPoints("isoWeek", week, allUids);
  const monthlyPoints = await sumPeriodPoints("month", month, allUids);

  // Profiles for every uid that can appear in any top list.
  const topUids = new Set();
  for (const map of [allTimePoints, weeklyPoints, monthlyPoints]) {
    [...map.entries()]
      .sort((a, b) => b[1] - a[1])
      .slice(0, TOP_N)
      .forEach(([uid]) => topUids.add(uid));
  }
  const profiles = await fetchProfiles(topUids);

  const now = new Date();
  const boards = [
    ["all_time", buildBoard(allTimePoints, gamByUid, profiles)],
    [`weekly_${week}`, buildBoard(weeklyPoints, gamByUid, profiles)],
    [`monthly_${month}`, buildBoard(monthlyPoints, gamByUid, profiles)],
  ];

  for (const [docId, board] of boards) {
    await db
      .collection("leaderboards")
      .doc(docId)
      .set({ ...board, updatedAt: now });
  }

  return {
    success: true,
    participants: {
      allTime: allTimePoints.size,
      weekly: weeklyPoints.size,
      monthly: monthlyPoints.size,
    },
  };
}

/**
 * Read a snapshot for the API. Returns null if missing (caller may trigger a
 * rebuild and retry once).
 */
export async function getSnapshot(period) {
  const snap = await db.collection("leaderboards").doc(snapshotDocId(period)).get();
  return snap.exists ? snap.data() : null;
}
