// Canonical calendar-day helpers (one definition of "today" for the whole
// backend). A "day" is always a YYYY-MM-DD string interpreted in the user's
// IANA timezone. All math is pure string/calendar math via luxon — never
// `new Date(dateString)`, whose UTC-vs-local parsing caused the three
// conflicting "today"s this module replaces.

import { DateTime } from "luxon";

/** Real YYYY-MM-DD calendar date (rejects e.g. 2026-02-31). */
export function isValidDay(day) {
  if (typeof day !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(day)) {
    return false;
  }
  return DateTime.fromISO(day, { zone: "utc" }).isValid;
}

/** True if tz is a usable IANA timezone name (e.g. "Europe/Berlin"). */
export function isValidTimezone(tz) {
  if (typeof tz !== "string" || tz.length === 0 || tz.length > 64) {
    return false;
  }
  return DateTime.local().setZone(tz).isValid;
}

/** Today's calendar day in the given timezone (falls back to UTC). */
export function todayInTz(tz) {
  const zone = isValidTimezone(tz) ? tz : "UTC";
  return DateTime.now().setZone(zone).toISODate();
}

/** Today's calendar day for a user document ({ timezone: "Asia/Kolkata" }). */
export function todayFor(user) {
  return todayInTz(user?.timezone || "UTC");
}

/** addDays("2026-07-31", -1) === "2026-07-30" */
export function addDays(day, n) {
  return DateTime.fromISO(day, { zone: "utc" }).plus({ days: n }).toISODate();
}

/** Whole calendar days from `from` to `to`: diffDays("2026-07-30", "2026-07-31") === 1 */
export function diffDays(from, to) {
  const a = DateTime.fromISO(from, { zone: "utc" });
  const b = DateTime.fromISO(to, { zone: "utc" });
  return Math.round(b.diff(a, "days").days);
}

/** ISO week bucket for ledger/leaderboard rollups, e.g. "2026-W31". */
export function isoWeekOf(day) {
  const d = DateTime.fromISO(day, { zone: "utc" });
  return `${d.weekYear}-W${String(d.weekNumber).padStart(2, "0")}`;
}

/** Calendar month bucket, e.g. "2026-07". */
export function monthOf(day) {
  return day.slice(0, 7);
}

/** First day of the ISO week containing `day` (Monday), as YYYY-MM-DD. */
export function startOfIsoWeek(day) {
  return DateTime.fromISO(day, { zone: "utc" }).startOf("week").toISODate();
}
