import xlsx from "xlsx";
import { admin, db } from "../config/firebase.js";
import path from "path";
import { fileURLToPath } from "url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Path to Excel file
const EXCEL_PATH = path.resolve(
  __dirname,
  "../../Country average CO2e per day emissions.xlsx"
);

const FieldValue = admin.firestore.FieldValue;

/**
 * Helper function to create valid Firebase document ID
 */
function sanitizeDocId(str) {
  return str
    .toLowerCase()
    .replace(/[^a-z0-9]/g, "_")
    .replace(/_+/g, "_")
    .replace(/^_|_$/g, "");
}

/**
 * Import Country CO2e Averages
 * Collection: country_co2e_averages
 */
async function importCountryCO2eAverages() {
  console.log("========================================");
  console.log("Country CO2e Averages Import Script");
  console.log("========================================");
  console.log(`\nReading Excel file: ${EXCEL_PATH}`);

  try {
    const workbook = xlsx.readFile(EXCEL_PATH);
    const sheetName = workbook.SheetNames[0];
    const sheet = workbook.Sheets[sheetName];

    if (!sheet) {
      console.error("Sheet not found");
      return;
    }

    const data = xlsx.utils.sheet_to_json(sheet);
    const collection = db.collection("country_co2e_averages");
    let count = 0;

    // Use multiple batches for large datasets (Firestore limit is 500 per batch)
    const batches = [];
    let currentBatch = db.batch();
    let batchCount = 0;

    for (const row of data) {
      const country = row["Country"];
      const iso3 = row["ISO3"];
      const avgKgCO2ePerDay = row["Avg_kgCO2e_per_day_excl_LUCF"];

      if (country && avgKgCO2ePerDay) {
        // Use country name as document ID (sanitized)
        const docId = sanitizeDocId(country);
        const docRef = collection.doc(docId);

        currentBatch.set(docRef, {
          country: country,
          iso3: iso3 || "",
          avgKgCO2ePerDay: parseFloat(avgKgCO2ePerDay) || 0,
          latestYear: row["LatestYear"] || 2024,
          // Also store the version with land use for reference
          avgKgCO2ePerDayInclLU: parseFloat(row["Avg_kgCO2e_per_day_incl_LU"]) || 0,
          ghgPerCapitaInclLU: parseFloat(row["GHG_per_capita_tCO2e_yr_incl_LU"]) || 0,
          ghgPerCapitaExclLUCF: parseFloat(row["GHG_per_capita_tCO2e_yr_excl_LUCF"]) || 0,
          lastUpdated: FieldValue.serverTimestamp(),
        });

        count++;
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

    console.log(`\nImported ${count} country CO2e averages (${batches.length} batches)`);
    console.log("\n========================================");
    console.log("Import completed successfully!");
    console.log("========================================");
  } catch (error) {
    console.error("\nImport failed:", error);
    throw error;
  }
}

// Run if executed directly
if (import.meta.url === `file://${process.argv[1]}`) {
  importCountryCO2eAverages()
    .then(() => {
      console.log("\nScript execution completed.");
      process.exit(0);
    })
    .catch((error) => {
      console.error("\nScript execution failed:", error);
      process.exit(1);
    });
}

export { importCountryCO2eAverages };
