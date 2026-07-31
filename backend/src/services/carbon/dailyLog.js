// Methodology v2 — daily-log engine (replaces utils/dailyLogCarbonCalculation.js).
//
// What changed vs v1 and why:
//  - Electricity (M4): v1 showed max(bill_average, floor+AC+appliances), so
//    for almost everyone the bill average won and logging 3h of AC changed
//    nothing. v2 treats the bill as a *prior* for the non-discretionary floor
//    and adds logged AC/appliance energy on top — logged actions always move
//    the number.
//  - Food (M7): per-meal = diet_EF / 3 (fixed reference), scaling linearly
//    with meals logged; diet overrides are whitelisted.
//  - Home fuels (M9): same unit-normalization as the baseline, so a profile
//    storing LPG in kg or gas in therms no longer gets multiplied into a
//    per-litre / per-kWh factor unconverted.
//  - Lifestyle (M2): device/clothing amortization is OUT of daily logs (it
//    lives in the baseline's annualEstimate). The `lifestyle` breakdown key
//    stays, as 0, because 3.6.1 renders these keys.
//  - Flights/hotels stay in the daily total — they happened today — but are
//    reported separately from `comparableDaily` so the dashboard can compare
//    like with like against the baseline.

import {
  DAYS_PER_MONTH,
  AC_DUTY_CYCLE,
  DEFAULT_AC_SIZE_TON,
  DEFAULT_AC_SEER,
  FALLBACK_AC_KWH_PER_HOUR,
  NON_DISCRETIONARY_SHARE,
  MIN_HOUSEHOLD_KWH_PER_DAY,
  LEVEL_MULTIPLIERS,
  WATER_MULTIPLIERS,
  APPLIANCE_DEFS,
  TRANSPORT_DOC,
  TRANSPORT_FALLBACK_EF,
  FALLBACK_FLIGHT_EF,
  REFERENCE_MEALS_PER_DAY,
  FALLBACK_FOOD_EF_PER_DAY,
  FALLBACK_HOTEL_EF,
} from "./factors.js";
import {
  countryDocId,
  clampNumber,
  clampInt,
  clampOccupancy,
  sanitizeDiet,
  normalizeFuelUse,
} from "./sanitize.js";
import { gridEfFor, waterEfPerM3, carEfPerVehicleKm } from "./baseline.js";

const r3 = (n) => parseFloat(n.toFixed(3));
const r2 = (n) => parseFloat(n.toFixed(2));

const MAX_TRIPS = 20;
const MAX_EVENT_ENTRIES = 10;

// ---------------------------------------------------------------------------
// Per-category
// ---------------------------------------------------------------------------

async function transportKg(trips, profile, getEf) {
  if (!Array.isArray(trips) || trips.length === 0) return 0;
  const country = profile?.profile?.country || "United Kingdom";
  const cid = countryDocId(country);
  let total = 0;

  for (const trip of trips.slice(0, MAX_TRIPS)) {
    const mode = String(trip?.mode || "").toLowerCase();
    const km = clampNumber(trip?.distance_km, 0, 2000, 0);
    if (km <= 0) continue;

    if (mode === "car") {
      const ef = await carEfPerVehicleKm(profile?.transport, country, getEf);
      const occupancy = clampOccupancy(
        trip?.occupancy ?? profile?.transport?.occupancy
      );
      total += (km * ef) / occupancy;
    } else if (mode === "taxi" || mode === "ride_hailing") {
      const ef = await getEf(
        "transport_car_efs",
        `${cid}_${TRANSPORT_DOC.taxi}`,
        "EF_kgCO2e_per_unit",
        TRANSPORT_FALLBACK_EF.taxi_passenger_km
      );
      total += km * ef;
    } else if (mode === "bus") {
      const ef = await getEf(
        "transport_bus_efs",
        `${cid}_${TRANSPORT_DOC.bus}`,
        "EF_kgCO2e_per_unit",
        TRANSPORT_FALLBACK_EF.bus_passenger_km
      );
      total += km * ef;
    } else if (["metro", "train", "rail", "tram"].includes(mode)) {
      const category =
        mode === "tram"
          ? TRANSPORT_DOC.tram
          : mode === "metro"
            ? TRANSPORT_DOC.metro
            : TRANSPORT_DOC.train;
      const ef = await getEf(
        "transport_rail_efs",
        `${cid}_${category}`,
        "EF_kgCO2e_per_unit",
        TRANSPORT_FALLBACK_EF.rail_passenger_km
      );
      total += km * ef;
    } else if (mode === "two_wheeler" || mode === "motorbike") {
      const ef = await getEf(
        "transport_car_efs",
        `${cid}_${TRANSPORT_DOC.motorbike}`,
        "EF_kgCO2e_per_unit",
        TRANSPORT_FALLBACK_EF.two_wheeler_vehicle_km
      );
      total += km * ef;
    } else if (["e_bike", "ebike", "e_scooter", "escooter"].includes(mode)) {
      const ef = await getEf(
        "micromobility_efs",
        `${cid}_${mode.replace(/^e(?=[bs])/, "e_")}`,
        "EF_kgCO2e_per_unit",
        TRANSPORT_FALLBACK_EF.micromobility_passenger_km
      );
      total += km * ef;
    } else if (["walk", "walking", "bike", "bicycle"].includes(mode)) {
      // zero-emission
    } else {
      total += km * TRANSPORT_FALLBACK_EF.unknown_mode_passenger_km;
    }
  }
  return total;
}

async function electricityKg(electricity, profile, getEf) {
  const householdSize = Math.max(1, profile?.profile?.householdSize || 1);
  const country = profile?.profile?.country || "United Kingdom";
  const gridEF = await gridEfFor(country, getEf);

  // Non-discretionary floor from the bill prior, scaled by the self-reported
  // overall level. No bill → the minimum floor alone.
  const kwhMonth = clampNumber(profile?.electricity?.kwhMonth, 0, 100000, 0);
  const kwhBase = kwhMonth / DAYS_PER_MONTH;
  const level = LEVEL_MULTIPLIERS[electricity?.overallLevel] || 1.0;
  const kwhFloor =
    Math.max(MIN_HOUSEHOLD_KWH_PER_DAY, NON_DISCRETIONARY_SHARE * kwhBase) * level;

  // Logged AC on top.
  let kwhAc = 0;
  const acHours = clampNumber(electricity?.ac?.hours, 0, 24, 0);
  if (acHours > 0) {
    const sizeTon = clampNumber(
      electricity?.ac?.sizeTon,
      0.5,
      10,
      DEFAULT_AC_SIZE_TON
    );
    const seer = clampNumber(electricity?.ac?.seer, 8, 30, DEFAULT_AC_SEER);
    const kwhPerHour = await getEf(
      "ac_estimation_factors",
      `${sizeTon}_${seer}`,
      "kWh_per_hour_full_load",
      FALLBACK_AC_KWH_PER_HOUR
    );
    kwhAc = acHours * kwhPerHour * AC_DUTY_CYCLE;
  }

  // Logged appliance cycles on top.
  let kwhAppliances = 0;
  for (const [field, def] of Object.entries(APPLIANCE_DEFS)) {
    const cycles = clampInt(electricity?.appliances?.[field], 0, 20, 0);
    if (cycles <= 0) continue;
    const kwh = await getEf(
      "appliance_kwh_defaults",
      def.docId,
      "typical_kWh",
      def.fallbackKwh
    );
    kwhAppliances += cycles * kwh;
  }

  const kwhHousehold = kwhFloor + kwhAc + kwhAppliances;
  return (kwhHousehold / householdSize) * gridEF;
}

async function homeFuelsKg(homeFuels, profile, getEf) {
  const profileFuels = profile?.homeFuels;
  if (!profileFuels?.enabled) return 0;
  const selected = profileFuels.selectedFuels || [];
  if (selected.length === 0) return 0;
  const householdSize = Math.max(1, profile?.profile?.householdSize || 1);

  let householdTotal = 0;
  for (const fuelType of selected) {
    let value;
    let unit;
    if (homeFuels?.[fuelType]) {
      // Logged today's actual quantity.
      value = homeFuels[fuelType].amount;
      unit = homeFuels[fuelType].unit;
    } else {
      // Default: 1/30.4 of the profile's monthly figure, profile's own unit.
      switch (fuelType) {
        case "natural_gas":
          value = (profileFuels.gas?.value || 0) / DAYS_PER_MONTH;
          unit = profileFuels.gas?.unit || "kwh";
          break;
        case "lpg":
          value = (profileFuels.lpg?.value || 0) / DAYS_PER_MONTH;
          unit = profileFuels.lpg?.unit || "litres";
          break;
        case "heating_oil":
          value = (profileFuels.heatingOil?.value || 0) / DAYS_PER_MONTH;
          unit = profileFuels.heatingOil?.unit || "litres";
          break;
        case "coal":
          value = (profileFuels.coalKwhMonth || 0) / DAYS_PER_MONTH;
          unit = "kwh";
          break;
        case "wood":
          value = (profileFuels.wood?.value || 0) / DAYS_PER_MONTH;
          unit = profileFuels.wood?.unit || "kg";
          break;
        case "district_heating":
          value = (profileFuels.districtHeatKwhMonth || 0) / DAYS_PER_MONTH;
          unit = "kwh";
          break;
        default:
          continue;
      }
    }

    const use = normalizeFuelUse(fuelType, value, unit, profileFuels.wood?.type);
    if (!use) continue;
    const ef = await getEf("fuel_efs", use.docId, "WTW_kgCO2e", use.fallbackEf);
    householdTotal += use.amount * ef;
  }
  return householdTotal / householdSize;
}

async function foodKg(meals, profile, getEf) {
  const count = clampInt(meals?.count, 0, 10, 3);
  if (count === 0) return 0;
  const profileDiet = sanitizeDiet(profile?.diet?.category);
  const diet = sanitizeDiet(meals?.dietOverride, profileDiet);
  const efPerDay = await getEf(
    "food_efs",
    diet,
    "EF_kgCO2e_per_day",
    FALLBACK_FOOD_EF_PER_DAY
  );
  return (efPerDay / REFERENCE_MEALS_PER_DAY) * count;
}

async function flightsKg(flights, getEf) {
  if (!Array.isArray(flights) || flights.length === 0) return 0;
  const haulMap = { short: "short_haul", medium: "medium_haul", long: "long_haul" };
  let total = 0;

  for (const flight of flights.slice(0, MAX_EVENT_ENTRIES)) {
    const count = clampInt(flight?.count, 0, 20, 0);
    if (count <= 0) continue;
    const rawType = String(flight?.flightType || "short").toLowerCase();
    const haul = haulMap[rawType] || (rawType.includes("haul") ? rawType : "short_haul");
    const cabin = String(flight?.cabinClass || "economy")
      .toLowerCase()
      .replace(/\s+/g, "_");
    const ef = await getEf(
      "flight_efs",
      `${haul}_${cabin}`,
      "EF_kgCO2e_per_avg_flight",
      FALLBACK_FLIGHT_EF
    );
    total += count * ef;
  }
  return total;
}

async function hotelsKg(hotels, profile, getEf) {
  if (!Array.isArray(hotels) || hotels.length === 0) return 0;
  const defaultCountry = profile?.profile?.country || "United Kingdom";
  let total = 0;

  for (const hotel of hotels.slice(0, MAX_EVENT_ENTRIES)) {
    const nights = clampInt(hotel?.nights, 0, 365, 0);
    if (nights <= 0) continue;
    const ef = await getEf(
      "hotel_efs",
      countryDocId(hotel?.country || defaultCountry),
      "kgCO2e_per_room_night",
      FALLBACK_HOTEL_EF
    );
    total += (nights * ef) / clampOccupancy(hotel?.peopleInRoom);
  }
  return total;
}

async function waterKg(water, profile, getEf) {
  const householdSize = Math.max(1, profile?.profile?.householdSize || 1);
  const m3Month = clampNumber(profile?.lifestyle?.water?.usageM3Month, 0, 100000, 0);
  if (m3Month <= 0) return 0;
  const multiplier = WATER_MULTIPLIERS[water?.level] || 1.0;
  const m3Today = (m3Month / DAYS_PER_MONTH) * multiplier;
  return (m3Today / householdSize) * (await waterEfPerM3(getEf));
}

// ---------------------------------------------------------------------------
// Main
// ---------------------------------------------------------------------------

/**
 * Compute today's footprint from a v2 daily log.
 *
 * @param {Object} dailyLogData { trips, electricity, homeFuels, meals, flights, hotels, water }
 * @param {Object|null} userProfile stored onboardingProfile/data doc
 * @param {Function} getEf injected EF lookup (efLookup.js in production)
 * @returns {{ total, breakdown, comparableDaily, events, methodologyVersion }}
 */
export async function computeDailyLog(dailyLogData, userProfile, getEf) {
  const [transport, electricity, homeFuels, food, flights, hotels, water] =
    await Promise.all([
      transportKg(dailyLogData?.trips, userProfile, getEf),
      electricityKg(dailyLogData?.electricity, userProfile, getEf),
      homeFuelsKg(dailyLogData?.homeFuels, userProfile, getEf),
      foodKg(dailyLogData?.meals, userProfile, getEf),
      flightsKg(dailyLogData?.flights, getEf),
      hotelsKg(dailyLogData?.hotels, userProfile, getEf),
      waterKg(dailyLogData?.water, userProfile, getEf),
    ]);

  const breakdown = {
    transport: r3(transport),
    electricity: r3(electricity),
    homeFuels: r3(homeFuels),
    food: r3(food),
    flights: r3(flights),
    hotels: r3(hotels),
    water: r3(water),
    lifestyle: 0, // embodied emissions live in the baseline's annualEstimate now
  };

  const comparableBreakdown = {
    transport: breakdown.transport,
    electricity: breakdown.electricity,
    homeFuels: breakdown.homeFuels,
    food: breakdown.food,
    water: breakdown.water,
  };
  const comparableTotal = r2(
    Object.values(comparableBreakdown).reduce((a, b) => a + b, 0)
  );
  const total = r2(comparableTotal + breakdown.flights + breakdown.hotels);

  return {
    total,
    breakdown,
    comparableDaily: { total: comparableTotal, breakdown: comparableBreakdown },
    events: { flights: breakdown.flights, hotels: breakdown.hotels },
    methodologyVersion: 2,
  };
}
