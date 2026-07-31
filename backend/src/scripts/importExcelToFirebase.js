import xlsx from "xlsx";
import { admin, db } from "../config/firebase.js";
import path from "path";
import { fileURLToPath } from "url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Path to Excel file
const EXCEL_PATH = path.resolve(
  __dirname,
  "../../EcoCue_master_factors_and_mapping_v4.xlsx"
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
 * Import Electricity EFs by Country
 * Sheet: Electricity_EFs_by_country
 * Collection: electricity_efs
 */
async function importElectricityEFs(workbook) {
  console.log("\n=== Importing Electricity EFs ===");
  const sheet = workbook.Sheets["Electricity_EFs_by_country"];
  if (!sheet) {
    console.error("Sheet 'Electricity_EFs_by_country' not found");
    return;
  }

  const data = xlsx.utils.sheet_to_json(sheet);
  const collection = db.collection("electricity_efs");
  const batch = db.batch();
  let count = 0;

  for (const row of data) {
    // Get the SUM column (EF_WTW_kgCO2e_per_kWh or similar)
    const country = row["Country"];
    // Try different possible column names
    const sumValue =
      row["SUM"] ||
      row["EF_WTW_kgCO2e_per_kWh"] ||
      row["WTW"] ||
      row["Total"] ||
      0;

    if (country && sumValue) {
      const docId = sanitizeDocId(country);
      const docRef = collection.doc(docId);
      batch.set(docRef, {
        country: country,
        SUM: parseFloat(sumValue) || 0,
        generation: parseFloat(row["EF_Generation_kgCO2e_per_kWh"]) || 0,
        transmission:
          parseFloat(row["EF_TandD_kgCO2e_per_kWh"]) ||
          parseFloat(row["EF_T&D_kgCO2e_per_kWh"]) ||
          0,
        wtt: parseFloat(row["EF_WTT_kgCO2e_per_kWh"]) || 0,
        year: row["Year"] || 2025,
        lastUpdated: FieldValue.serverTimestamp(),
      });
      count++;
    }
  }

  await batch.commit();
  console.log(`Imported ${count} electricity emission factors`);
}

/**
 * Import Fuel EFs UK 2025
 * Sheet: Fuel_EFs_UK2025
 * Collection: fuel_efs
 */
async function importFuelEFs(workbook) {
  console.log("\n=== Importing Fuel EFs ===");
  const sheet = workbook.Sheets["Fuel_EFs_UK2025"];
  if (!sheet) {
    console.error("Sheet 'Fuel_EFs_UK2025' not found");
    return;
  }

  const data = xlsx.utils.sheet_to_json(sheet);
  const collection = db.collection("fuel_efs");
  const batch = db.batch();
  let count = 0;

  for (const row of data) {
    const fuel = row["Fuel"];
    const unit = row["Unit"];

    if (fuel && unit) {
      const docId = `${sanitizeDocId(fuel)}_${sanitizeDocId(unit)}`;
      const docRef = collection.doc(docId);
      batch.set(docRef, {
        fuel: fuel,
        unit: unit,
        TTW_kgCO2e: parseFloat(row["TTW_kgCO2e"]) || 0,
        WTT_kgCO2e: parseFloat(row["WTT_kgCO2e"]) || 0,
        WTW_kgCO2e: parseFloat(row["WTW_kgCO2e"]) || 0,
        source: row["Source"] || "UK Government GHG Conversion Factors 2025",
        year: row["Year"] || 2025,
        lastUpdated: FieldValue.serverTimestamp(),
      });
      count++;
    }
  }

  await batch.commit();
  console.log(`Imported ${count} fuel emission factors`);
}

/**
 * Import Transport Cars and Motorbikes (EV factors by country)
 * Sheet: Transport_Cars_and_Motorbikes
 * Collection: transport_car_efs
 */
async function importTransportCarEFs(workbook) {
  console.log("\n=== Importing Transport Car EFs (EV by country) ===");
  const sheet = workbook.Sheets["Transport_Cars_and_Motorbikes"];
  if (!sheet) {
    console.error("Sheet 'Transport_Cars_and_Motorbikes' not found");
    return;
  }

  const data = xlsx.utils.sheet_to_json(sheet);
  const collection = db.collection("transport_car_efs");
  let count = 0;

  // Use multiple batches for large datasets (Firestore limit is 500 per batch)
  const batches = [];
  let currentBatch = db.batch();
  let batchCount = 0;

  for (const row of data) {
    const country = row["Country"];
    const category = row["TravelCategory"];

    if (country && category) {
      const docId = `${sanitizeDocId(country)}_${sanitizeDocId(category)}`;
      const docRef = collection.doc(docId);
      currentBatch.set(docRef, {
        country: country,
        travelCategory: category,
        unit: row["Unit"] || "vehicle-km",
        EF_kgCO2e_per_unit: parseFloat(row["EF_kgCO2e_per_unit"]) || 0,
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

  console.log(
    `Imported ${count} transport car emission factors (${batches.length} batches)`
  );
}

/**
 * Import Car EFs by Mileage
 * Sheet: Car_EFs_by_Mileage
 * Collection: car_mileage_efs
 */
async function importCarMileageEFs(workbook) {
  console.log("\n=== Importing Car Mileage EFs ===");
  const sheet = workbook.Sheets["Car_EFs_by_Mileage"];
  if (!sheet) {
    console.error("Sheet 'Car_EFs_by_Mileage' not found");
    return;
  }

  const data = xlsx.utils.sheet_to_json(sheet);
  const collection = db.collection("car_mileage_efs");
  const batch = db.batch();
  let count = 0;

  // Map Excel fuel names to backend fuel types
  const fuelTypeMap = {
    "petrol (average biofuel blend)": "petrol",
    "diesel (average biofuel blend)": "diesel",
    "lpg": "lpg",
  };

  // Map Excel mileage brackets to backend format
  // Note: Excel uses en-dash "–" (U+2013) not hyphen "-" (U+002D)
  const mileageBracketMap = {
    "<10 km/l": "under_10",
    "10-15 km/l": "10_15",
    "10–15 km/l": "10_15",  // en-dash version
    "16-25 km/l": "16_25",
    "16–25 km/l": "16_25",  // en-dash version
    "25+ km/l": "over_25",
  };

  for (const row of data) {
    const fuel = row["Fuel"];
    const mileageBracket = row["MileageBracket"];

    if (fuel && mileageBracket) {
      // Get mapped values
      const fuelType = fuelTypeMap[fuel.toLowerCase()] || sanitizeDocId(fuel);
      const mileageKey = mileageBracketMap[mileageBracket] || sanitizeDocId(mileageBracket);

      const docId = `${fuelType}_${mileageKey}`;
      const docRef = collection.doc(docId);
      batch.set(docRef, {
        fuel: fuel,
        fuelType: fuelType,
        mileageBracket: mileageBracket,
        mileageKey: mileageKey,
        representative_km_per_l:
          parseFloat(row["Representative_km_per_l"]) || 0,
        TTW_kgCO2e_per_vehicle_km:
          parseFloat(row["TTW_kgCO2e_per_vehicle_km"]) || 0,
        WTT_kgCO2e_per_vehicle_km:
          parseFloat(row["WTT_kgCO2e_per_vehicle_km"]) || 0,
        WTW_kgCO2e_per_vehicle_km:
          parseFloat(row["WTW_kgCO2e_per_vehicle_km"]) || 0,
        notes: row["Notes"] || "",
        lastUpdated: FieldValue.serverTimestamp(),
      });
      console.log(`  Created: ${docId} (EF: ${row["WTW_kgCO2e_per_vehicle_km"]})`);
      count++;
    }
  }

  await batch.commit();
  console.log(`Imported ${count} car mileage emission factors`);
}

/**
 * Import Flight EFs
 * Sheet: Flight_EFs
 * Collection: flight_efs
 */
async function importFlightEFs(workbook) {
  console.log("\n=== Importing Flight EFs ===");
  const sheet = workbook.Sheets["Flight_EFs"];
  if (!sheet) {
    console.error("Sheet 'Flight_EFs' not found");
    return;
  }

  const data = xlsx.utils.sheet_to_json(sheet);
  const collection = db.collection("flight_efs");
  const batch = db.batch();
  let count = 0;

  // Map Excel flight types to backend haul types
  const flightTypeMap = {
    "short-range": "short_haul",
    "short_range": "short_haul",
    "mid-range": "medium_haul",
    "mid_range": "medium_haul",
    "long-range": "long_haul",
    "long_range": "long_haul",
  };

  // Map cabin classes (lowercase, underscores)
  const cabinClassMap = {
    "economy": "economy",
    "premium economy": "premium_economy",
    "premium_economy": "premium_economy",
    "business": "business",
    "first": "first",
  };

  for (const row of data) {
    const flightType = row["FlightType"];
    const cabinClass = row["CabinClass"];

    if (flightType && cabinClass) {
      // Map to backend expected format
      const haulType = flightTypeMap[flightType.toLowerCase().replace(/-/g, "_")] || sanitizeDocId(flightType);
      const cabin = cabinClassMap[cabinClass.toLowerCase()] || sanitizeDocId(cabinClass);

      const docId = `${haulType}_${cabin}`;
      const docRef = collection.doc(docId);
      batch.set(docRef, {
        flightType: flightType,
        haulType: haulType,
        cabinClass: cabinClass,
        cabinKey: cabin,
        avgDistance_km: parseFloat(row["AvgDistance_km"]) || 0,
        duration: row["Duration"] || "",
        EF_kgCO2e_per_pkm: parseFloat(row["EF_kgCO2e_per_pkm"]) || 0,
        EF_kgCO2e_per_avg_flight:
          parseFloat(row["EF_kgCO2e_per_avg_flight"]) || 0,
        lastUpdated: FieldValue.serverTimestamp(),
      });
      console.log(`  Created: ${docId} (EF: ${row["EF_kgCO2e_per_avg_flight"]})`);
      count++;
    }
  }

  await batch.commit();
  console.log(`Imported ${count} flight emission factors`);
}

/**
 * Import Food EFs
 * Sheet: Food_EFs
 * Collection: food_efs
 */
async function importFoodEFs(workbook) {
  console.log("\n=== Importing Food EFs ===");
  const sheet = workbook.Sheets["Food_EFs"];
  if (!sheet) {
    console.error("Sheet 'Food_EFs' not found");
    return;
  }

  const data = xlsx.utils.sheet_to_json(sheet);
  const collection = db.collection("food_efs");
  const batch = db.batch();
  let count = 0;

  // Map Excel diet categories to backend diet category keys
  const dietCategoryMap = {
    "vegan": "vegan",
    "vegetarian": "vegetarian",
    "pescetarian": "pescetarian",
    "non-veg (but no beef)": "low_meat",
    "non_veg__but_no_beef_": "low_meat",
    "non-veg (with beef)": "high_meat",
    "non_veg__with_beef_": "high_meat",
  };

  for (const row of data) {
    const dietCategory = row["DietCategory"];

    if (dietCategory) {
      // Map to backend expected format
      const dietKey = dietCategoryMap[dietCategory.toLowerCase()] || sanitizeDocId(dietCategory);

      const docId = dietKey;
      const docRef = collection.doc(docId);
      batch.set(docRef, {
        dietCategory: dietCategory,
        dietKey: dietKey,
        EF_kgCO2e_per_day: parseFloat(row["EF_kgCO2e_per_day"]) || 0,
        EF_kgCO2e_per_year: parseFloat(row["EF_kgCO2e_per_year"]) || 0,
        lastUpdated: FieldValue.serverTimestamp(),
      });
      console.log(`  Created: ${docId} (EF/day: ${row["EF_kgCO2e_per_day"]})`);
      count++;
    }
  }

  await batch.commit();
  console.log(`Imported ${count} food emission factors`);
}

/**
 * Import Bus and Coach Transport EFs
 * Sheet: Transport_Buses_and_Coaches
 * Collection: transport_bus_efs
 */
async function importBusEFs(workbook) {
  console.log("\n=== Importing Bus/Coach EFs ===");
  const sheet = workbook.Sheets["Transport_Buses_and_Coaches"];
  if (!sheet) {
    console.log("Sheet 'Transport_Buses_and_Coaches' not found - skipping");
    return;
  }

  const data = xlsx.utils.sheet_to_json(sheet);
  const collection = db.collection("transport_bus_efs");
  let count = 0;

  const batches = [];
  let currentBatch = db.batch();
  let batchCount = 0;

  for (const row of data) {
    const country = row["Country"];
    const category = row["TravelCategory"];

    if (country && category) {
      const docId = `${sanitizeDocId(country)}_${sanitizeDocId(category)}`;
      const docRef = collection.doc(docId);
      currentBatch.set(docRef, {
        country: country,
        travelCategory: category,
        unit: row["Unit"] || "passenger-km",
        EF_kgCO2e_per_unit: parseFloat(row["EF_kgCO2e_per_unit"]) || 0,
        lastUpdated: FieldValue.serverTimestamp(),
      });
      count++;
      batchCount++;

      if (batchCount >= 450) {
        batches.push(currentBatch);
        currentBatch = db.batch();
        batchCount = 0;
      }
    }
  }

  if (batchCount > 0) {
    batches.push(currentBatch);
  }

  for (const batch of batches) {
    await batch.commit();
  }

  console.log(`Imported ${count} bus/coach emission factors`);
}

/**
 * Import Rail and Metro Transport EFs
 * Sheet: Transport_Rail_and_Metro
 * Collection: transport_rail_efs
 */
async function importRailEFs(workbook) {
  console.log("\n=== Importing Rail/Metro EFs ===");
  const sheet = workbook.Sheets["Transport_Rail_and_Metro"];
  if (!sheet) {
    console.log("Sheet 'Transport_Rail_and_Metro' not found - skipping");
    return;
  }

  const data = xlsx.utils.sheet_to_json(sheet);
  const collection = db.collection("transport_rail_efs");
  let count = 0;

  const batches = [];
  let currentBatch = db.batch();
  let batchCount = 0;

  for (const row of data) {
    const country = row["Country"];
    const category = row["TravelCategory"];

    if (country && category) {
      const docId = `${sanitizeDocId(country)}_${sanitizeDocId(category)}`;
      const docRef = collection.doc(docId);
      currentBatch.set(docRef, {
        country: country,
        travelCategory: category,
        unit: row["Unit"] || "passenger-km",
        EF_kgCO2e_per_unit: parseFloat(row["EF_kgCO2e_per_unit"]) || 0,
        lastUpdated: FieldValue.serverTimestamp(),
      });
      count++;
      batchCount++;

      if (batchCount >= 450) {
        batches.push(currentBatch);
        currentBatch = db.batch();
        batchCount = 0;
      }
    }
  }

  if (batchCount > 0) {
    batches.push(currentBatch);
  }

  for (const batch of batches) {
    await batch.commit();
  }

  console.log(`Imported ${count} rail/metro emission factors`);
}

/**
 * Main import function
 */
async function importAllEmissionFactors() {
  console.log("========================================");
  console.log("EcoCue Emission Factors Import Script");
  console.log("========================================");
  console.log(`\nReading Excel file: ${EXCEL_PATH}`);

  try {
    const workbook = xlsx.readFile(EXCEL_PATH);

    console.log("\nAvailable sheets:", workbook.SheetNames.join(", "));

    // Import all emission factor sheets
    await importElectricityEFs(workbook);
    await importFuelEFs(workbook);
    await importTransportCarEFs(workbook);
    await importCarMileageEFs(workbook);
    await importFlightEFs(workbook);
    await importFoodEFs(workbook);

    // Import additional transport sheets
    await importBusEFs(workbook);
    await importRailEFs(workbook);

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
  importAllEmissionFactors()
    .then(() => {
      console.log("\nScript execution completed.");
      process.exit(0);
    })
    .catch((error) => {
      console.error("\nScript execution failed:", error);
      process.exit(1);
    });
}

export { importAllEmissionFactors };
