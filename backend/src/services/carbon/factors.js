// Methodology v2 — every constant the carbon engine uses, in one place.
// Each value carries its source; anything we couldn't trace to a published
// factor is tagged // ESTIMATE so it can be revisited without a code hunt.
// Firestore EF collections stay the source of truth for per-country factors;
// the values here are the fallbacks when a doc is missing (every use of a
// fallback is counted in metrics/efFallbacks — see efLookup.js).

export const DAYS_PER_MONTH = 30.4;
export const DAYS_PER_YEAR = 365;

// ---------------------------------------------------------------------------
// Electricity (daily-log model)
// ---------------------------------------------------------------------------

// AC compressors cycle on/off; fraction of full-load draw over a run-hour.
export const AC_DUTY_CYCLE = 0.6; // spec constant (daily-log mapping doc) — ESTIMATE
export const DEFAULT_AC_SIZE_TON = 2; // spec default when not specified
export const DEFAULT_AC_SEER = 16; // spec default when not specified
export const FALLBACK_AC_KWH_PER_HOUR = 1.5; // full-load kWh/h for 2-ton/SEER-16 — ESTIMATE

// Share of a household's bill that is non-discretionary (fridge, lighting,
// cooking, electronics, standby) and happens whether or not anything is
// logged. The remainder is treated as discretionary (AC + major appliances)
// and only counted when actually logged — this is what makes logged actions
// visibly move the daily number instead of vanishing under a bill average.
export const NON_DISCRETIONARY_SHARE = 0.6; // ESTIMATE
// Absolute floor so a household day is never counted below this many kWh
// (also the whole estimate when the user gave no bill figure).
export const MIN_HOUSEHOLD_KWH_PER_DAY = 2.0; // spec constant ("everything else" floor)

// "How was your overall usage today?" self-report scaling of the floor.
export const LEVEL_MULTIPLIERS = { low: 0.85, typical: 1.0, high: 1.2 }; // spec constants
export const WATER_MULTIPLIERS = { low: 0.85, typical: 1.0, high: 1.2 }; // spec constants

// Appliance cycles → appliance_kwh_defaults doc + fallback typical_kWh.
export const APPLIANCE_DEFS = {
  washCycles: { docId: "washing_machine_eco_40_60", fallbackKwh: 0.9 },
  dishwasherCycles: { docId: "dishwasher_eco_program", fallbackKwh: 1.1 },
  dryerHeatPump: { docId: "tumble_dryer_heat_pump", fallbackKwh: 2.0 },
  dryerVented: { docId: "tumble_dryer_vented_or_condenser", fallbackKwh: 3.5 },
};

export const FALLBACK_GRID_EF = 0.4; // kg CO2e/kWh, ~world average grid — ESTIMATE

// ---------------------------------------------------------------------------
// Home fuels — units are normalized to each EF's native unit (see sanitize.js)
// ---------------------------------------------------------------------------

export const THERM_TO_KWH = 29.3071; // exact definition
export const LPG_KG_TO_LITRES = 1.96; // LPG density ~0.51 kg/l
export const LPG_KWH_PER_LITRE = 7.08; // LPG energy content
export const OIL_GALLON_TO_LITRES = 4.54609; // UK gallon, exact
export const OIL_KWH_PER_LITRE = 10.35; // kerosene/burning oil energy content
export const US_GALLON_TO_M3 = 0.00454609; // note: value is the UK gallon in m³
export const WOOD_KWH_PER_KG = { logs: 4.1, chips: 3.5, pellets: 4.8 }; // biomass net CV

// Fallback WTW kg CO2e per native unit (DEFRA-shaped values used since v1,
// except the m³ gas fallback which v1 wrongly shared with the per-kWh one).
export const FUEL_FALLBACK_EF = {
  natural_gas_kwh_net_cv: 0.184,
  natural_gas_cubic_metres: 2.2, // ESTIMATE (~11 kWh/m³ × per-kWh factor)
  lpg_litres: 1.55,
  burning_oil_litres: 2.96,
  coal_domestic_kwh_net_cv: 0.39,
  wood_kwh: 0.015, // biogenic CO2 excluded; CH4/N2O only
  district_heat_and_steam_kwh: 0.08,
};

// ---------------------------------------------------------------------------
// Transport
// ---------------------------------------------------------------------------

export const DEFAULT_MILEAGE_BRACKET = "10_15"; // ONE default for ICE and hybrid (M10)
export const HYBRID_PETROL_MULTIPLIER = 0.7; // hybrid ≈ 30% below petrol — ESTIMATE

// Firestore doc-ID fragments the transport seeder actually creates
// (`${countryDocId}_${sanitized TravelCategory}` from the master sheet).
// The 2026-07-31 factor audit caught v1 querying local_bus / metro /
// national_rail / tram / taxi — names that match NOTHING seeded, so every
// bus, rail, and taxi trip had silently used the hardcoded fallback.
export const TRANSPORT_DOC = {
  // Grid-dependent modes: one doc per country, `${countryDocId}_${fragment}`.
  ev: "car_battery_ev",
  metro: "metro_subway_electric",
  train: "national_intercity_rail_electric",
  tram: "tram_light_rail_electric",
  // Combustion modes burn the same fuel everywhere, so the master sheet
  // ships ONE Global row each — seeded as these full doc IDs (no country
  // prefix). Querying them per-country matches nothing.
  taxiGlobal: "global_taxi_ride_hailing",
  busGlobal: "global_city_bus_diesel",
  motorbikeGlobal: "global_motorbike_petrol",
};

// Survey bracket values → seeded car_mileage_efs doc fragments. The survey
// says less_than_10/25_plus; the importer created under_10/over_25 — another
// never-matching pair the audit surfaced.
export const MILEAGE_BRACKET_DOC = {
  less_than_10: "under_10",
  "10_15": "10_15",
  "16_25": "16_25",
  "25_plus": "over_25",
};

export const TRANSPORT_FALLBACK_EF = {
  car_vehicle_km: 0.2, // average ICE car — ESTIMATE
  ev_vehicle_km: 0.05, // battery EV on an average grid — ESTIMATE
  hybrid_vehicle_km: 0.15, // ESTIMATE
  taxi_passenger_km: 0.21, // ESTIMATE
  bus_passenger_km: 0.089, // DEFRA local bus
  rail_passenger_km: 0.041, // DEFRA national rail
  two_wheeler_vehicle_km: 0.08, // petrol scooter/motorbike — ESTIMATE
  micromobility_passenger_km: 0.005, // e-bike/e-scooter charging — ESTIMATE
  unknown_mode_passenger_km: 0.15, // ESTIMATE
};

export const FALLBACK_FLIGHT_EF = 500; // kg CO2e per average flight — ESTIMATE

// ---------------------------------------------------------------------------
// Food
// ---------------------------------------------------------------------------

// Per-meal scaling divides the diet's daily EF by a fixed reference of 3
// meals (M7) — NOT by the user's own meals/day, which made "log a meal" mean
// different kg for different users and broke cross-user comparability.
export const REFERENCE_MEALS_PER_DAY = 3;
export const FALLBACK_FOOD_EF_PER_DAY = 3.5; // kg CO2e/day, mixed diet — ESTIMATE

export const DIET_CATEGORIES = [
  "vegan",
  "vegetarian",
  "pescetarian",
  "low_meat",
  "high_meat",
];

// ---------------------------------------------------------------------------
// Lifestyle: hotels, water, devices, clothing
// ---------------------------------------------------------------------------

export const FALLBACK_HOTEL_EF = 25; // kg CO2e per room-night, global median — ESTIMATE

export const FALLBACK_WATER_SUPPLY_EF = 0.1913; // kg CO2e/m³ (UK 2025)
export const FALLBACK_WATER_TREATMENT_EF = 0.17088; // kg CO2e/m³ (UK 2025)

// Embodied manufacture emissions, amortized over the replacement interval.
export const DEVICE_EFS = {
  smartphone: 55, // Apple iPhone PCF, production share
  laptop: 198, // Apple MacBook Pro 14" PCF, production share
  // v1 used 1502 (full 8-year lifecycle of a 75" QLED incl. use-phase power —
  // double-counting electricity and ~8× too high for a typical set). Replaced
  // with manufacture-only for a mid-size TV.
  tv: 350, // ESTIMATE (manufacture-only, ~50-55" panel)
};
export const DEFAULT_DEVICE_REPLACE_YEARS = {
  smartphone: 3,
  laptop: 4,
  tv: 8,
};

export const CLOTHING_EFS = {
  tshirts: 7.5, // master factors sheet, per item
  jeans: 21.042, // master factors sheet, per item
  shoes: 14.0, // master factors sheet, per pair
};

// ---------------------------------------------------------------------------
// Verdict — global-target bands (M1)
// ---------------------------------------------------------------------------

// Personal-footprint trajectory compatible with limiting warming to ~1.5–2°C:
// roughly 2.5 tonnes CO2e per person per year by 2030 (global average today
// is ~6.6 t/person/yr including all sectors).
export const GLOBAL_TARGET_TONNES_PER_YEAR = 2.5;
export const WORLD_AVG_TONNES_PER_YEAR = 6.6;

export const VERDICT_BANDS = [
  {
    band: "on_track",
    maxTonnes: GLOBAL_TARGET_TONNES_PER_YEAR,
    label: "On track with the global climate target",
    emoji: "🌱",
    color: "#4CAF50",
  },
  {
    band: "moderate",
    maxTonnes: 5,
    label: "Above the global target, below the world average",
    emoji: "🌍",
    color: "#FFC107",
  },
  {
    band: "high",
    maxTonnes: 10,
    label: "High footprint, over double the global target",
    emoji: "⚠️",
    color: "#FF9800",
  },
  {
    band: "very_high",
    maxTonnes: Infinity,
    label: "Very high footprint, far beyond the global target",
    emoji: "🔥",
    color: "#F44336",
  },
];

// Copy for the relabeled national number (M1): national inventories divide
// ALL of a country's emissions (industry, freight, public services) across
// its population, so they are not comparable to a personal footprint.
export const COUNTRY_COMPARISON_LABEL =
  "Your country's per-person average — all sectors, including industry";
export const COUNTRY_COMPARISON_NOTE =
  "National averages spread industry, freight and public services across every resident, so they run much higher than what one person can control. Compare yourself to the global target instead.";

// Legacy Low/Moderate/High/Very High category thresholds (kg CO2e/day) —
// unchanged from v1 so the 3.6.1 client's category strings keep meaning.
export const CATEGORY_BANDS = [
  { max: 5, label: "Low" },
  { max: 15, label: "Moderate" },
  { max: 25, label: "High" },
  { max: Infinity, label: "Very High" },
];

export function categorize(totalDailyKg) {
  for (const band of CATEGORY_BANDS) {
    if (totalDailyKg < band.max) return band.label;
  }
  return "Very High";
}
