// Methodology v2 golden fixtures. The engine takes an injected getEf, so
// these run hermetically — no Firebase credentials, no network. The stub
// records every fallback use, letting tests assert that seeded countries
// never fall back (the metrics/efFallbacks "counter stays zero" guarantee).

import test from "node:test";
import assert from "node:assert/strict";

import {
  computeBaseline,
  buildCountryComparison,
  buildVerdict,
} from "../src/services/carbon/baseline.js";
import { computeDailyLog } from "../src/services/carbon/dailyLog.js";
import {
  countryDocId,
  alternateDocId,
  clampOccupancy,
  sanitizeDiet,
  normalizeFuelUse,
  buildProfileFromSurvey,
} from "../src/services/carbon/sanitize.js";

// ---------------------------------------------------------------------------
// Fixture EF table + stub lookup
// ---------------------------------------------------------------------------

const EF_DOCS = {
  "electricity_efs/united_kingdom": { SUM: 0.2 },
  "electricity_efs/c_te_d_ivoire": { SUM: 0.45 },
  "fuel_efs/natural_gas_kwh_net_cv": { WTW_kgCO2e: 0.183 },
  "fuel_efs/lpg_litres": { WTW_kgCO2e: 1.55 },
  "car_mileage_efs/petrol_10_15": { WTW_kgCO2e_per_vehicle_km: 0.192 },
  "car_mileage_efs/petrol_over_25": { WTW_kgCO2e_per_vehicle_km: 0.11 },
  "transport_car_efs/united_kingdom_car_battery_ev": { EF_kgCO2e_per_unit: 0.048 },
  // combustion modes are seeded once, globally (master sheet Country="Global")
  "transport_car_efs/global_taxi_ride_hailing": { EF_kgCO2e_per_unit: 0.169143 },
  "transport_car_efs/global_motorbike_petrol": { EF_kgCO2e_per_unit: 0.1036 },
  "transport_bus_efs/global_city_bus_diesel": { EF_kgCO2e_per_unit: 0.11 },
  "transport_rail_efs/united_kingdom_metro_subway_electric": { EF_kgCO2e_per_unit: 0.028 },
  "transport_rail_efs/united_kingdom_national_intercity_rail_electric": { EF_kgCO2e_per_unit: 0.035 },
  "flight_efs/short_haul_economy": { EF_kgCO2e_per_avg_flight: 246 },
  "flight_efs/long_haul_economy": { EF_kgCO2e_per_avg_flight: 1954 },
  "food_efs/high_meat": { EF_kgCO2e_per_day: 7.19 },
  "food_efs/vegetarian": { EF_kgCO2e_per_day: 3.81 },
  "food_efs/vegan": { EF_kgCO2e_per_day: 2.89 },
  "water_efs/water_supply": { kgCO2e: 0.1913 },
  "water_efs/water_treatment": { kgCO2e: 0.17088 },
  "hotel_efs/united_kingdom": { kgCO2e_per_room_night: 13.9 },
  "ac_estimation_factors/2_16": { kWh_per_hour_full_load: 1.5 },
  "appliance_kwh_defaults/washing_machine_eco_40_60": { typical_kWh: 0.9 },
  "country_co2e_averages/united_kingdom": { avgKgCO2ePerDay: 12.9 },
  "country_co2e_averages/c_te_d_ivoire": { avgKgCO2ePerDay: 1.8 },
};

function makeGetEf(docs = EF_DOCS) {
  const fallbacks = [];
  const getEf = async (collection, docId, field, fallback) => {
    const value = docs[`${collection}/${docId}`]?.[field];
    if (typeof value === "number" && Number.isFinite(value)) return value;
    fallbacks.push(`${collection}/${docId}`);
    return fallback;
  };
  getEf.fallbacks = fallbacks;
  return getEf;
}

const near = (actual, expected, tolerance = 0.005) =>
  assert.ok(
    Math.abs(actual - expected) < tolerance,
    `expected ~${expected}, got ${actual}`
  );

// UK household of 2: petrol car commuter, gas heating, meat eater, 3 flights
// a year, 10 hotel nights, average gadgets and wardrobe.
const UK_SURVEY = {
  householdSize: 2,
  country: "United Kingdom",
  electricityKwhMonth: 300,
  homeFuelsEnabled: "yes_fuels",
  selectedFuels: ["natural_gas"],
  gasUsage: { value: 100, unit: "kwh" },
  primaryMode: "car",
  carFuelType: "petrol",
  mileageBracket: "10_15",
  distanceRange: "16_30",
  occupancy: 1,
  dietCategory: "high_meat",
  mealsPerDay: 3,
  flightsPerYear: { short_haul: { Economy: 2 }, long_haul: { Economy: 1 } },
  hotelNightsPerYear: 10,
  hotelRoomOccupancy: 2,
  waterUsage: { value: 10, unit: "m3" },
  devices: {
    smartphone: { count: 1, replaceYears: 3 },
    laptop: { count: 1, replaceYears: 4 },
    tv: { count: 1, replaceYears: 8 },
  },
  clothing: {
    tshirts: { count: 10, period: "yearly" },
    jeans: { count: 2, period: "yearly" },
    shoes: { count: 2, period: "yearly" },
  },
};

const ukProfile = () => buildProfileFromSurvey(UK_SURVEY, "United Kingdom");

// ---------------------------------------------------------------------------
// Baseline
// ---------------------------------------------------------------------------

test("UK baseline: per-category golden numbers", async () => {
  const getEf = makeGetEf();
  const b = await computeBaseline(ukProfile(), getEf);

  near(b.comparableDaily.breakdown.electricity, 0.987); // 300/30.4/2 × 0.2
  near(b.comparableDaily.breakdown.homeFuels, 0.301); // 100 kWh gas /30.4 × 0.183 / 2
  near(b.comparableDaily.breakdown.transport, 4.416); // 23 km × 0.192 / occ 1
  near(b.comparableDaily.breakdown.food, 7.19);
  near(b.comparableDaily.breakdown.water, 0.06); // 10/30.4/2 × 0.36218
  near(b.comparableDaily.total, 12.95, 0.01);
  near(b.foodPerMeal, 2.397); // 7.19 / 3 — fixed reference, not user's meals/day

  // Legacy shape stays byte-compatible for 3.6.1
  assert.deepEqual(Object.keys(b.breakdown), [
    "electricity",
    "homeFuels",
    "transport",
    "flights",
    "food",
    "lifestyle",
  ]);
  near(b.breakdown.flights, 6.701); // (2×246 + 1954)/365
  near(b.breakdown.lifestyle, 0.953, 0.01); // devices+hotels+clothing amortized + water
  near(b.totalCarbonFootprint, 20.55, 0.02);
  assert.equal(b.category, "High");
  assert.equal(b.methodologyVersion, 2);

  // Annual estimate: daily habits ×365 + yearly events + embodied
  near(b.annualEstimate.breakdown.flightsKg, 2446, 0.5);
  near(b.annualEstimate.breakdown.hotelsKg, 69.5, 0.1); // 10 nights ×13.9 /2 people
  near(b.annualEstimate.breakdown.devicesKg, 111.58, 0.1); // 55/3+198/4+350/8 (TV=350, not 1502)
  near(b.annualEstimate.breakdown.clothingKg, 145.08, 0.1);
  near(b.annualEstimate.totalTonnes, 7.5, 0.05);

  // Seeded lookups: no fallback for any EF this profile touches
  assert.deepEqual(getEf.fallbacks, []);
});

test("comparableDaily excludes flights/hotels; annualEstimate includes them (M2)", async () => {
  const b = await computeBaseline(ukProfile(), makeGetEf());
  assert.equal(b.comparableDaily.breakdown.flights, undefined);
  assert.equal(b.comparableDaily.breakdown.hotels, undefined);
  assert.ok(b.annualEstimate.breakdown.flightsKg > 2000);
  // legacy daily total still carries them, as before
  assert.ok(b.totalCarbonFootprint > b.comparableDaily.total);
});

test("Côte d'Ivoire: canonical doc ID hits seeded docs, no fallback (M8)", async () => {
  assert.equal(countryDocId("Côte d'Ivoire"), "c_te_d_ivoire");
  assert.equal(countryDocId("UAE"), "united_arab_emirates");
  assert.equal(countryDocId("United Kingdom"), "united_kingdom");
  assert.equal(countryDocId("DR Congo"), "congo_drc");

  // cross-spreadsheet spellings resolve via the alternate-ID retry
  assert.equal(alternateDocId("democratic_republic_of_congo"), "congo_drc");
  assert.equal(alternateDocId("congo_drc"), "democratic_republic_of_congo");
  assert.equal(alternateDocId("eswatini"), "swaziland");
  assert.equal(alternateDocId("united_kingdom"), null);

  const getEf = makeGetEf();
  const profile = buildProfileFromSurvey(
    { ...UK_SURVEY, homeFuelsEnabled: "no", flightsPerYear: {}, hotelNightsPerYear: 0 },
    "Côte d'Ivoire"
  );
  const b = await computeBaseline(profile, getEf);
  near(b.comparableDaily.breakdown.electricity, 2.221); // 300/30.4/2 × 0.45
  assert.ok(
    !getEf.fallbacks.some((f) => f.startsWith("electricity_efs/")),
    `unexpected electricity fallback: ${getEf.fallbacks}`
  );

  const comparison = await buildCountryComparison("Côte d'Ivoire", getEf);
  near(comparison.avgKgCO2ePerDay, 1.8);
  assert.match(comparison.label, /all sectors, including industry/);
});

test("unknown country falls back and is recorded", async () => {
  const getEf = makeGetEf();
  await computeBaseline(
    buildProfileFromSurvey(UK_SURVEY, "Atlantis"),
    getEf
  );
  assert.ok(getEf.fallbacks.includes("electricity_efs/atlantis"));
  assert.equal(await buildCountryComparison("Atlantis", getEf), null);
});

test("transport lookups match the seeded doc-ID scheme (2026-07-31 audit)", async () => {
  const getEf = makeGetEf();
  // Survey bracket 25_plus must hit the seeded petrol_over_25, not fall back.
  const b = await computeBaseline(
    buildProfileFromSurvey({ ...UK_SURVEY, mileageBracket: "25_plus" }, "United Kingdom"),
    getEf
  );
  near(b.comparableDaily.breakdown.transport, 2.53); // 23 × 0.11
  assert.ok(!getEf.fallbacks.some((f) => f.startsWith("car_mileage_efs/")));

  // Daily trips: bus / taxi / metro / two-wheeler must hit the seeded docs —
  // per-country for electric rail, the Global row for combustion modes
  // (v1 queried per-country names that matched nothing).
  const d = await computeDailyLog(
    {
      trips: [
        { mode: "bus", distance_km: 10 },
        { mode: "taxi", distance_km: 10 },
        { mode: "metro", distance_km: 10 },
        { mode: "two_wheeler", distance_km: 10 },
      ],
      meals: { count: 0 },
    },
    ukProfile(),
    getEf
  );
  near(d.breakdown.transport, 1.1 + 1.691 + 0.28 + 1.036, 0.005); // 10 km each
  for (const coll of ["transport_bus_efs", "transport_car_efs", "transport_rail_efs"]) {
    assert.ok(
      !getEf.fallbacks.some((f) => f.startsWith(`${coll}/`)),
      `unexpected fallback: ${getEf.fallbacks.filter((f) => f.startsWith(coll))}`
    );
  }
});

test("EV owner uses country-specific EV factor", async () => {
  const b = await computeBaseline(
    buildProfileFromSurvey({ ...UK_SURVEY, carFuelType: "ev" }, "United Kingdom"),
    makeGetEf()
  );
  near(b.comparableDaily.breakdown.transport, 1.104); // 23 × 0.048
});

test("no-bill household: floor keeps electricity honest and consistent", async () => {
  const getEf = makeGetEf();
  const profile = buildProfileFromSurvey(
    { ...UK_SURVEY, electricityKwhMonth: 0 },
    "United Kingdom"
  );
  const b = await computeBaseline(profile, getEf);
  near(b.comparableDaily.breakdown.electricity, 0.2); // 2.0 kWh floor /2 × 0.2

  const d = await computeDailyLog({}, profile, getEf);
  assert.equal(d.breakdown.electricity, b.comparableDaily.breakdown.electricity);
});

// ---------------------------------------------------------------------------
// Daily log
// ---------------------------------------------------------------------------

test("logging a flight spikes today, leaves comparableDaily untouched", async () => {
  const getEf = makeGetEf();
  const profile = ukProfile();
  const base = await computeDailyLog({ meals: { count: 3 } }, profile, getEf);
  const withFlight = await computeDailyLog(
    {
      meals: { count: 3 },
      flights: [{ flightType: "long", cabinClass: "Economy", count: 1 }],
    },
    profile,
    getEf
  );
  near(withFlight.total - base.total, 1954, 0.01);
  assert.deepEqual(
    withFlight.comparableDaily.breakdown,
    base.comparableDaily.breakdown
  );
  near(withFlight.events.flights, 1954, 0.01);
});

test("+2h AC visibly raises electricity (M4)", async () => {
  const getEf = makeGetEf();
  const profile = ukProfile();
  const noAc = await computeDailyLog(
    { electricity: { overallLevel: "typical" } },
    profile,
    getEf
  );
  const withAc = await computeDailyLog(
    { electricity: { overallLevel: "typical", ac: { hours: 2 } } },
    profile,
    getEf
  );
  // 2h × 1.5 kWh/h × 0.6 duty = 1.8 kWh; /2 people × 0.2 EF = 0.18 kg
  near(withAc.breakdown.electricity - noAc.breakdown.electricity, 0.18, 0.002);

  // and an appliance cycle also registers
  const withWash = await computeDailyLog(
    { electricity: { overallLevel: "typical", appliances: { washCycles: 1 } } },
    profile,
    getEf
  );
  near(withWash.breakdown.electricity - noAc.breakdown.electricity, 0.09, 0.002);
});

test("daily log carries no device/clothing amortization (M2)", async () => {
  const d = await computeDailyLog({ meals: { count: 3 } }, ukProfile(), makeGetEf());
  assert.equal(d.breakdown.lifestyle, 0);
  assert.deepEqual(Object.keys(d.breakdown), [
    "transport",
    "electricity",
    "homeFuels",
    "food",
    "flights",
    "hotels",
    "water",
    "lifestyle",
  ]);
});

test("junk occupancy is clamped, never NaN (M11)", async () => {
  assert.equal(clampOccupancy("abc"), 1);
  assert.equal(clampOccupancy(0), 1);
  assert.equal(clampOccupancy(-5), 1);
  assert.equal(clampOccupancy(99), 10);

  const d = await computeDailyLog(
    { trips: [{ mode: "car", distance_km: 10, occupancy: "abc" }] },
    ukProfile(),
    makeGetEf()
  );
  assert.ok(Number.isFinite(d.total));
  near(d.breakdown.transport, 1.92); // 10 km × 0.192 / clamped occupancy 1

  // survey-side junk too
  const profile = buildProfileFromSurvey(
    { ...UK_SURVEY, occupancy: "abc", householdSize: 0 },
    "United Kingdom"
  );
  assert.equal(profile.transport.occupancy, 1);
  assert.equal(profile.profile.householdSize, 1);
});

test("diet override is whitelisted (M7)", async () => {
  assert.equal(sanitizeDiet("high_meat"), "high_meat");
  assert.equal(sanitizeDiet("burger_lover", "vegan"), "vegan");

  const getEf = makeGetEf();
  const veganProfile = buildProfileFromSurvey(
    { ...UK_SURVEY, dietCategory: "vegan" },
    "United Kingdom"
  );
  const hostile = await computeDailyLog(
    { meals: { count: 3, dietOverride: "x/../../etc" } },
    veganProfile,
    getEf
  );
  near(hostile.breakdown.food, 2.89); // falls back to profile diet
  const override = await computeDailyLog(
    { meals: { count: 3, dietOverride: "high_meat" } },
    veganProfile,
    getEf
  );
  near(override.breakdown.food, 7.19);
});

test("per-meal scaling uses the fixed /3 reference (M7)", async () => {
  const profile = buildProfileFromSurvey(
    { ...UK_SURVEY, dietCategory: "vegetarian", mealsPerDay: 4 },
    "United Kingdom"
  );
  const d = await computeDailyLog({ meals: { count: 4 } }, profile, makeGetEf());
  near(d.breakdown.food, 5.08); // 3.81/3 × 4 — not 3.81 (v1 divided by user's own 4)
});

test("fuel units convert identically in baseline and daily default (M9)", async () => {
  // 60 kg of LPG per month: kg → litres → per-litre EF, both paths.
  const use = normalizeFuelUse("lpg", 60, "kg");
  assert.equal(use.docId, "lpg_litres");
  near(use.amount, 117.6); // 60 × 1.96

  const getEf = makeGetEf();
  const profile = buildProfileFromSurvey(
    {
      ...UK_SURVEY,
      selectedFuels: ["lpg"],
      gasUsage: undefined,
      lpgUsage: { value: 60, unit: "kg" },
    },
    "United Kingdom"
  );
  const b = await computeBaseline(profile, getEf);
  const d = await computeDailyLog({}, profile, getEf);
  near(b.comparableDaily.breakdown.homeFuels, 2.998, 0.01); // 60/30.4×1.96×1.55 /2
  near(d.breakdown.homeFuels, b.comparableDaily.breakdown.homeFuels, 0.005);
});

// ---------------------------------------------------------------------------
// Verdict
// ---------------------------------------------------------------------------

test("verdict bands follow the global target, not national averages (M1)", () => {
  assert.equal(buildVerdict(2.0).band, "on_track");
  assert.equal(buildVerdict(2.5).band, "on_track");
  assert.equal(buildVerdict(4.0).band, "moderate");
  assert.equal(buildVerdict(7.5).band, "high");
  assert.equal(buildVerdict(15).band, "very_high");
  const v = buildVerdict(7.5);
  assert.equal(v.globalTargetTonnes, 2.5);
  assert.ok(v.color.startsWith("#"));
  assert.match(v.detail, /2.5 t/);
});
