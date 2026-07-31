// Methodology v2 — input normalization. Everything user- or client-supplied
// passes through here exactly once before any math, so NaN, negative, or
// hostile values can't reach a division or a Firestore doc ID.

import {
  DIET_CATEGORIES,
  LPG_KG_TO_LITRES,
  LPG_KWH_PER_LITRE,
  OIL_GALLON_TO_LITRES,
  OIL_KWH_PER_LITRE,
  THERM_TO_KWH,
  US_GALLON_TO_M3,
  WOOD_KWH_PER_KG,
  FUEL_FALLBACK_EF,
} from "./factors.js";

// ---------------------------------------------------------------------------
// Country doc IDs (M8)
// ---------------------------------------------------------------------------

// Every seeder (importExcelToFirebase.js, importCountryCO2eAverages.js) keys
// docs with this exact transform. v1's onboarding calc used a divergent
// `toLowerCase().replace(/\s+/g,"_")`, so any country with punctuation or
// diacritics (Côte d'Ivoire → "côte_d'ivoire" vs seeded "c_te_d_ivoire")
// silently fell back to default factors.
function sanitizeDocId(str) {
  if (!str) return "";
  return str
    .toString()
    .toLowerCase()
    .replace(/[^a-z0-9]/g, "_")
    .replace(/_+/g, "_")
    .replace(/^_|_$/g, "");
}

// Read-time aliases for country spellings users actually have on their
// profiles, mapped to the seeded doc IDs. Extend as metrics/efFallbacks
// surfaces new divergent names.
const COUNTRY_ALIASES = {
  uae: "united_arab_emirates",
  usa: "united_states",
  us: "united_states",
  uk: "united_kingdom",
  great_britain: "united_kingdom",
  england: "united_kingdom",
  scotland: "united_kingdom",
  wales: "united_kingdom",
  northern_ireland: "united_kingdom",
  ivory_coast: "c_te_d_ivoire",
  south_korea: "korea_south",
  north_korea: "korea_north",
  dr_congo: "congo_drc",
  congo_kinshasa: "congo_drc",
  democratic_republic_of_the_congo: "congo_drc",
  congo_brazzaville: "congo_republic",
};

export function countryDocId(country) {
  const id = sanitizeDocId(country);
  return COUNTRY_ALIASES[id] || id;
}

// The factor collections come from two spreadsheets that spell some
// countries differently (master sheet "Congo [DRC]" → congo_drc; averages
// sheet "Democratic Republic of Congo" → democratic_republic_of_congo), so
// ONE country legitimately has different doc IDs in different collections.
// efLookup retries a missed lookup under the alternate spelling.
const ALTERNATE_DOC_IDS = {
  congo_drc: "democratic_republic_of_congo",
  democratic_republic_of_congo: "congo_drc",
  swaziland: "eswatini",
  eswatini: "swaziland",
  micronesia: "micronesia_country",
  micronesia_country: "micronesia",
  timor_leste: "east_timor",
  east_timor: "timor_leste",
  macao_macau: "macao",
  macao: "macao_macau",
};

export function alternateDocId(docId) {
  return ALTERNATE_DOC_IDS[docId] || null;
}

// ---------------------------------------------------------------------------
// Numeric clamps
// ---------------------------------------------------------------------------

/** Finite number within [min, max]; anything else becomes `fallback`. */
export function clampNumber(value, min, max, fallback = 0) {
  const n = typeof value === "number" ? value : parseFloat(value);
  if (!Number.isFinite(n)) return fallback;
  return Math.min(max, Math.max(min, n));
}

export function clampInt(value, min, max, fallback = 0) {
  return Math.round(clampNumber(value, min, max, fallback));
}

/** People sharing a vehicle/room: integer 1..10, junk → 1 (M11). */
export function clampOccupancy(value, fallback = 1) {
  return clampInt(value, 1, 10, fallback);
}

/** Diet override whitelist (M7): unknown/hostile values fall back. */
export function sanitizeDiet(diet, fallback = "vegetarian") {
  return DIET_CATEGORIES.includes(diet) ? diet : fallback;
}

// ---------------------------------------------------------------------------
// Home-fuel unit normalization (M9)
// ---------------------------------------------------------------------------

/**
 * Convert a fuel quantity to its EF's native unit and name the EF doc.
 * One function for baseline AND daily logs, so the two can't disagree —
 * v1's daily path multiplied kg of LPG or therms of gas straight into
 * per-litre / per-kWh factors.
 *
 * @returns {{docId: string, amount: number, fallbackEf: number}|null}
 */
export function normalizeFuelUse(fuelType, value, unit, woodType = "logs") {
  const amount = clampNumber(value, 0, 1_000_000, 0);
  if (amount <= 0) return null;

  switch (fuelType) {
    case "natural_gas": {
      if (unit === "m3") {
        return {
          docId: "natural_gas_cubic_metres",
          amount,
          fallbackEf: FUEL_FALLBACK_EF.natural_gas_cubic_metres,
        };
      }
      const kwh = unit === "therms" ? amount * THERM_TO_KWH : amount;
      return {
        docId: "natural_gas_kwh_net_cv",
        amount: kwh,
        fallbackEf: FUEL_FALLBACK_EF.natural_gas_kwh_net_cv,
      };
    }
    case "lpg": {
      let litres = amount;
      if (unit === "kg") litres = amount * LPG_KG_TO_LITRES;
      else if (unit === "kwh") litres = amount / LPG_KWH_PER_LITRE;
      return {
        docId: "lpg_litres",
        amount: litres,
        fallbackEf: FUEL_FALLBACK_EF.lpg_litres,
      };
    }
    case "heating_oil": {
      let litres = amount;
      if (unit === "gallons") litres = amount * OIL_GALLON_TO_LITRES;
      else if (unit === "kwh") litres = amount / OIL_KWH_PER_LITRE;
      return {
        docId: "burning_oil_litres",
        amount: litres,
        fallbackEf: FUEL_FALLBACK_EF.burning_oil_litres,
      };
    }
    case "coal":
      return {
        docId: "coal_domestic_kwh_net_cv",
        amount,
        fallbackEf: FUEL_FALLBACK_EF.coal_domestic_kwh_net_cv,
      };
    case "wood": {
      const type = WOOD_KWH_PER_KG[woodType] ? woodType : "logs";
      let kwh = amount;
      if (unit === "kg") kwh = amount * WOOD_KWH_PER_KG[type];
      else if (unit === "tonnes") kwh = amount * 1000 * WOOD_KWH_PER_KG[type];
      return {
        docId: `wood_${type}_kwh`,
        amount: kwh,
        fallbackEf: FUEL_FALLBACK_EF.wood_kwh,
      };
    }
    case "district_heating":
      return {
        docId: "district_heat_and_steam_kwh",
        amount,
        fallbackEf: FUEL_FALLBACK_EF.district_heat_and_steam_kwh,
      };
    default:
      return null;
  }
}

// ---------------------------------------------------------------------------
// Survey → canonical profile (the one builder, replacing three copies)
// ---------------------------------------------------------------------------

const RANGE_TO_KM = {
  "0_5": 2.5,
  "6_15": 10.5,
  "16_30": 23,
  "31_50": 40.5,
};

function kmPerDayFrom(raw) {
  if (raw.kmPerDay) return clampNumber(raw.kmPerDay, 0, 1000, 10);
  if (raw.distanceRange === "51_plus") {
    return clampNumber(raw.exactKmPerDay, 51, 1000, 60);
  }
  return RANGE_TO_KM[raw.distanceRange] || 10;
}

function clothingItem(raw) {
  const count = clampNumber(raw?.count ?? raw, 0, 1000, 0);
  const period = raw?.period === "monthly" ? "monthly" : "yearly";
  return { count, period };
}

/**
 * Build the canonical onboarding profile from a raw survey payload
 * (authenticated submit, guest calculate, and guest migration all send the
 * same flat shape). Pure — country resolution happens in the caller.
 */
export function buildProfileFromSurvey(raw, country) {
  return {
    profile: {
      householdSize: clampInt(raw.householdSize, 1, 20, 1),
      country,
    },
    electricity: {
      kwhMonth: clampNumber(raw.electricityKwhMonth, 0, 100000, 0),
    },
    homeFuels: {
      enabled: raw.homeFuelsEnabled === "yes_fuels",
      selectedFuels: Array.isArray(raw.selectedFuels) ? raw.selectedFuels : [],
      gas: {
        value: clampNumber(raw.gasUsage?.value, 0, 100000, 0),
        unit: raw.gasUsage?.unit || "kwh",
      },
      lpg: {
        value: clampNumber(raw.lpgUsage?.value, 0, 100000, 0),
        unit: raw.lpgUsage?.unit || "litres",
      },
      heatingOil: {
        value: clampNumber(raw.heatingOilUsage?.value, 0, 100000, 0),
        unit: raw.heatingOilUsage?.unit || "litres",
      },
      coalKwhMonth: clampNumber(raw.coalKwhMonth, 0, 100000, 0),
      wood: {
        value: clampNumber(raw.woodUsage?.value, 0, 100000, 0),
        unit: raw.woodUsage?.unit || "kg",
        type: raw.woodType || "logs",
      },
      districtHeatKwhMonth: clampNumber(raw.districtHeatKwhMonth, 0, 100000, 0),
    },
    transport: {
      primaryMode: raw.primaryMode,
      carFuelType: raw.carFuelType,
      distanceRange: raw.distanceRange,
      kmPerDay: kmPerDayFrom(raw),
      occupancy: clampOccupancy(raw.occupancy),
      mileageBracket: raw.mileageBracket,
    },
    flights: {
      flightsPerYear:
        raw.flightsPerYear && typeof raw.flightsPerYear === "object"
          ? raw.flightsPerYear
          : {},
    },
    diet: {
      category: raw.dietCategory,
      mealsPerDay: clampInt(raw.mealsPerDay, 1, 10, 3),
    },
    lifestyle: {
      devices: {
        smartphone: {
          count: clampInt(raw.devices?.smartphone?.count, 0, 20, 1),
          replaceYears: clampInt(raw.devices?.smartphone?.replaceYears, 1, 30, 3),
        },
        laptop: {
          count: clampInt(raw.devices?.laptop?.count, 0, 20, 1),
          replaceYears: clampInt(raw.devices?.laptop?.replaceYears, 1, 30, 4),
        },
        tv: {
          count: clampInt(raw.devices?.tv?.count, 0, 20, 0),
          replaceYears: clampInt(raw.devices?.tv?.replaceYears, 1, 30, 8),
        },
      },
      hotel: {
        nightsPerYear: clampInt(raw.hotelNightsPerYear, 0, 366, 0),
        roomOccupancy: clampOccupancy(raw.hotelRoomOccupancy),
      },
      water: (() => {
        const value = clampNumber(raw.waterUsage?.value, 0, 1000000, 0);
        const unit = raw.waterUsage?.unit || "m3";
        let m3PerMonth = value;
        if (unit === "litres") m3PerMonth = value / 1000;
        else if (unit === "gallons") m3PerMonth = value * US_GALLON_TO_M3;
        return { usageValue: value, usageUnit: unit, usageM3Month: m3PerMonth };
      })(),
      clothing: {
        tshirts: clothingItem(raw.clothing?.tshirts),
        jeans: clothingItem(raw.clothing?.jeans),
        shoes: clothingItem(raw.clothing?.shoes),
      },
    },
  };
}

/** Recursively drop undefined/null so Firestore set() never rejects. */
export function sanitizeForFirestore(obj) {
  const clean = {};
  for (const [k, v] of Object.entries(obj)) {
    if (v === undefined || v === null) continue;
    if (Array.isArray(v)) clean[k] = v;
    else if (typeof v === "object") clean[k] = sanitizeForFirestore(v);
    else clean[k] = v;
  }
  return clean;
}
