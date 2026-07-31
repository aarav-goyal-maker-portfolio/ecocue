// Methodology v2 — the single gateway to the emission-factor collections.
// baseline.js and dailyLog.js never touch Firestore themselves: they receive
// a `getEf` function, which in production is the one exported here (tests
// inject a fixture stub instead, so the engine runs hermetically).
//
// Two jobs (M16):
//  1. Cache: factor docs change ~never, so each (collection, docId) is read
//     from Firestore at most once per TTL instead of once per submit.
//  2. Fallback accounting: every time a lookup falls back to a hardcoded
//     default — missing doc or missing field — a counter is bumped in
//     metrics/efFallbacks. A nonzero counter for a seeded country means a
//     doc-ID mismatch or a data gap, not a silently wrong number.

import { db } from "../../config/firebase.js";
import { admin } from "../../config/firebase.js";
import { alternateDocId } from "./sanitize.js";

const CACHE_TTL_MS = 6 * 60 * 60 * 1000; // 6h
const cache = new Map(); // "collection/docId" -> { data: object|null, expires: number }

// Fallback uses are buffered in memory and flushed periodically so a busy
// endpoint can't turn one missing doc into a write storm.
const pendingFallbacks = new Map(); // "collection__docId" -> count
let flushTimer = null;
const FLUSH_INTERVAL_MS = 60 * 1000;

function scheduleFlush() {
  if (flushTimer) return;
  flushTimer = setInterval(flushFallbackCounters, FLUSH_INTERVAL_MS);
  if (typeof flushTimer.unref === "function") flushTimer.unref();
}

export async function flushFallbackCounters() {
  if (pendingFallbacks.size === 0) return;
  const update = { lastFallbackAt: new Date() };
  for (const [key, count] of pendingFallbacks) {
    update[key] = admin.firestore.FieldValue.increment(count);
  }
  pendingFallbacks.clear();
  try {
    await db.collection("metrics").doc("efFallbacks").set(update, { merge: true });
  } catch {
    // Metrics must never take down a submit.
  }
}

function countFallback(collection, docId) {
  const key = `${collection}__${docId || "empty_doc_id"}`;
  pendingFallbacks.set(key, (pendingFallbacks.get(key) || 0) + 1);
  scheduleFlush();
}

async function fetchDoc(collection, docId) {
  const cacheKey = `${collection}/${docId}`;
  const hit = cache.get(cacheKey);
  if (hit && hit.expires > Date.now()) return hit.data;

  const snap = await db.collection(collection).doc(docId).get();
  const data = snap.exists ? snap.data() : null;
  cache.set(cacheKey, { data, expires: Date.now() + CACHE_TTL_MS });
  return data;
}

/**
 * Read one numeric factor field, falling back (and counting the fallback)
 * when the doc or field is missing.
 *
 * This exact signature is the contract baseline.js/dailyLog.js depend on —
 * test stubs implement the same one.
 *
 * @param {string} collection e.g. "electricity_efs"
 * @param {string} docId e.g. "united_kingdom"
 * @param {string} field e.g. "SUM"
 * @param {number|null} fallback value to use when missing; may be null for
 *   optional lookups (caller treats null as "no data")
 * @returns {Promise<number|null>}
 */
export async function getEf(collection, docId, field, fallback) {
  if (!docId) {
    countFallback(collection, docId);
    return fallback;
  }
  const read = async (id) => {
    try {
      return await fetchDoc(collection, id);
    } catch (err) {
      // Firestore hiccup: behave exactly like a missing doc, but don't cache.
      console.error(`[efLookup] ${collection}/${id}:`, err?.message || err);
      return null;
    }
  };

  let value = (await read(docId))?.[field];

  // Second chance: some countries are spelled differently across the source
  // spreadsheets, so their doc ID varies by collection (see sanitize.js).
  if (!(typeof value === "number" && Number.isFinite(value))) {
    const alternate = alternateDocId(docId);
    if (alternate) value = (await read(alternate))?.[field];
  }

  if (typeof value === "number" && Number.isFinite(value)) return value;
  countFallback(collection, docId);
  return fallback;
}

/** Drop the cache (ops hook for after re-seeding factor collections). */
export function clearEfCache() {
  cache.clear();
}
