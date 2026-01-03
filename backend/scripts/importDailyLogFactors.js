/**
 * Import Daily Log Factors to Firestore
 *
 * This script imports NEW factor sheets from EcoCue_master_factors_and_mapping_v4.xlsx
 * that are needed for daily log carbon calculations:
 *
 * 1. AC_Estimation_Watts -> ac_estimation_factors
 * 2. Appliance_kWh_defaults -> appliance_kwh_defaults
 * 3. Water_EFs_UK2025 -> water_efs
 * 4. Transport_Micromobility_and_Wal -> micromobility_efs
 *
 * Run with: npm run import:daily-log-factors
 */

import xlsx from "xlsx";
import { admin, db } from "../src/config/firebase.js";
import path from "path";
import { fileURLToPath } from "url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Path to Excel file (v4)
const EXCEL_PATH = path.resolve(
  __dirname,
  "../EcoCue_master_factors_and_mapping_v4.xlsx"
);

const FieldValue = admin.firestore.FieldValue;

/**
 * Helper function to create valid Firebase document ID
 */
function sanitizeDocId(str) {
  if (!str) return "unknown";
  return str
    .toString()
    .toLowerCase()
    .replace(/[^a-z0-9]/g, "_")
    .replace(/_+/g, "_")
    .replace(/^_|_$/g, "");
}

/**
 * Import AC Estimation Factors
 * Sheet: AC_Estimation_Watts
 * Collection: ac_estimation_factors
 *
 * Doc ID format: {size_ton}_{seer}
 * Fields: ac_size_ton, seer, kWh_per_hour_full_load
 */
async function importACEstimationFactors(workbook) {
  console.log("\n=== Importing AC Estimation Factors ===");
  const sheet = workbook.Sheets["AC_Estimation_Watts"];
  if (!sheet) {
    console.error("Sheet 'AC_Estimation_Watts' not found");
    return;
  }

  const data = xlsx.utils.sheet_to_json(sheet);
  const collection = db.collection("ac_estimation_factors");
  const batch = db.batch();
  let count = 0;

  for (const row of data) {
    // Try different possible column name variations
    const sizeTon = row["AC_size_ton"] || row["ac_size_ton"] || row["Size_ton"] || row["size_ton"];
    const seer = row["SEER"] || row["seer"];
    const kwhPerHour = row["kWh_per_hour_full_load"] || row["kWh_per_hour"] || row["kWh/hour"];

    if (sizeTon !== undefined && seer !== undefined && kwhPerHour !== undefined) {
      const docId = `${sizeTon}_${seer}`;
      const docRef = collection.doc(docId);
      batch.set(docRef, {
        ac_size_ton: parseFloat(sizeTon),
        seer: parseFloat(seer),
        kWh_per_hour_full_load: parseFloat(kwhPerHour),
        lastUpdated: FieldValue.serverTimestamp(),
      });
      count++;
      console.log(`  Created: ${docId} (kWh/hr: ${kwhPerHour})`);
    }
  }

  if (count > 0) {
    await batch.commit();
    console.log(`Imported ${count} AC estimation factors`);
  } else {
    console.log("No AC estimation factors found to import");
  }
}

/**
 * Import Appliance kWh Defaults
 * Sheet: Appliance_kWh_defaults
 * Collection: appliance_kwh_defaults
 *
 * Doc ID format: sanitized appliance name
 * Fields: appliance, typical_kWh
 */
async function importApplianceDefaults(workbook) {
  console.log("\n=== Importing Appliance kWh Defaults ===");
  const sheet = workbook.Sheets["Appliance_kWh_defaults"];
  if (!sheet) {
    console.error("Sheet 'Appliance_kWh_defaults' not found");
    return;
  }

  const data = xlsx.utils.sheet_to_json(sheet);
  const collection = db.collection("appliance_kwh_defaults");
  const batch = db.batch();
  let count = 0;

  for (const row of data) {
    const appliance = row["Appliance"] || row["appliance"];
    const typicalKwh = row["Typical_kWh"] || row["typical_kWh"] || row["kWh"];

    if (appliance && typicalKwh !== undefined) {
      const docId = sanitizeDocId(appliance);
      const docRef = collection.doc(docId);
      batch.set(docRef, {
        appliance: appliance,
        typical_kWh: parseFloat(typicalKwh),
        lastUpdated: FieldValue.serverTimestamp(),
      });
      count++;
      console.log(`  Created: ${docId} (kWh: ${typicalKwh})`);
    }
  }

  if (count > 0) {
    await batch.commit();
    console.log(`Imported ${count} appliance kWh defaults`);
  } else {
    console.log("No appliance defaults found to import");
  }
}

/**
 * Import Water Emission Factors
 * Sheet: Water_EFs_UK2025
 * Collection: water_efs
 *
 * Doc ID format: sanitized activity name
 * Fields: activity, unit, kgCO2e
 */
async function importWaterEFs(workbook) {
  console.log("\n=== Importing Water EFs ===");
  const sheet = workbook.Sheets["Water_EFs_UK2025"];
  if (!sheet) {
    console.error("Sheet 'Water_EFs_UK2025' not found");
    return;
  }

  const data = xlsx.utils.sheet_to_json(sheet);
  const collection = db.collection("water_efs");
  const batch = db.batch();
  let count = 0;

  for (const row of data) {
    const activity = row["Activity"] || row["activity"];
    const unit = row["Unit"] || row["unit"];
    const kgCO2e = row["kgCO2e"] || row["KgCO2e"] || row["EF_kgCO2e"];

    if (activity && kgCO2e !== undefined) {
      const docId = sanitizeDocId(activity);
      const docRef = collection.doc(docId);
      batch.set(docRef, {
        activity: activity,
        unit: unit || "cubic metre",
        kgCO2e: parseFloat(kgCO2e),
        source: row["Source"] || "UK Government GHG Conversion Factors 2025",
        lastUpdated: FieldValue.serverTimestamp(),
      });
      count++;
      console.log(`  Created: ${docId} (kgCO2e: ${kgCO2e})`);
    }
  }

  if (count > 0) {
    await batch.commit();
    console.log(`Imported ${count} water emission factors`);
  } else {
    console.log("No water EFs found to import");
  }
}

/**
 * Import Micromobility & Walking Emission Factors
 * Sheet: Transport_Micromobility_and_Wal
 * Collection: micromobility_efs
 *
 * Doc ID format: {country}_{travel_category}
 * Fields: country, travelCategory, unit, EF_kgCO2e_per_unit
 */
async function importMicromobilityEFs(workbook) {
  console.log("\n=== Importing Micromobility EFs ===");
  const sheet = workbook.Sheets["Transport_Micromobility_and_Wal"];
  if (!sheet) {
    console.error("Sheet 'Transport_Micromobility_and_Wal' not found");
    return;
  }

  const data = xlsx.utils.sheet_to_json(sheet);
  const collection = db.collection("micromobility_efs");

  // Use multiple batches for large datasets
  const batches = [];
  let currentBatch = db.batch();
  let batchCount = 0;
  let totalCount = 0;

  for (const row of data) {
    const country = row["Country"] || row["country"];
    const category = row["TravelCategory"] || row["travelCategory"] || row["Travel_Category"];
    const unit = row["Unit"] || row["unit"];
    const ef = row["EF_kgCO2e_per_unit"] || row["EF_kgCO2e"] || row["kgCO2e_per_unit"];

    if (country && category) {
      const docId = `${sanitizeDocId(country)}_${sanitizeDocId(category)}`;
      const docRef = collection.doc(docId);
      currentBatch.set(docRef, {
        country: country,
        travelCategory: category,
        unit: unit || "passenger-km",
        EF_kgCO2e_per_unit: parseFloat(ef) || 0,
        lastUpdated: FieldValue.serverTimestamp(),
      });
      totalCount++;
      batchCount++;

      // Firestore batch limit is 500 operations
      if (batchCount >= 450) {
        batches.push(currentBatch);
        currentBatch = db.batch();
        batchCount = 0;
      }
    }
  }

  // Add remaining batch
  if (batchCount > 0) {
    batches.push(currentBatch);
  }

  // Commit all batches
  for (const batch of batches) {
    await batch.commit();
  }

  console.log(`Imported ${totalCount} micromobility emission factors (${batches.length} batches)`);
}

/**
 * Main import function
 */
async function importDailyLogFactors() {
  console.log("========================================");
  console.log("EcoCue Daily Log Factors Import Script");
  console.log("========================================");
  console.log(`\nReading Excel file: ${EXCEL_PATH}`);

  try {
    const workbook = xlsx.readFile(EXCEL_PATH);

    console.log("\nAvailable sheets:", workbook.SheetNames.join(", "));

    // Import all new daily log factor sheets
    await importACEstimationFactors(workbook);
    await importApplianceDefaults(workbook);
    await importWaterEFs(workbook);
    await importMicromobilityEFs(workbook);

    console.log("\n========================================");
    console.log("Import completed successfully!");
    console.log("========================================");
    console.log("\nCollections created/updated:");
    console.log("  - ac_estimation_factors");
    console.log("  - appliance_kwh_defaults");
    console.log("  - water_efs");
    console.log("  - micromobility_efs");
  } catch (error) {
    console.error("\nImport failed:", error);
    throw error;
  }
}

// Run if executed directly
importDailyLogFactors()
  .then(() => {
    console.log("\nScript execution completed.");
    process.exit(0);
  })
  .catch((error) => {
    console.error("\nScript execution failed:", error);
    process.exit(1);
  });

export { importDailyLogFactors };
