// Read-only audit of the emission-factor collections in Firestore.
// Compares every factor against plausibility ranges from published sources
// (DEFRA 2024/25 conversion factors, IEA grid intensities, Poore & Nemecek
// 2018 diet footprints, Cornell CHSB hotel benchmarks) and runs internal
// consistency checks the data allows (bracket monotonicity, cabin-class
// ordering, SUM ≈ parts, AC physics, per-capita ↔ per-day agreement).
//
// It never writes anything. Findings:
//   ERROR = value the app would show users is implausible, or a doc the
//           engine constructs IDs for is missing (it would fall back)
//   WARN  = outside the comfortable band or an internal inconsistency —
//           worth eyeballing, not necessarily wrong
//
// Usage (from backend/):
//   node scripts/auditFactors.js              # report to stdout
//   node scripts/auditFactors.js --json out.json   # also dump raw docs+findings
//
// Credentials: uses src/config/firebase-service-account.json if present
// (i.e. on the VM), else GOOGLE_APPLICATION_CREDENTIALS, else gcloud ADC.

import admin from "firebase-admin";
import { readFileSync, writeFileSync, existsSync } from "fs";
import path from "path";
import { fileURLToPath } from "url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));

// ---------------------------------------------------------------------------
// Init (read-only)
// ---------------------------------------------------------------------------
const saPath = path.resolve(__dirname, "../src/config/firebase-service-account.json");
if (!admin.apps.length) {
  if (existsSync(saPath)) {
    const sa = JSON.parse(readFileSync(saPath));
    admin.initializeApp({
      credential: admin.credential.cert(sa),
      projectId: sa.project_id,
    });
  } else {
    admin.initializeApp({
      credential: admin.credential.applicationDefault(),
      projectId: process.env.GCLOUD_PROJECT || "ecocue-eb2d3",
    });
    console.log(
      "(no service-account file — using application-default credentials)"
    );
  }
}
const db = admin.firestore();

// ---------------------------------------------------------------------------
// Reference ranges. [min, max] = plausible band; outside = ERROR.
// "soft" bands (where given) = comfortable band; outside soft but inside
// hard = WARN. Sources noted per block.
// ---------------------------------------------------------------------------

// IEA/DEFRA international electricity, WTW-ish kg CO2e/kWh
const GRID_SPOT = {
  united_kingdom: [0.18, 0.34],
  france: [0.02, 0.13],
  norway: [0.004, 0.06],
  sweden: [0.005, 0.08],
  india: [0.55, 1.2],
  china: [0.45, 0.85],
  united_states: [0.28, 0.55],
  united_arab_emirates: [0.32, 0.68],
  saudi_arabia: [0.45, 0.85],
  australia: [0.45, 0.95],
  germany: [0.28, 0.58],
  japan: [0.38, 0.65],
  canada: [0.08, 0.28],
  brazil: [0.04, 0.25],
};

// DEFRA 2024 WTW, native units
const FUEL_RANGES = {
  natural_gas_kwh_net_cv: [0.17, 0.27],
  natural_gas_cubic_metres: [1.8, 2.8],
  lpg_litres: [1.35, 2.0],
  burning_oil_litres: [2.3, 3.6],
  coal_domestic_kwh_net_cv: [0.28, 0.5],
  wood_logs_kwh: [0.004, 0.08], // biogenic CO2 excluded
  wood_chips_kwh: [0.004, 0.08],
  wood_pellets_kwh: [0.004, 0.08],
  district_heat_and_steam_kwh: [0.03, 0.35],
};

const MILEAGE_BRACKETS = ["less_than_10", "10_15", "16_25", "25_plus"];
const ICE_FUELS = ["petrol", "diesel", "lpg"];

// Poore & Nemecek 2018 / Scarborough et al., kg CO2e per person-day
const FOOD_RANGES = {
  vegan: [1.2, 3.2],
  vegetarian: [2.0, 4.5],
  pescetarian: [2.5, 5.5],
  low_meat: [3.0, 6.5],
  high_meat: [5.0, 11.0],
};
const FOOD_ORDER = ["vegan", "vegetarian", "pescetarian", "low_meat", "high_meat"];

const FLIGHT_HAULS = ["short_haul", "medium_haul", "long_haul"];
const FLIGHT_CABINS = ["economy", "premium_economy", "business", "first"];
// per average flight, kg CO2e (no radiative forcing)
const FLIGHT_ECONOMY_RANGES = {
  short_haul: [80, 400],
  medium_haul: [250, 950],
  long_haul: [900, 3200],
};
// cabin multiplier vs economy (DEFRA class uplifts)
const CABIN_MULT = {
  premium_economy: [1.15, 2.3],
  business: [1.7, 4.6],
  first: [2.4, 7.5],
};

const APPLIANCE_RANGES = {
  washing_machine_eco_40_60: [0.4, 1.3],
  dishwasher_eco_program: [0.7, 1.6],
  tumble_dryer_heat_pump: [1.2, 2.8],
  tumble_dryer_vented_or_condenser: [2.2, 5.0],
};

// National per-person all-sector averages, kg CO2e/day (≈ tonnes/yr × 2.74)
const COUNTRY_AVG_SPOT = {
  qatar: [60, 160],
  united_arab_emirates: [40, 110],
  united_states: [30, 65],
  australia: [30, 70],
  china: [15, 35],
  united_kingdom: [8, 25],
  france: [8, 22],
  india: [4, 11],
  c_te_d_ivoire: [0.5, 6],
};

// ---------------------------------------------------------------------------
// Harness
// ---------------------------------------------------------------------------
const findings = []; // {level, collection, doc, message}
const dump = {};
const flag = (level, collection, doc, message) =>
  findings.push({ level, collection, doc, message });

const inRange = (v, [min, max]) => typeof v === "number" && v >= min && v <= max;
const fmt = (v) => (typeof v === "number" ? +v.toPrecision(4) : v);

async function fetchAll(collection) {
  const snap = await db.collection(collection).get();
  const docs = {};
  snap.forEach((d) => (docs[d.id] = d.data()));
  dump[collection] = docs;
  console.log(`  ${collection}: ${snap.size} docs`);
  return docs;
}

function checkNumeric(collection, docs, docId, field, range, { spot } = {}) {
  const doc = docs[docId];
  if (!doc) {
    flag("ERROR", collection, docId, "MISSING — engine will use its fallback");
    return null;
  }
  const v = doc[field];
  if (typeof v !== "number" || !Number.isFinite(v)) {
    flag("ERROR", collection, docId, `field ${field} missing/non-numeric (${v})`);
    return null;
  }
  if (v === 0) {
    flag("WARN", collection, docId, `${field} is exactly 0 — real or unfilled row?`);
  } else if (!inRange(v, range)) {
    flag(
      "ERROR",
      collection,
      docId,
      `${field}=${fmt(v)} outside plausible [${range[0]}, ${range[1]}]`
    );
  } else if (spot && !inRange(v, spot)) {
    flag(
      "WARN",
      collection,
      docId,
      `${field}=${fmt(v)} outside reference band [${spot[0]}, ${spot[1]}] for this doc`
    );
  }
  return v;
}

// ---------------------------------------------------------------------------
// Audits
// ---------------------------------------------------------------------------
async function auditElectricity() {
  const docs = await fetchAll("electricity_efs");
  for (const [id, d] of Object.entries(docs)) {
    checkNumeric("electricity_efs", docs, id, "SUM", [0.004, 1.6], {
      spot: GRID_SPOT[id],
    });
    // internal consistency: SUM ≈ generation + td + wtt when parts present
    const parts = (d.generation || 0) + (d.td || 0) + (d.wtt || 0);
    if (parts > 0 && typeof d.SUM === "number" && d.SUM > 0) {
      const drift = Math.abs(d.SUM - parts) / d.SUM;
      if (drift > 0.15) {
        flag(
          "WARN",
          "electricity_efs",
          id,
          `SUM=${fmt(d.SUM)} vs generation+td+wtt=${fmt(parts)} (${Math.round(drift * 100)}% apart)`
        );
      }
    }
  }
  return docs;
}

async function auditFuels() {
  const docs = await fetchAll("fuel_efs");
  for (const [id, range] of Object.entries(FUEL_RANGES)) {
    checkNumeric("fuel_efs", docs, id, "WTW_kgCO2e", range);
  }
  for (const [id, d] of Object.entries(docs)) {
    if (
      typeof d.WTW_kgCO2e === "number" &&
      typeof d.TTW_kgCO2e === "number" &&
      d.TTW_kgCO2e > 0 &&
      d.WTW_kgCO2e < d.TTW_kgCO2e
    ) {
      flag("ERROR", "fuel_efs", id, `WTW (${fmt(d.WTW_kgCO2e)}) < TTW (${fmt(d.TTW_kgCO2e)}) — well-to-wheel can't be below tank-to-wheel`);
    }
  }
}

async function auditCars() {
  const docs = await fetchAll("car_mileage_efs");
  for (const fuel of ICE_FUELS) {
    const values = [];
    for (const bracket of MILEAGE_BRACKETS) {
      const v = checkNumeric(
        "car_mileage_efs",
        docs,
        `${fuel}_${bracket}`,
        "WTW_kgCO2e_per_vehicle_km",
        [0.04, 0.45]
      );
      values.push(v);
    }
    // better mileage must mean lower EF
    for (let i = 1; i < values.length; i++) {
      if (values[i - 1] !== null && values[i] !== null && values[i] >= values[i - 1]) {
        flag(
          "ERROR",
          "car_mileage_efs",
          `${fuel}_${MILEAGE_BRACKETS[i]}`,
          `EF (${fmt(values[i])}) not below the worse bracket ${MILEAGE_BRACKETS[i - 1]} (${fmt(values[i - 1])})`
        );
      }
    }
  }

  const carDocs = await fetchAll("transport_car_efs");
  for (const [id, d] of Object.entries(carDocs)) {
    const range = id.endsWith("_car_battery_ev")
      ? [0.003, 0.25]
      : id.endsWith("_taxi")
        ? [0.08, 0.45]
        : [0.003, 0.5];
    checkNumeric("transport_car_efs", carDocs, id, "EF_kgCO2e_per_unit", range);
  }
}

async function auditPublicTransport() {
  const bus = await fetchAll("transport_bus_efs");
  for (const id of Object.keys(bus)) {
    checkNumeric("transport_bus_efs", bus, id, "EF_kgCO2e_per_unit", [0.015, 0.25]);
  }
  const rail = await fetchAll("transport_rail_efs");
  for (const id of Object.keys(rail)) {
    checkNumeric("transport_rail_efs", rail, id, "EF_kgCO2e_per_unit", [0.002, 0.16]);
  }
  const micro = await fetchAll("micromobility_efs").catch(() => ({}));
  for (const id of Object.keys(micro)) {
    checkNumeric("micromobility_efs", micro, id, "EF_kgCO2e_per_unit", [0.0005, 0.04]);
  }
}

async function auditFlights() {
  const docs = await fetchAll("flight_efs");
  for (const haul of FLIGHT_HAULS) {
    const econRange = FLIGHT_ECONOMY_RANGES[haul];
    const econ = checkNumeric(
      "flight_efs",
      docs,
      `${haul}_economy`,
      "EF_kgCO2e_per_avg_flight",
      econRange
    );
    for (const cabin of FLIGHT_CABINS.slice(1)) {
      const id = `${haul}_${cabin}`;
      const v = checkNumeric(
        "flight_efs",
        docs,
        id,
        "EF_kgCO2e_per_avg_flight",
        [econRange[0], econRange[1] * 7.5]
      );
      if (v !== null && econ !== null && econ > 0) {
        const mult = v / econ;
        const [lo, hi] = CABIN_MULT[cabin];
        if (mult < 1) {
          flag("ERROR", "flight_efs", id, `cheaper than economy (${fmt(mult)}×)`);
        } else if (mult < lo || mult > hi) {
          flag(
            "WARN",
            "flight_efs",
            id,
            `${fmt(mult)}× economy — outside usual ${cabin} uplift [${lo}, ${hi}]`
          );
        }
      }
    }
  }
  // longer haul must cost more, per cabin
  for (const cabin of FLIGHT_CABINS) {
    let prev = null;
    for (const haul of FLIGHT_HAULS) {
      const v = docs[`${haul}_${cabin}`]?.EF_kgCO2e_per_avg_flight;
      if (typeof v === "number" && typeof prev === "number" && v <= prev) {
        flag("ERROR", "flight_efs", `${haul}_${cabin}`, `not above the shorter haul (${fmt(v)} ≤ ${fmt(prev)})`);
      }
      if (typeof v === "number") prev = v;
    }
  }
}

async function auditFood() {
  const docs = await fetchAll("food_efs");
  let prev = null;
  for (const diet of FOOD_ORDER) {
    const v = checkNumeric("food_efs", docs, diet, "EF_kgCO2e_per_day", FOOD_RANGES[diet]);
    if (v !== null && prev !== null && v <= prev) {
      flag("ERROR", "food_efs", diet, `not above the lighter diet before it (${fmt(v)} ≤ ${fmt(prev)})`);
    }
    if (v !== null) prev = v;
  }
}

async function auditHotelsWaterAppliancesAc() {
  const hotels = await fetchAll("hotel_efs");
  const HOTEL_SPOT = { india: [35, 130], united_kingdom: [5, 35], united_states: [12, 65] };
  for (const id of Object.keys(hotels)) {
    checkNumeric("hotel_efs", hotels, id, "kgCO2e_per_room_night", [2, 160], {
      spot: HOTEL_SPOT[id],
    });
  }

  const water = await fetchAll("water_efs");
  checkNumeric("water_efs", water, "water_supply", "kgCO2e", [0.05, 0.45]);
  checkNumeric("water_efs", water, "water_treatment", "kgCO2e", [0.05, 0.5]);

  const appliances = await fetchAll("appliance_kwh_defaults");
  for (const [id, range] of Object.entries(APPLIANCE_RANGES)) {
    checkNumeric("appliance_kwh_defaults", appliances, id, "typical_kWh", range);
  }

  // AC docs are {tons}_{seer}; physics says full-load kW = tons × 12 / SEER
  const ac = await fetchAll("ac_estimation_factors");
  for (const [id, d] of Object.entries(ac)) {
    const m = id.match(/^([\d.]+)_([\d.]+)$/);
    const v = d.kWh_per_hour_full_load;
    if (!m || typeof v !== "number") {
      flag("WARN", "ac_estimation_factors", id, `unparseable doc ID or missing kWh_per_hour_full_load`);
      continue;
    }
    const expected = (parseFloat(m[1]) * 12) / parseFloat(m[2]);
    const drift = Math.abs(v - expected) / expected;
    if (drift > 0.3) {
      flag(
        "WARN",
        "ac_estimation_factors",
        id,
        `${fmt(v)} kWh/h vs physics-expected ~${fmt(expected)} (tons×12/SEER)`
      );
    }
  }
}

async function auditCountryAveragesAndCoverage(gridDocs) {
  const docs = await fetchAll("country_co2e_averages");
  let missingGrid = 0;
  for (const [id, d] of Object.entries(docs)) {
    checkNumeric("country_co2e_averages", docs, id, "avgKgCO2ePerDay", [0.05, 170], {
      spot: COUNTRY_AVG_SPOT[id],
    });
    // internal consistency: per-day ↔ per-capita-per-year
    const yr = d.ghgPerCapitaExclLUCF;
    if (typeof yr === "number" && yr > 0 && typeof d.avgKgCO2ePerDay === "number") {
      const expected = (yr * 1000) / 365;
      const drift = Math.abs(d.avgKgCO2ePerDay - expected) / expected;
      if (drift > 0.1) {
        flag(
          "WARN",
          "country_co2e_averages",
          id,
          `avgKgCO2ePerDay=${fmt(d.avgKgCO2ePerDay)} but per-capita ${fmt(yr)} t/yr implies ~${fmt(expected)}`
        );
      }
    }
    if (!gridDocs[id]) missingGrid++;
  }
  if (missingGrid > 0) {
    flag(
      "WARN",
      "coverage",
      "-",
      `${missingGrid}/${Object.keys(docs).length} countries in country_co2e_averages have no electricity_efs doc (grid lookups for them fall back to 0.4)`
    );
  }
}

// ---------------------------------------------------------------------------
// Run
// ---------------------------------------------------------------------------
console.log("Fetching factor collections (read-only)…");
const gridDocs = await auditElectricity();
await auditFuels();
await auditCars();
await auditPublicTransport();
await auditFlights();
await auditFood();
await auditHotelsWaterAppliancesAc();
await auditCountryAveragesAndCoverage(gridDocs);

const errors = findings.filter((f) => f.level === "ERROR");
const warns = findings.filter((f) => f.level === "WARN");

console.log("\n================ FACTOR AUDIT ================");
for (const f of [...errors, ...warns]) {
  console.log(`${f.level.padEnd(5)} ${f.collection}/${f.doc}: ${f.message}`);
}
console.log("==============================================");
console.log(`${errors.length} errors, ${warns.length} warnings.`);
if (errors.length === 0 && warns.length === 0) {
  console.log("All factors within plausible published ranges. ✅");
} else if (errors.length === 0) {
  console.log("No implausible values — warnings are worth an eyeball, not urgent.");
}

const jsonIdx = process.argv.indexOf("--json");
if (jsonIdx !== -1) {
  const out = process.argv[jsonIdx + 1] || "factor-audit.json";
  writeFileSync(out, JSON.stringify({ findings, collections: dump }, null, 2));
  console.log(`Raw dump + findings written to ${out}`);
}
process.exit(0);
