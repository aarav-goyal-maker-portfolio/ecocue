import { db } from "../src/config/firebase.js";

// Hotel emission factors from EcoCue_master_factors_and_mapping_v3.xlsx
// Source: UK Government GHG Conversion Factors 2025 (Hotel stay)
const hotelEFs = {
  "australia": { country: "Australia", kgCO2e_per_room_night: 35 },
  "belgium": { country: "Belgium", kgCO2e_per_room_night: 12.2 },
  "brazil": { country: "Brazil", kgCO2e_per_room_night: 8.7 },
  "canada": { country: "Canada", kgCO2e_per_room_night: 7.4 },
  "chile": { country: "Chile", kgCO2e_per_room_night: 27.6 },
  "china": { country: "China", kgCO2e_per_room_night: 53.5 },
  "colombia": { country: "Colombia", kgCO2e_per_room_night: 14.7 },
  "costa_rica": { country: "Costa Rica", kgCO2e_per_room_night: 4.7 },
  "egypt": { country: "Egypt", kgCO2e_per_room_night: 44.2 },
  "france": { country: "France", kgCO2e_per_room_night: 6.7 },
  "germany": { country: "Germany", kgCO2e_per_room_night: 13.2 },
  "hong_kong_china": { country: "Hong Kong, China", kgCO2e_per_room_night: 51.5 },
  "india": { country: "India", kgCO2e_per_room_night: 58.9 },
  "indonesia": { country: "Indonesia", kgCO2e_per_room_night: 62.7 },
  "italy": { country: "Italy", kgCO2e_per_room_night: 14.3 },
  "japan": { country: "Japan", kgCO2e_per_room_night: 39 },
  "jordan": { country: "Jordan", kgCO2e_per_room_night: 68.9 },
  "korea": { country: "Korea", kgCO2e_per_room_night: 55.8 },
  "malaysia": { country: "Malaysia", kgCO2e_per_room_night: 61.5 },
  "maldives": { country: "Maldives", kgCO2e_per_room_night: 152.2 },
  "mexico": { country: "Mexico", kgCO2e_per_room_night: 19.3 },
  "netherlands": { country: "Netherlands", kgCO2e_per_room_night: 14.8 },
  "oman": { country: "Oman", kgCO2e_per_room_night: 90.3 },
  "philippines": { country: "Philippines", kgCO2e_per_room_night: 54.3 },
  "portugal": { country: "Portugal", kgCO2e_per_room_night: 19 },
  "qatar": { country: "Qatar", kgCO2e_per_room_night: 86.2 },
  "russian_federation": { country: "Russian Federation", kgCO2e_per_room_night: 24.2 },
  "saudi_arabia": { country: "Saudi Arabia", kgCO2e_per_room_night: 106.4 },
  "singapore": { country: "Singapore", kgCO2e_per_room_night: 24.5 },
  "south_africa": { country: "South Africa", kgCO2e_per_room_night: 51.4 },
  "spain": { country: "Spain", kgCO2e_per_room_night: 7 },
  "switzerland": { country: "Switzerland", kgCO2e_per_room_night: 6.6 },
  "thailand": { country: "Thailand", kgCO2e_per_room_night: 43.4 },
  "turkey": { country: "Turkey", kgCO2e_per_room_night: 32.1 },
  "united_kingdom": { country: "United Kingdom", kgCO2e_per_room_night: 10.4 },
  "united_arab_emirates": { country: "United Arab Emirates", kgCO2e_per_room_night: 63.8 },
  "united_states": { country: "United States", kgCO2e_per_room_night: 16.1 },
  "vietnam": { country: "Vietnam", kgCO2e_per_room_night: 38.5 },
};

async function uploadHotelEFs() {
  console.log("Uploading hotel emission factors to Firestore...");
  console.log(`Total countries: ${Object.keys(hotelEFs).length}`);

  const batch = db.batch();
  let count = 0;

  for (const [docId, data] of Object.entries(hotelEFs)) {
    const docRef = db.collection("hotel_efs").doc(docId);
    batch.set(docRef, {
      ...data,
      unit: "room-night",
      source: "UK Government GHG Conversion Factors 2025 (Hotel stay)",
      uploadedAt: new Date().toISOString(),
    });
    count++;
    console.log(`  Added: ${docId} (${data.kgCO2e_per_room_night} kgCO2e/room-night)`);
  }

  await batch.commit();
  console.log(`\nSuccessfully uploaded ${count} hotel emission factors to 'hotel_efs' collection.`);
}

uploadHotelEFs()
  .then(() => {
    console.log("\nDone!");
    process.exit(0);
  })
  .catch((error) => {
    console.error("Error:", error);
    process.exit(1);
  });
