// Streak as a pure function of the set of logged day IDs (Design A). Used by
// daily-log submit, the nightly sweep, the recompute migration, and the
// dashboard read — replacing three divergent reset rules.

import { addDays, diffDays } from "./day.js";

/**
 * Current streak from the user's dailyLogs doc IDs.
 *
 * A streak is the run of consecutive logged days ending at `today` or — grace
 * for "haven't logged yet today" — at yesterday. Anything older means the
 * streak is over and counts as 0. Future-dated IDs (shouldn't exist, but
 * defensive) are ignored.
 *
 * @param {string[]} logDayIds - dailyLogs document IDs (YYYY-MM-DD)
 * @param {string} today - the user's local calendar day (YYYY-MM-DD)
 * @returns {{streak: number, lastDay: string|null, startDay: string|null}}
 *   lastDay is the most recent logged day (even when streak is 0);
 *   startDay is the first day of the current streak, or null.
 */
export function computeStreak(logDayIds, today) {
  const days = [...new Set(logDayIds)]
    .filter((d) => typeof d === "string" && /^\d{4}-\d{2}-\d{2}$/.test(d))
    .filter((d) => d <= today)
    .sort();

  if (days.length === 0) {
    return { streak: 0, lastDay: null, startDay: null };
  }

  const lastDay = days[days.length - 1];
  if (diffDays(lastDay, today) > 1) {
    return { streak: 0, lastDay, startDay: null };
  }

  let streak = 1;
  for (let i = days.length - 1; i > 0; i--) {
    if (diffDays(days[i - 1], days[i]) === 1) {
      streak++;
    } else {
      break;
    }
  }

  return { streak, lastDay, startDay: addDays(lastDay, -(streak - 1)) };
}
