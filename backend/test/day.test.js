import { test } from "node:test";
import assert from "node:assert/strict";
import {
  isValidDay,
  isValidTimezone,
  todayInTz,
  addDays,
  diffDays,
  isoWeekOf,
  monthOf,
  startOfIsoWeek,
} from "../src/utils/day.js";

test("isValidDay accepts real calendar dates only", () => {
  assert.equal(isValidDay("2026-07-31"), true);
  assert.equal(isValidDay("2024-02-29"), true); // leap day
  assert.equal(isValidDay("2026-02-31"), false); // not a real date
  assert.equal(isValidDay("2026-13-01"), false);
  assert.equal(isValidDay("26-07-31"), false);
  assert.equal(isValidDay("2026-7-31"), false);
  assert.equal(isValidDay("2026-07-31T00:00:00Z"), false);
  assert.equal(isValidDay(null), false);
  assert.equal(isValidDay(20260731), false);
});

test("isValidTimezone accepts IANA names, rejects junk", () => {
  assert.equal(isValidTimezone("Europe/Berlin"), true);
  assert.equal(isValidTimezone("Asia/Kolkata"), true);
  assert.equal(isValidTimezone("UTC"), true);
  assert.equal(isValidTimezone("Not/AZone"), false);
  assert.equal(isValidTimezone(""), false);
  assert.equal(isValidTimezone(null), false);
});

test("todayInTz differs across the date line and falls back to UTC", () => {
  const kiribati = todayInTz("Pacific/Kiritimati"); // UTC+14
  const samoa = todayInTz("Pacific/Pago_Pago"); // UTC-11
  // These zones are 25h apart, so they can never agree on the calendar day
  assert.notEqual(kiribati, samoa);
  assert.equal(todayInTz("garbage"), todayInTz("UTC"));
});

test("addDays / diffDays are pure calendar math", () => {
  assert.equal(addDays("2026-07-31", 1), "2026-08-01");
  assert.equal(addDays("2026-03-01", -1), "2026-02-28");
  assert.equal(addDays("2024-03-01", -1), "2024-02-29");
  assert.equal(diffDays("2026-07-30", "2026-07-31"), 1);
  assert.equal(diffDays("2026-07-31", "2026-07-30"), -1);
  assert.equal(diffDays("2026-07-31", "2026-07-31"), 0);
  // Across a DST change the day difference is still whole days
  assert.equal(diffDays("2026-03-28", "2026-03-30"), 2);
});

test("period buckets", () => {
  assert.equal(monthOf("2026-07-31"), "2026-07");
  assert.equal(isoWeekOf("2026-07-31"), "2026-W31");
  // ISO week years differ from calendar years at the boundary
  assert.equal(isoWeekOf("2027-01-01"), "2026-W53");
  assert.equal(startOfIsoWeek("2026-07-31"), "2026-07-27"); // Friday -> Monday
});
