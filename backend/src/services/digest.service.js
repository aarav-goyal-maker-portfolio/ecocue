// Weekly digest (Phase 5): every Sunday evening in the user's own timezone,
// summarize their week — average vs last week, best day, biggest source —
// into users/{uid}/digests/{isoWeek}, then send one kind notification.
// Idempotent by construction: the digest doc's existence is the send guard.

import { DateTime } from "luxon";
import { db } from "../config/firebase.js";
import {
  todayInTz,
  addDays,
  isoWeekOf,
  startOfIsoWeek,
} from "../utils/day.js";
import NotificationService from "./notification.service.js";
import { countFailure } from "../utils/metrics.js";

const DIGEST_LOCAL_HOUR = 18; // Sunday 18:00–18:59 local

const CATEGORY_LABELS = {
  transport: "Transport",
  electricity: "Electricity",
  homeFuels: "Home fuels",
  food: "Food",
  flights: "Flights",
  hotels: "Hotels",
  water: "Water",
};

function topCategoryOf(logs) {
  const sums = {};
  for (const log of logs) {
    const breakdown = log.carbonBreakdown || {};
    for (const key of Object.keys(CATEGORY_LABELS)) {
      const v = breakdown[key];
      if (typeof v === "number" && v > 0) sums[key] = (sums[key] || 0) + v;
    }
  }
  let top = null;
  for (const [key, kg] of Object.entries(sums)) {
    if (!top || kg > top.kg) top = { key, kg };
  }
  return top;
}

function avgOf(logs) {
  const vals = logs
    .map((l) => l.calculatedDailyCarbonFootprint)
    .filter((v) => typeof v === "number" && v > 0);
  if (vals.length === 0) return null;
  return vals.reduce((a, b) => a + b, 0) / vals.length;
}

/**
 * Run hourly. For each user whose local time is Sunday during the digest
 * hour, compute + store this ISO week's digest (Mon–today) and notify.
 */
export async function sendWeeklyDigests() {
  const usersSnap = await db.collection("users").get();
  let sent = 0;
  let skipped = 0;

  for (const userDoc of usersSnap.docs) {
    try {
      const userData = userDoc.data();
      const tz = userData.timezone || "UTC";
      const local = DateTime.now().setZone(
        DateTime.local().setZone(tz).isValid ? tz : "UTC"
      );
      if (local.weekday !== 7 || local.hour !== DIGEST_LOCAL_HOUR) continue;

      const uid = userDoc.id;
      const today = todayInTz(tz);
      const isoWeek = isoWeekOf(today);
      const digestRef = db
        .collection("users")
        .doc(uid)
        .collection("digests")
        .doc(isoWeek);

      if ((await digestRef.get()).exists) continue; // already sent

      const weekStart = startOfIsoWeek(today);
      const prevWeekStart = addDays(weekStart, -7);

      const logsSnap = await db
        .collection("users")
        .doc(uid)
        .collection("dailyLogs")
        .where("date", ">=", prevWeekStart)
        .get();

      const thisWeek = [];
      const prevWeek = [];
      logsSnap.forEach((doc) => {
        const data = doc.data();
        if (!data.date) return;
        if (data.date >= weekStart) thisWeek.push(data);
        else prevWeek.push(data);
      });

      if (thisWeek.length === 0) {
        skipped++;
        continue; // nothing to digest — no guilt-trip notifications
      }

      const avg = avgOf(thisWeek);
      const prevAvg = avgOf(prevWeek);
      const deltaPct =
        avg !== null && prevAvg !== null && prevAvg > 0
          ? ((avg - prevAvg) / prevAvg) * 100
          : null;

      let bestDay = null;
      for (const log of thisWeek) {
        const v = log.calculatedDailyCarbonFootprint;
        if (typeof v === "number" && v > 0 && (!bestDay || v < bestDay.kg)) {
          bestDay = { date: log.date, kg: v };
        }
      }

      const top = topCategoryOf(thisWeek);
      const insight = top
        ? `${CATEGORY_LABELS[top.key]} was your biggest source this week (${top.kg.toFixed(1)} kg).`
        : null;

      const round1 = (n) => (n === null ? null : Math.round(n * 10) / 10);
      await digestRef.set({
        isoWeek,
        weekStart,
        daysLogged: thisWeek.length,
        avgKg: round1(avg),
        prevAvgKg: round1(prevAvg),
        deltaPct: round1(deltaPct),
        bestDay: bestDay?.date || null,
        bestDayKg: round1(bestDay?.kg ?? null),
        topCategory: top?.key || null,
        topCategoryKg: round1(top?.kg ?? null),
        insight,
        seen: false,
        createdAt: new Date(),
      });

      const prefs = userData.notificationPreferences || {};
      if (
        prefs.enabled !== false &&
        prefs.weeklyDigest !== false &&
        userData.fcmToken
      ) {
        const deltaText =
          deltaPct !== null
            ? deltaPct <= 0
              ? `, ${Math.abs(Math.round(deltaPct))}% lower than last week`
              : `, ${Math.round(deltaPct)}% higher than last week`
            : "";
        NotificationService.sendNotification(uid, {
          title: "Your week in carbon 🌍",
          body: `You averaged ${round1(avg)} kg/day across ${thisWeek.length} logged day${thisWeek.length === 1 ? "" : "s"}${deltaText}.`,
          deepLink: "/dashboard",
          data: { type: "weekly_digest", isoWeek },
        }).catch(() => {});
      }
      sent++;
    } catch (err) {
      countFailure("weekly_digest_user", err);
    }
  }

  return { success: true, sent, skipped };
}

/** Latest digest for the in-app dashboard card. */
export async function getLatestDigest(uid) {
  const snap = await db
    .collection("users")
    .doc(uid)
    .collection("digests")
    .orderBy("createdAt", "desc")
    .limit(1)
    .get();
  if (snap.empty) return null;
  const data = snap.docs[0].data();
  return {
    ...data,
    createdAt: data.createdAt?.toDate?.()?.toISOString?.() || null,
  };
}
