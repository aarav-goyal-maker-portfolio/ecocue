// Methodology v2 — baseline engine. One implementation for the three former
// copies (submitOnboarding / calculateCarbonOnly / migrateGuestData).
//
// The core fix (M2): a baseline is a *typical day*, so flights, hotels and
// device/clothing embodied emissions — which are yearly events, not daily
// habits — are kept out of `comparableDaily` and folded into
// `annualEstimate` instead. Daily logs count those events on the day they
// happen, so the two series finally measure the same thing and nothing is
// counted twice.
//
// Every function takes `getEf(collection, docId, field, fallback)` — the
// production implementation is services/carbon/efLookup.js; tests inject a
// fixture table.

import {
  DAYS_PER_MONTH,
  DAYS_PER_YEAR,
  MIN_HOUSEHOLD_KWH_PER_DAY,
  FALLBACK_GRID_EF,
  DEFAULT_MILEAGE_BRACKET,
  MILEAGE_BRACKET_DOC,
  TRANSPORT_DOC,
  HYBRID_PETROL_MULTIPLIER,
  TRANSPORT_FALLBACK_EF,
  FALLBACK_FLIGHT_EF,
  REFERENCE_MEALS_PER_DAY,
  FALLBACK_FOOD_EF_PER_DAY,
  FALLBACK_HOTEL_EF,
  FALLBACK_WATER_SUPPLY_EF,
  FALLBACK_WATER_TREATMENT_EF,
  DEVICE_EFS,
  DEFAULT_DEVICE_REPLACE_YEARS,
  CLOTHING_EFS,
  VERDICT_BANDS,
  GLOBAL_TARGET_TONNES_PER_YEAR,
  WORLD_AVG_TONNES_PER_YEAR,
  COUNTRY_COMPARISON_LABEL,
  COUNTRY_COMPARISON_NOTE,
  categorize,
} from "./factors.js";
import {
  countryDocId,
  clampNumber,
  clampInt,
  clampOccupancy,
  sanitizeDiet,
  normalizeFuelUse,
} from "./sanitize.js";

const r3 = (n) => parseFloat(n.toFixed(3));
const r2 = (n) => parseFloat(n.toFixed(2));

// ---------------------------------------------------------------------------
// Shared per-category helpers (also used by dailyLog.js)
// ---------------------------------------------------------------------------

export async function gridEfFor(country, getEf) {
  return getEf("electricity_efs", countryDocId(country), "SUM", FALLBACK_GRID_EF);
}

export async function waterEfPerM3(getEf) {
  const [supply, treatment] = await Promise.all([
    getEf("water_efs", "water_supply", "kgCO2e", FALLBACK_WATER_SUPPLY_EF),
    getEf("water_efs", "water_treatment", "kgCO2e", FALLBACK_WATER_TREATMENT_EF),
  ]);
  return supply + treatment;
}

/** WTW kg CO2e per vehicle-km for the user's car (EV / hybrid / ICE). */
export async function carEfPerVehicleKm(transport, country, getEf) {
  const fuel = transport?.carFuelType;
  const bracket =
    MILEAGE_BRACKET_DOC[transport?.mileageBracket] || DEFAULT_MILEAGE_BRACKET;

  if (fuel === "ev") {
    return getEf(
      "transport_car_efs",
      `${countryDocId(country)}_${TRANSPORT_DOC.ev}`,
      "EF_kgCO2e_per_unit",
      TRANSPORT_FALLBACK_EF.ev_vehicle_km
    );
  }
  if (fuel === "hybrid") {
    const petrolEf = await getEf(
      "car_mileage_efs",
      `petrol_${bracket}`,
      "WTW_kgCO2e_per_vehicle_km",
      null
    );
    return petrolEf !== null
      ? petrolEf * HYBRID_PETROL_MULTIPLIER
      : TRANSPORT_FALLBACK_EF.hybrid_vehicle_km;
  }
  // petrol / diesel / lpg — and anything else (a missing carFuelType used to
  // zero the whole category; treat it as an average petrol car instead).
  const iceFuel = ["petrol", "diesel", "lpg"].includes(fuel) ? fuel : "petrol";
  return getEf(
    "car_mileage_efs",
    `${iceFuel}_${bracket}`,
    "WTW_kgCO2e_per_vehicle_km",
    TRANSPORT_FALLBACK_EF.car_vehicle_km
  );
}

/** kg CO2e per day from the household's routine (non-electric) fuels. */
export async function homeFuelsDailyKg(homeFuels, householdSize, getEf) {
  if (!homeFuels?.enabled) return 0;
  const selected = homeFuels.selectedFuels || [];
  let householdDaily = 0;

  for (const fuelType of selected) {
    let value = 0;
    let unit = "";
    switch (fuelType) {
      case "natural_gas":
        value = homeFuels.gas?.value || 0;
        unit = homeFuels.gas?.unit || "kwh";
        break;
      case "lpg":
        value = homeFuels.lpg?.value || 0;
        unit = homeFuels.lpg?.unit || "litres";
        break;
      case "heating_oil":
        value = homeFuels.heatingOil?.value || 0;
        unit = homeFuels.heatingOil?.unit || "litres";
        break;
      case "coal":
        value = homeFuels.coalKwhMonth || 0;
        unit = "kwh";
        break;
      case "wood":
        value = homeFuels.wood?.value || 0;
        unit = homeFuels.wood?.unit || "kg";
        break;
      case "district_heating":
        value = homeFuels.districtHeatKwhMonth || 0;
        unit = "kwh";
        break;
      default:
        continue;
    }

    const use = normalizeFuelUse(
      fuelType,
      value / DAYS_PER_MONTH,
      unit,
      homeFuels.wood?.type
    );
    if (!use) continue;
    const ef = await getEf("fuel_efs", use.docId, "WTW_kgCO2e", use.fallbackEf);
    householdDaily += use.amount * ef;
  }

  return householdDaily / Math.max(1, householdSize);
}

/** Annual kg CO2e from the survey's flights matrix (nested or flat shape). */
export async function flightsAnnualKg(flightsPerYear, getEf) {
  let annual = 0;
  const addFlights = async (docId, count) => {
    const n = clampInt(count, 0, 365, 0);
    if (n <= 0) return;
    const ef = await getEf(
      "flight_efs",
      docId,
      "EF_kgCO2e_per_avg_flight",
      FALLBACK_FLIGHT_EF
    );
    annual += n * ef;
  };

  for (const [key, value] of Object.entries(flightsPerYear || {})) {
    if (value && typeof value === "object") {
      // { short_haul: { Economy: 2, Business: 1 } }
      for (const [cabin, count] of Object.entries(value)) {
        await addFlights(`${key}_${cabin.toLowerCase().replace(/\s+/g, "_")}`, count);
      }
    } else {
      // { short_haul_Economy: 2 }
      await addFlights(String(key).toLowerCase(), value);
    }
  }
  return annual;
}

// ---------------------------------------------------------------------------
// Baseline
// ---------------------------------------------------------------------------

/**
 * Compute the full baseline from a canonical onboarding profile
 * (sanitize.js#buildProfileFromSurvey output, or the stored
 * users/{uid}/onboardingProfile/data doc — same shape).
 *
 * Returns both the legacy fields (totalCarbonFootprint, breakdown with the
 * exact keys 3.6.1 renders) and the honest v2 fields (comparableDaily,
 * annualEstimate). Legacy values shift where v1 factors were wrong (TV,
 * country doc IDs) — shapes don't.
 */
export async function computeBaseline(profile, getEf) {
  const householdSize = Math.max(1, profile?.profile?.householdSize || 1);
  const country = profile?.profile?.country || "United Kingdom";

  const gridEF = await gridEfFor(country, getEf);

  // Electricity: bill average per person; with no bill figure, the floor —
  // never zero, and consistent with the daily-log floor model.
  const kwhMonth = clampNumber(profile?.electricity?.kwhMonth, 0, 100000, 0);
  const kwhDayHousehold =
    kwhMonth > 0 ? kwhMonth / DAYS_PER_MONTH : MIN_HOUSEHOLD_KWH_PER_DAY;
  const electricityDaily = (kwhDayHousehold / householdSize) * gridEF;

  // Home fuels
  const homeFuelsDaily = await homeFuelsDailyKg(
    profile?.homeFuels,
    householdSize,
    getEf
  );

  // Transport (typical commute day)
  const transport = profile?.transport || {};
  const kmPerDay = clampNumber(transport.kmPerDay, 0, 1000, 0);
  let transportDaily = 0;
  if (kmPerDay > 0) {
    const mode = transport.primaryMode;
    if (mode === "car") {
      const ef = await carEfPerVehicleKm(transport, country, getEf);
      transportDaily = (kmPerDay * ef) / clampOccupancy(transport.occupancy);
    } else if (mode === "bus") {
      const ef = await getEf(
        "transport_bus_efs",
        `${countryDocId(country)}_${TRANSPORT_DOC.bus}`,
        "EF_kgCO2e_per_unit",
        TRANSPORT_FALLBACK_EF.bus_passenger_km
      );
      transportDaily = kmPerDay * ef;
    } else if (mode === "metro_train") {
      const ef = await getEf(
        "transport_rail_efs",
        `${countryDocId(country)}_${TRANSPORT_DOC.train}`,
        "EF_kgCO2e_per_unit",
        TRANSPORT_FALLBACK_EF.rail_passenger_km
      );
      transportDaily = kmPerDay * ef;
    } else if (mode === "two_wheeler") {
      const ef = await getEf(
        "transport_car_efs",
        `${countryDocId(country)}_${TRANSPORT_DOC.motorbike}`,
        "EF_kgCO2e_per_unit",
        TRANSPORT_FALLBACK_EF.two_wheeler_vehicle_km
      );
      transportDaily = kmPerDay * ef;
    }
    // bicycle / walking / work_from_home → 0
  }

  // Food
  const diet = sanitizeDiet(profile?.diet?.category);
  const foodDaily = await getEf(
    "food_efs",
    diet,
    "EF_kgCO2e_per_day",
    FALLBACK_FOOD_EF_PER_DAY
  );
  const foodPerMeal = foodDaily / REFERENCE_MEALS_PER_DAY;

  // Water
  const waterM3Month = clampNumber(
    profile?.lifestyle?.water?.usageM3Month,
    0,
    100000,
    0
  );
  const waterDaily =
    (waterM3Month / DAYS_PER_MONTH / householdSize) * (await waterEfPerM3(getEf));

  // Yearly events + embodied (annualEstimate side)
  const flightsKgYear = await flightsAnnualKg(
    profile?.flights?.flightsPerYear,
    getEf
  );

  const hotel = profile?.lifestyle?.hotel || {};
  const hotelNights = clampInt(hotel.nightsPerYear, 0, 366, 0);
  let hotelsKgYear = 0;
  if (hotelNights > 0) {
    const hotelEf = await getEf(
      "hotel_efs",
      countryDocId(country),
      "kgCO2e_per_room_night",
      FALLBACK_HOTEL_EF
    );
    hotelsKgYear = (hotelNights * hotelEf) / clampOccupancy(hotel.roomOccupancy);
  }

  let devicesKgYear = 0;
  const devices = profile?.lifestyle?.devices || {};
  for (const [device, ef] of Object.entries(DEVICE_EFS)) {
    const item = devices[device] || {};
    const count = clampInt(item.count, 0, 20, 0);
    const years = clampInt(
      item.replaceYears,
      1,
      30,
      DEFAULT_DEVICE_REPLACE_YEARS[device]
    );
    devicesKgYear += (count * ef) / years;
  }

  let clothingKgYear = 0;
  const clothing = profile?.lifestyle?.clothing || {};
  for (const [item, ef] of Object.entries(CLOTHING_EFS)) {
    const entry = clothing[item];
    const count = clampNumber(entry?.count ?? entry, 0, 1000, 0);
    const yearly = entry?.period === "monthly" ? count * 12 : count;
    clothingKgYear += yearly * ef;
  }

  // --- v2 shapes ---------------------------------------------------------
  const comparableBreakdown = {
    electricity: r3(electricityDaily),
    homeFuels: r3(homeFuelsDaily),
    transport: r3(transportDaily),
    food: r3(foodDaily),
    water: r3(waterDaily),
  };
  const comparableTotal = r2(
    Object.values(comparableBreakdown).reduce((a, b) => a + b, 0)
  );

  const annualKg =
    comparableTotal * DAYS_PER_YEAR +
    flightsKgYear +
    hotelsKgYear +
    devicesKgYear +
    clothingKgYear;

  const annualEstimate = {
    totalKg: r2(annualKg),
    totalTonnes: r2(annualKg / 1000),
    breakdown: {
      dailyHabitsKg: r2(comparableTotal * DAYS_PER_YEAR),
      flightsKg: r2(flightsKgYear),
      hotelsKg: r2(hotelsKgYear),
      devicesKg: r2(devicesKgYear),
      clothingKg: r2(clothingKgYear),
    },
  };

  // --- legacy shape (exact 3.6.1 keys) -----------------------------------
  const lifestyleDaily =
    devicesKgYear / DAYS_PER_YEAR +
    hotelsKgYear / DAYS_PER_YEAR +
    clothingKgYear / DAYS_PER_YEAR +
    waterDaily;
  const breakdown = {
    electricity: comparableBreakdown.electricity,
    homeFuels: comparableBreakdown.homeFuels,
    transport: comparableBreakdown.transport,
    flights: r3(flightsKgYear / DAYS_PER_YEAR),
    food: comparableBreakdown.food,
    lifestyle: r3(lifestyleDaily),
  };
  const total = r2(Object.values(breakdown).reduce((a, b) => a + b, 0));

  return {
    totalCarbonFootprint: total,
    breakdown,
    foodPerMeal: r3(foodPerMeal),
    unit: "kg CO2e per day",
    category: categorize(total),
    methodologyVersion: 2,
    comparableDaily: { total: comparableTotal, breakdown: comparableBreakdown },
    annualEstimate,
  };
}

// ---------------------------------------------------------------------------
// Honest framing (M1)
// ---------------------------------------------------------------------------

/** The national number, kept but labeled for what it actually is. */
export async function buildCountryComparison(country, getEf) {
  const avg = await getEf(
    "country_co2e_averages",
    countryDocId(country),
    "avgKgCO2ePerDay",
    null
  );
  if (avg === null) return null;
  return {
    country,
    avgKgCO2ePerDay: r2(avg),
    label: COUNTRY_COMPARISON_LABEL,
    note: COUNTRY_COMPARISON_NOTE,
  };
}

/** Verdict driven by global-target bands, not the national inventory. */
export function buildVerdict(annualTonnes) {
  const band =
    VERDICT_BANDS.find((b) => annualTonnes <= b.maxTonnes) ||
    VERDICT_BANDS[VERDICT_BANDS.length - 1];
  return {
    band: band.band,
    label: band.label,
    emoji: band.emoji,
    color: band.color,
    annualTonnes: r2(annualTonnes),
    globalTargetTonnes: GLOBAL_TARGET_TONNES_PER_YEAR,
    worldAverageTonnes: WORLD_AVG_TONNES_PER_YEAR,
    detail: `Your estimated footprint is ${r2(annualTonnes)} t CO₂e/year. The global climate target is ~${GLOBAL_TARGET_TONNES_PER_YEAR} t per person per year by 2030; the world average is ~${WORLD_AVG_TONNES_PER_YEAR} t.`,
  };
}
