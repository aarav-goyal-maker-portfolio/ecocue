// Phase 1 migration: seed one legacy_balance ledger entry per user so the
// ledger's total equals the ecoPoints users already see — displayed totals
// don't move. Idempotent: the deterministic legacy_balance key is only
// created once, and the amount is computed as (current ecoPoints - points
// already in the ledger), so running late or twice can't double-count.
//
// Usage (from backend/):
//   node scripts/backfillLedgerBaseline.js --dry-run
//   node scripts/backfillLedgerBaseline.js

import { db } from "../src/config/firebase.js";

const dryRun = process.argv.includes("--dry-run");

async function main() {
  const usersSnapshot = await db.collection("users").get();
  console.log(
    `${dryRun ? "[DRY RUN] " : ""}Backfilling ledger baselines for ${usersSnapshot.size} users...`
  );

  let seeded = 0;
  let skipped = 0;

  for (const userDoc of usersSnapshot.docs) {
    const uid = userDoc.id;

    const gamDoc = await db
      .collection("users")
      .doc(uid)
      .collection("gamification")
      .doc("data")
      .get();
    const ecoPoints = gamDoc.exists ? gamDoc.data().ecoPoints || 0 : 0;
    if (ecoPoints <= 0) {
      skipped++;
      continue;
    }

    const ledgerRef = db
      .collection("users")
      .doc(uid)
      .collection("pointsLedger");

    const legacyDoc = await ledgerRef.doc("legacy_balance").get();
    if (legacyDoc.exists) {
      skipped++;
      continue;
    }

    // Whatever the ledger already explains stays out of the baseline.
    const existing = await ledgerRef.get();
    let ledgerSum = 0;
    existing.forEach((doc) => (ledgerSum += doc.data().points || 0));

    const legacyPoints = ecoPoints - ledgerSum;
    if (legacyPoints <= 0) {
      skipped++;
      continue;
    }

    seeded++;
    console.log(`  ${uid}: legacy_balance = ${legacyPoints} (ecoPoints=${ecoPoints}, ledger=${ledgerSum})`);

    if (!dryRun) {
      await ledgerRef.doc("legacy_balance").create({
        points: legacyPoints,
        reason: "legacy_balance",
        refId: null,
        day: null,
        // No period buckets: pre-ledger history shouldn't inflate weekly or
        // monthly leaderboards.
        isoWeek: null,
        month: null,
        createdAt: new Date(),
      });
    }
  }

  console.log(
    `${dryRun ? "[DRY RUN] " : ""}Done. ${seeded} baselines ${dryRun ? "would be seeded" : "seeded"}, ${skipped} skipped.`
  );
}

main()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error("backfillLedgerBaseline failed:", err);
    process.exit(1);
  });
