import { test } from "node:test";
import assert from "node:assert/strict";
import { computeStreak } from "../src/utils/streak.js";

const TODAY = "2026-07-31";

test("no logs -> no streak", () => {
  assert.deepEqual(computeStreak([], TODAY), {
    streak: 0,
    lastDay: null,
    startDay: null,
  });
});

test("logged today only", () => {
  assert.deepEqual(computeStreak(["2026-07-31"], TODAY), {
    streak: 1,
    lastDay: "2026-07-31",
    startDay: "2026-07-31",
  });
});

test("consecutive run ending today", () => {
  const days = ["2026-07-28", "2026-07-29", "2026-07-30", "2026-07-31"];
  assert.deepEqual(computeStreak(days, TODAY), {
    streak: 4,
    lastDay: "2026-07-31",
    startDay: "2026-07-28",
  });
});

test("grace: run ending yesterday still counts", () => {
  const days = ["2026-07-29", "2026-07-30"];
  assert.deepEqual(computeStreak(days, TODAY), {
    streak: 2,
    lastDay: "2026-07-30",
    startDay: "2026-07-29",
  });
});

test("two-day gap kills the streak", () => {
  const days = ["2026-07-27", "2026-07-28", "2026-07-29"];
  assert.deepEqual(computeStreak(days, TODAY), {
    streak: 0,
    lastDay: "2026-07-29",
    startDay: null,
  });
});

test("gap in the middle: only the trailing run counts", () => {
  const days = ["2026-07-20", "2026-07-21", "2026-07-30", "2026-07-31"];
  assert.equal(computeStreak(days, TODAY).streak, 2);
});

test("unsorted input, duplicates, and junk are handled", () => {
  const days = [
    "2026-07-31",
    "2026-07-30",
    "2026-07-30", // duplicate
    "not-a-date",
    null,
    "2026-08-15", // future relative to today — ignored
  ];
  assert.deepEqual(computeStreak(days, TODAY), {
    streak: 2,
    lastDay: "2026-07-31",
    startDay: "2026-07-30",
  });
});

test("backfilling yesterday extends an existing run", () => {
  // User logged the 29th and today, then backfills the 30th
  const before = computeStreak(["2026-07-29", "2026-07-31"], TODAY);
  assert.equal(before.streak, 1);
  const after = computeStreak(
    ["2026-07-29", "2026-07-30", "2026-07-31"],
    TODAY
  );
  assert.equal(after.streak, 3);
});

test("resubmitting the same day changes nothing", () => {
  const days = ["2026-07-30", "2026-07-31"];
  const a = computeStreak(days, TODAY);
  const b = computeStreak([...days, "2026-07-31"], TODAY);
  assert.deepEqual(a, b);
});

test("month boundary", () => {
  const days = ["2026-07-30", "2026-07-31", "2026-08-01"];
  assert.deepEqual(computeStreak(days, "2026-08-01"), {
    streak: 3,
    lastDay: "2026-08-01",
    startDay: "2026-07-30",
  });
});
