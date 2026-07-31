// Loud failure accounting (C17). Catch blocks that intentionally don't fail
// the request still increment a counter here, so silent breakage shows up in
// one Firestore doc (metrics/failureCounters) instead of vanishing into logs.

import { db, admin } from "../config/firebase.js";

export function countFailure(counter, err) {
  console.error(`[failure:${counter}]`, err?.message || err);
  db.collection("metrics")
    .doc("failureCounters")
    .set(
      {
        [counter]: admin.firestore.FieldValue.increment(1),
        lastFailureAt: new Date(),
        lastFailure: {
          counter,
          message: String(err?.message || err).slice(0, 500),
        },
      },
      { merge: true }
    )
    .catch(() => {
      // Metrics must never take down the caller.
    });
}
