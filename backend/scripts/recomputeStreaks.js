// Phase 1 migration: recompute every user's daily-log streak as a pure
// function of their dailyLogs doc IDs (Design A). Idempotent — recomputing is
// deterministic, and a streakRecomputedAt marker records the run. Points are
// untouched.
//
// Usage (from backend/):
//   node scripts/recomputeStreaks.js --dry-run   # print planned changes only
//   node scripts/recomputeStreaks.js             # apply

import { db } from "../src/config/firebase.js";
import { computeStreak } from "../src/utils/streak.js";
import { todayFor } from "../src/utils/day.js";

const dryRun = process.argv.includes("--dry-run");

async function main() {
  const usersSnapshot = await db.collection("users").get();
  console.log(
    `${dryRun ? "[DRY RUN] " : ""}Recomputing streaks for ${usersSnapshot.size} users...`
  );

  let changed = 0;
  let unchanged = 0;

  for (const userDoc of usersSnapshot.docs) {
    const uid = userDoc.id;
    const userData = userDoc.data();

    const logRefs = await db
      .collection("users")
      .doc(uid)
      .collection("dailyLogs")
      .listDocuments();
    const dayIds = logRefs.map((r) => r.id);

    const today = todayFor(userData);
    const { streak, lastDay, startDay } = computeStreak(dayIds, today);

    const gamRef = db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data");
    const gamDoc = await gamRef.get();
    const current = gamDoc.exists ? gamDoc.data() : {};

    const before = `streak=${current.dailyLogStreak ?? "-"} last=${current.lastDailyLogDate ?? "-"}`;
    const after = `streak=${streak} last=${lastDay ?? "-"}`;

    if (
      (current.dailyLogStreak || 0) === streak &&
      (current.lastDailyLogDate || null) === lastDay &&
      (current.streakStartDate || null) === startDay
    ) {
      unchanged++;
      continue;
    }

    changed++;
    console.log(`  ${uid}: ${before}  ->  ${after}`);

    if (!dryRun) {
      await gamRef.set(
        {
          dailyLogStreak: streak,
          lastDailyLogDate: lastDay,
          streakStartDate: startDay,
          streakRecomputedAt: new Date(),
        },
        { merge: true }
      );
    }
  }

  console.log(
    `${dryRun ? "[DRY RUN] " : ""}Done. ${changed} users ${dryRun ? "would change" : "updated"}, ${unchanged} unchanged.`
  );
}

main()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error("recomputeStreaks failed:", err);
    process.exit(1);
  });
