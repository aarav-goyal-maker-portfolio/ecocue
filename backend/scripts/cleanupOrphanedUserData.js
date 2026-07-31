// Cleanup: remove subcollection data left behind by account deletions that
// predate the recursiveDelete fix (the old deleteAccount only cleared
// gamification/onboarding/dailyLogs, so pointsLedger and events survived the
// user doc). Orphaned pointsLedger docs show up as ghost "Anonymous" entries
// on the leaderboard. Idempotent — a second run finds nothing to delete.
//
// Usage (from backend/):
//   node scripts/cleanupOrphanedUserData.js --dry-run   # list orphans only
//   node scripts/cleanupOrphanedUserData.js             # delete them

import { db } from "../src/config/firebase.js";

const dryRun = process.argv.includes("--dry-run");

async function main() {
  // listDocuments() returns refs for "missing" docs too — docs that don't
  // exist but still have subcollections underneath. Those are the orphans.
  const refs = await db.collection("users").listDocuments();
  console.log(
    `${dryRun ? "[DRY RUN] " : ""}Checking ${refs.length} user doc refs for orphans...`
  );

  let orphans = 0;
  for (let i = 0; i < refs.length; i += 100) {
    const chunk = refs.slice(i, i + 100);
    const snaps = await db.getAll(...chunk);
    for (const snap of snaps) {
      if (snap.exists) continue;
      orphans++;
      const subcols = await snap.ref.listCollections();
      const names = subcols.map((c) => c.id).join(", ") || "(none)";
      if (dryRun) {
        console.log(`  would delete users/${snap.id}  subcollections: ${names}`);
      } else {
        await db.recursiveDelete(snap.ref);
        console.log(`  deleted users/${snap.id}  subcollections: ${names}`);
      }
    }
  }

  console.log(
    `Done. ${orphans} orphaned user${orphans === 1 ? "" : "s"} ${
      dryRun ? "found" : "cleaned up"
    }.`
  );
}

main()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error("Cleanup failed:", err);
    process.exit(1);
  });
