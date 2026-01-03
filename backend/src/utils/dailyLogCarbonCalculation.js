/**
 * Daily Log Carbon Calculation Utility
 *
 * Implements formulas from EcoCue_daily_log_questions_and_mapping_UPDATED spec
 * for calculating daily carbon footprint from user's daily log entries.
 */

import { getFirestore } from "firebase-admin/firestore";

const db = getFirestore();

// Constants from spec
const DAYS_PER_MONTH = 30.4;
const AC_DUTY_CYCLE = 0.60;
const LEVEL_MULTIPLIERS = { low: 0.85, typical: 1.00, high: 1.20 };
const WATER_MULTIPLIERS = { low: 0.85, typical: 1.00, high: 1.20 };

/**
 * Helper to sanitize string for Firestore doc ID lookup
 */
function sanitizeDocId(str) {
  if (!str) return "";
  return str
    .toString()
    .toLowerCase()
    .replace(/[^a-z0-9]/g, "_")
    .replace(/_+/g, "_")
    .replace(/^_|_$/g, "");
}

/**
 * D1: Calculate transport emissions from trips
 *
 * @param {Array} trips - Array of { mode, distance_km, occupancy }
 * @param {Object} userProfile - User's onboarding profile for car defaults
 * @returns {number} kg CO2e for transport
 */
async function calculateTransportEmissions(trips, userProfile) {
  if (!trips || trips.length === 0) return 0;

  let totalTransport = 0;
  const country = userProfile?.profile?.country || "United Kingdom";
  const countryDocId = sanitizeDocId(country);

  for (const trip of trips) {
    const mode = trip.mode?.toLowerCase();
    const distanceKm = parseFloat(trip.distance_km) || 0;
    let occupancy = parseInt(trip.occupancy) || 1;

    if (distanceKm <= 0) continue;

    let ef = 0;
    let unit = "passenger-km";

    // Determine EF based on mode
    if (mode === "car") {
      // Use user's car profile from onboarding
      const carFuelType = userProfile?.transport?.carFuelType || "petrol";
      const mileageBracket = userProfile?.transport?.mileageBracket || "10_15";
      occupancy = trip.occupancy || userProfile?.transport?.occupancy || 1;

      if (carFuelType === "ev") {
        // EV: country-specific EF
        const evDocId = `${countryDocId}_car_battery_ev`;
        const evDoc = await db.collection("transport_car_efs").doc(evDocId).get();
        ef = evDoc.exists ? evDoc.data().EF_kgCO2e_per_unit : 0.05;
        unit = "vehicle-km";
      } else if (carFuelType === "hybrid") {
        // Hybrid: reduced petrol factor
        const mileageDocId = `petrol_${mileageBracket}`;
        const carDoc = await db.collection("car_mileage_efs").doc(mileageDocId).get();
        ef = carDoc.exists ? carDoc.data().WTW_kgCO2e_per_vehicle_km * 0.7 : 0.15;
        unit = "vehicle-km";
      } else {
        // ICE car: lookup mileage-based factor
        const mileageDocId = `${carFuelType}_${mileageBracket}`;
        const carDoc = await db.collection("car_mileage_efs").doc(mileageDocId).get();
        ef = carDoc.exists ? carDoc.data().WTW_kgCO2e_per_vehicle_km : 0.2;
        unit = "vehicle-km";
      }
    } else if (mode === "taxi" || mode === "ride_hailing") {
      // Taxi: use transport_car_efs with taxi category
      const taxiDocId = `${countryDocId}_taxi`;
      const taxiDoc = await db.collection("transport_car_efs").doc(taxiDocId).get();
      ef = taxiDoc.exists ? taxiDoc.data().EF_kgCO2e_per_unit : 0.21;
      unit = "passenger-km";
    } else if (mode === "bus") {
      // Bus: per passenger-km
      const busDocId = `${countryDocId}_local_bus`;
      const busDoc = await db.collection("transport_bus_efs").doc(busDocId).get();
      ef = busDoc.exists ? busDoc.data().EF_kgCO2e_per_unit : 0.089;
      unit = "passenger-km";
    } else if (mode === "metro" || mode === "train" || mode === "rail" || mode === "tram") {
      // Rail/Metro: per passenger-km
      let railCategory = mode === "tram" ? "tram" : mode === "train" ? "national_rail" : "metro";
      const railDocId = `${countryDocId}_${railCategory}`;
      const railDoc = await db.collection("transport_rail_efs").doc(railDocId).get();
      ef = railDoc.exists ? railDoc.data().EF_kgCO2e_per_unit : 0.041;
      unit = "passenger-km";
    } else if (mode === "e_bike" || mode === "e_scooter" || mode === "ebike" || mode === "escooter") {
      // Micromobility
      const microDocId = `${countryDocId}_${sanitizeDocId(mode)}`;
      const microDoc = await db.collection("micromobility_efs").doc(microDocId).get();
      ef = microDoc.exists ? microDoc.data().EF_kgCO2e_per_unit : 0.005;
      unit = "passenger-km";
    } else if (mode === "walk" || mode === "walking" || mode === "bike" || mode === "bicycle") {
      // Zero emission modes
      ef = 0;
    } else {
      // Default fallback
      ef = 0.15;
    }

    // Calculate emission
    let tripEmission;
    if (unit === "vehicle-km") {
      // Divide by occupancy for vehicle-km EFs
      tripEmission = (distanceKm * ef) / occupancy;
    } else {
      // Passenger-km EFs already account for shared transport
      tripEmission = distanceKm * ef;
    }

    totalTransport += tripEmission;
  }

  return parseFloat(totalTransport.toFixed(3));
}

/**
 * D2: Calculate electricity emissions
 *
 * @param {Object} electricity - { overallLevel, ac: { hours, sizeTon, seer }, appliances: { washCycles, ... } }
 * @param {Object} userProfile - User's onboarding profile
 * @returns {number} kg CO2e for electricity
 */
async function calculateElectricityEmissions(electricity, userProfile) {
  const country = userProfile?.profile?.country || "United Kingdom";
  const countryDocId = sanitizeDocId(country);
  const householdSize = userProfile?.profile?.householdSize || 1;
  const kwhMonth = userProfile?.electricity?.kwhMonth || 300;

  // Get grid emission factor
  const elecEfDoc = await db.collection("electricity_efs").doc(countryDocId).get();
  const gridEF = elecEfDoc.exists ? elecEfDoc.data().SUM : 0.4;

  // Step A: Calculate kWh from AC
  let kwhAc = 0;
  if (electricity?.ac?.hours > 0) {
    const sizeTon = electricity.ac.sizeTon || 2;
    const seer = electricity.ac.seer || 16;
    const acDocId = `${sizeTon}_${seer}`;
    const acDoc = await db.collection("ac_estimation_factors").doc(acDocId).get();
    const kwhPerHourFullLoad = acDoc.exists ? acDoc.data().kWh_per_hour_full_load : 1.5;

    const kwhAcFull = electricity.ac.hours * kwhPerHourFullLoad;
    kwhAc = kwhAcFull * AC_DUTY_CYCLE;
  }

  // Step B: Calculate kWh from appliances
  let kwhAppliances = 0;
  if (electricity?.appliances) {
    const appliances = electricity.appliances;

    // Washing machine
    if (appliances.washCycles > 0) {
      const washDoc = await db.collection("appliance_kwh_defaults").doc("washing_machine_eco_40_60").get();
      const kwhWash = washDoc.exists ? washDoc.data().typical_kWh : 0.9;
      kwhAppliances += appliances.washCycles * kwhWash;
    }

    // Dishwasher
    if (appliances.dishwasherCycles > 0) {
      const dishDoc = await db.collection("appliance_kwh_defaults").doc("dishwasher_eco_program").get();
      const kwhDish = dishDoc.exists ? dishDoc.data().typical_kWh : 1.1;
      kwhAppliances += appliances.dishwasherCycles * kwhDish;
    }

    // Dryer (heat pump)
    if (appliances.dryerHeatPump > 0) {
      const dryerHpDoc = await db.collection("appliance_kwh_defaults").doc("tumble_dryer_heat_pump").get();
      const kwhDryerHp = dryerHpDoc.exists ? dryerHpDoc.data().typical_kWh : 2.0;
      kwhAppliances += appliances.dryerHeatPump * kwhDryerHp;
    }

    // Dryer (vented/condenser)
    if (appliances.dryerVented > 0) {
      const dryerVentDoc = await db.collection("appliance_kwh_defaults").doc("tumble_dryer_vented_or_condenser").get();
      const kwhDryerVent = dryerVentDoc.exists ? dryerVentDoc.data().typical_kWh : 3.5;
      kwhAppliances += appliances.dryerVented * kwhDryerVent;
    }
  }

  // Step C: Anchor to monthly bill and avoid double-counting
  const kwhBase = kwhMonth / DAYS_PER_MONTH;
  const level = electricity?.overallLevel || "typical";
  const multiplier = LEVEL_MULTIPLIERS[level] || 1.0;
  const kwhBillEst = kwhBase * multiplier;

  // Floor for "everything else" (fridge, lights, charging)
  const kwhFloor = Math.max(2.0, 0.25 * kwhBase);

  // Household kWh today
  const kwhTodayHousehold = Math.max(kwhBillEst, kwhFloor + kwhAc + kwhAppliances);

  // Allocate per person
  const kwhTodayPerPerson = kwhTodayHousehold / householdSize;

  // Step D: Convert kWh to CO2e
  const electricityEmission = kwhTodayPerPerson * gridEF;

  return parseFloat(electricityEmission.toFixed(3));
}

/**
 * D3: Calculate home fuels emissions
 *
 * @param {Object} homeFuels - { [fuelType]: { amount, unit } } or null if using defaults
 * @param {Object} userProfile - User's onboarding profile with fuel settings
 * @returns {number} kg CO2e for home fuels
 */
async function calculateHomeFuelsEmissions(homeFuels, userProfile) {
  const householdSize = userProfile?.profile?.householdSize || 1;

  // Check if user has fuels enabled in onboarding
  if (!userProfile?.homeFuels?.enabled) {
    return 0;
  }

  const selectedFuels = userProfile.homeFuels.selectedFuels || [];
  if (selectedFuels.length === 0) return 0;

  let totalFuels = 0;

  // Process each fuel type
  for (const fuelType of selectedFuels) {
    let amountToday = 0;
    let unit = "";
    let efDocId = "";

    // Get today's amount or default from onboarding
    if (homeFuels && homeFuels[fuelType]) {
      amountToday = homeFuels[fuelType].amount;
      unit = homeFuels[fuelType].unit;
    } else {
      // Use default: monthly amount / 30.4
      switch (fuelType) {
        case "natural_gas":
          amountToday = (userProfile.homeFuels.gas?.value || 0) / DAYS_PER_MONTH;
          unit = userProfile.homeFuels.gas?.unit || "kwh";
          break;
        case "lpg":
          amountToday = (userProfile.homeFuels.lpg?.value || 0) / DAYS_PER_MONTH;
          unit = userProfile.homeFuels.lpg?.unit || "litres";
          break;
        case "heating_oil":
          amountToday = (userProfile.homeFuels.heatingOil?.value || 0) / DAYS_PER_MONTH;
          unit = userProfile.homeFuels.heatingOil?.unit || "litres";
          break;
        case "coal":
          amountToday = (userProfile.homeFuels.coalKwhMonth || 0) / DAYS_PER_MONTH;
          unit = "kwh";
          break;
        case "wood":
          amountToday = (userProfile.homeFuels.wood?.value || 0) / DAYS_PER_MONTH;
          unit = userProfile.homeFuels.wood?.unit || "kg";
          break;
        case "district_heating":
          amountToday = (userProfile.homeFuels.districtHeatKwhMonth || 0) / DAYS_PER_MONTH;
          unit = "kwh";
          break;
      }
    }

    if (amountToday <= 0) continue;

    // Get emission factor
    let ef = 0;
    switch (fuelType) {
      case "natural_gas":
        efDocId = unit === "m3" ? "natural_gas_cubic_metres" : "natural_gas_kwh_net_cv";
        break;
      case "lpg":
        efDocId = "lpg_litres";
        break;
      case "heating_oil":
        efDocId = "burning_oil_litres";
        break;
      case "coal":
        efDocId = "coal_domestic_kwh_net_cv";
        break;
      case "wood":
        const woodType = userProfile.homeFuels.wood?.type || "logs";
        efDocId = `wood_${woodType}_kwh`;
        // Convert kg to kWh if needed
        if (unit === "kg") {
          const energyContent = { logs: 4.1, chips: 3.5, pellets: 4.8 };
          amountToday = amountToday * (energyContent[woodType] || 4.1);
        } else if (unit === "tonnes") {
          const energyContent = { logs: 4.1, chips: 3.5, pellets: 4.8 };
          amountToday = amountToday * 1000 * (energyContent[woodType] || 4.1);
        }
        break;
      case "district_heating":
        efDocId = "district_heat_and_steam_kwh";
        break;
    }

    const fuelEfDoc = await db.collection("fuel_efs").doc(efDocId).get();
    ef = fuelEfDoc.exists ? fuelEfDoc.data().WTW_kgCO2e : 0;

    totalFuels += amountToday * ef;
  }

  // Divide by household size
  return parseFloat((totalFuels / householdSize).toFixed(3));
}

/**
 * D4: Calculate food/meals emissions
 *
 * @param {Object} meals - { count, dietOverride }
 * @param {Object} userProfile - User's onboarding profile
 * @returns {number} kg CO2e for food
 */
async function calculateFoodEmissions(meals, userProfile) {
  const mealsToday = parseInt(meals?.count) || 3;
  const dietCategory = meals?.dietOverride || userProfile?.diet?.category || "vegetarian";
  const baselineMealsPerDay = userProfile?.diet?.mealsPerDay || 3;

  // Get diet EF per day
  const foodEfDoc = await db.collection("food_efs").doc(dietCategory).get();
  const efPerDay = foodEfDoc.exists ? foodEfDoc.data().EF_kgCO2e_per_day : 3.5;

  // Per-meal scaling
  const foodEmission = (efPerDay / baselineMealsPerDay) * mealsToday;

  return parseFloat(foodEmission.toFixed(3));
}

/**
 * D5: Calculate flight emissions
 *
 * @param {Array} flights - Array of { flightType, cabinClass, count }
 * @returns {number} kg CO2e for flights
 */
async function calculateFlightEmissions(flights) {
  if (!flights || flights.length === 0) return 0;

  let totalFlights = 0;

  for (const flight of flights) {
    const flightType = flight.flightType?.toLowerCase() || "short";
    const cabinClass = flight.cabinClass?.toLowerCase()?.replace(/\s+/g, "_") || "economy";
    const count = parseInt(flight.count) || 0;

    if (count <= 0) continue;

    // Map flight types to doc IDs
    const haulMap = {
      short: "short_haul",
      medium: "medium_haul",
      long: "long_haul",
    };
    const haul = haulMap[flightType] || "short_haul";

    const flightDocId = `${haul}_${cabinClass}`;
    const flightDoc = await db.collection("flight_efs").doc(flightDocId).get();
    const efPerFlight = flightDoc.exists ? flightDoc.data().EF_kgCO2e_per_avg_flight : 500;

    totalFlights += count * efPerFlight;
  }

  return parseFloat(totalFlights.toFixed(3));
}

/**
 * D6: Calculate hotel emissions
 *
 * @param {Array} hotels - Array of { nights, country, peopleInRoom }
 * @param {Object} userProfile - User's onboarding profile for default country
 * @returns {number} kg CO2e for hotels
 */
async function calculateHotelEmissions(hotels, userProfile) {
  if (!hotels || hotels.length === 0) return 0;

  const defaultCountry = userProfile?.profile?.country || "United Kingdom";
  let totalHotels = 0;

  for (const hotel of hotels) {
    const nights = parseInt(hotel.nights) || 0;
    const country = hotel.country || defaultCountry;
    const peopleInRoom = parseInt(hotel.peopleInRoom) || 1;

    if (nights <= 0) continue;

    const countryDocId = sanitizeDocId(country);
    const hotelDoc = await db.collection("hotel_efs").doc(countryDocId).get();
    const efPerNight = hotelDoc.exists ? hotelDoc.data().kgCO2e_per_room_night : 25;

    totalHotels += (nights * efPerNight) / peopleInRoom;
  }

  return parseFloat(totalHotels.toFixed(3));
}

/**
 * D7: Calculate water emissions
 *
 * @param {Object} water - { level: 'low' | 'typical' | 'high' }
 * @param {Object} userProfile - User's onboarding profile
 * @returns {number} kg CO2e for water
 */
async function calculateWaterEmissions(water, userProfile) {
  const householdSize = userProfile?.profile?.householdSize || 1;
  const m3Month = userProfile?.lifestyle?.water?.usageM3Month || 5;

  // Get water EFs
  const supplyDoc = await db.collection("water_efs").doc("water_supply").get();
  const treatDoc = await db.collection("water_efs").doc("water_treatment").get();

  const efSupply = supplyDoc.exists ? supplyDoc.data().kgCO2e : 0.1913;
  const efTreat = treatDoc.exists ? treatDoc.data().kgCO2e : 0.17088;
  const totalWaterEF = efSupply + efTreat;

  // Calculate daily water based on level
  const m3Base = m3Month / DAYS_PER_MONTH;
  const level = water?.level || "typical";
  const multiplier = WATER_MULTIPLIERS[level] || 1.0;

  const m3TodayHousehold = m3Base * multiplier;
  const m3TodayPerPerson = m3TodayHousehold / householdSize;

  const waterEmission = m3TodayPerPerson * totalWaterEF;

  return parseFloat(waterEmission.toFixed(3));
}

/**
 * Calculate lifestyle emissions (devices + clothing from onboarding)
 *
 * @param {Object} userProfile - User's onboarding profile
 * @returns {number} kg CO2e for lifestyle
 */
function calculateLifestyleEmissions(userProfile) {
  let lifestyleDaily = 0;

  // Device emission factors (embodied kgCO2e per device)
  const deviceEFs = {
    smartphone: 55,
    laptop: 198,
    tv: 1502,
  };

  // Devices (amortized)
  const devices = userProfile?.lifestyle?.devices || {};
  for (const [device, data] of Object.entries(devices)) {
    const count = data?.count || 0;
    const replaceYears = data?.replaceYears || 3;
    const ef = deviceEFs[device] || 100;

    lifestyleDaily += (count * ef) / (replaceYears * 365);
  }

  // Clothing emission factors (kgCO2e per item)
  const clothingEFs = {
    tshirts: 7.5,
    jeans: 21.042,
    shoes: 14.0,
  };

  // Clothing (from yearly/monthly counts)
  const clothing = userProfile?.lifestyle?.clothing || {};
  for (const [item, data] of Object.entries(clothing)) {
    const count = data?.count ?? data ?? 0;
    const period = data?.period || "yearly";
    const yearlyCount = period === "monthly" ? count * 12 : count;
    const ef = clothingEFs[item] || 10;

    lifestyleDaily += (yearlyCount * ef) / 365;
  }

  return parseFloat(lifestyleDaily.toFixed(3));
}

/**
 * Main function to calculate complete daily carbon footprint
 *
 * @param {Object} dailyLogData - The daily log input data
 * @param {Object} userProfile - User's onboarding profile
 * @returns {Object} { total, breakdown }
 */
export async function calculateDailyLogCarbonFootprint(dailyLogData, userProfile) {
  try {
    // Calculate each category
    const [transport, electricity, homeFuels, food, flights, hotels, water] = await Promise.all([
      calculateTransportEmissions(dailyLogData.trips, userProfile),
      calculateElectricityEmissions(dailyLogData.electricity, userProfile),
      calculateHomeFuelsEmissions(dailyLogData.homeFuels, userProfile),
      calculateFoodEmissions(dailyLogData.meals, userProfile),
      calculateFlightEmissions(dailyLogData.flights),
      calculateHotelEmissions(dailyLogData.hotels, userProfile),
      calculateWaterEmissions(dailyLogData.water, userProfile),
    ]);

    // Lifestyle calculated synchronously
    const lifestyle = calculateLifestyleEmissions(userProfile);

    const breakdown = {
      transport,
      electricity,
      homeFuels,
      food,
      flights,
      hotels,
      water,
      lifestyle,
    };

    const total = Object.values(breakdown).reduce((sum, val) => sum + val, 0);

    return {
      total: parseFloat(total.toFixed(2)),
      breakdown,
    };
  } catch (error) {
    console.error("Error calculating daily log carbon footprint:", error);
    throw error;
  }
}

export default calculateDailyLogCarbonFootprint;
