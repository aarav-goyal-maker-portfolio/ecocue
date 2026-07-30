import { admin } from "../config/firebase.js";
import {
  calculateCarbonCategory,
  generateRecommendations,
} from "../utils/carbonLogic.js";

const FieldValue = admin.firestore.FieldValue;

// Comprehensive Onboarding Questions based on new carbon footprint spec
// Sections: Profile > Electricity > Home Fuels > Transport > Flights > Food
export const getOnboardingQuestions = async (req, res) => {
  try {
    const questions = {
      // Section A - Profile (Required)
      profile: [
        {
          id: "profile_1",
          question: "How many people live in your household (including you)?",
          field: "householdSize",
          type: "number_input",
          required: true,
          defaultValue: 1,
          min: 1,
          max: 20,
          placeholder: "Number of people",
        },
      ],

      // Section B - Home Electricity (Required)
      electricity: [
        {
          id: "electricity_1",
          question:
            "What is your average household electricity consumption per month?",
          field: "electricityKwhMonth",
          type: "number_input",
          placeholder: "Enter kWh (check your electricity bill)",
          min: 0,
          max: 5000,
          unit: "kWh/month",
          required: true,
        },
        // Water usage - placed here so user can check both utility bills together
        {
          id: "water_usage",
          question: "What is your average household water use per month?",
          field: "waterUsage",
          type: "number_input_with_unit",
          placeholder: "Tap to enter (check your water bill)",
          min: 0,
          max: 10000,
          units: [
            { value: "m3", label: "m³" },
            { value: "litres", label: "Litres" },
            { value: "gallons", label: "Gallons" },
          ],
          defaultUnit: "m3",
          required: true,
          defaultValue: 0,
        },
      ],

      // Section C - Home Fuels (Optional but important for accuracy)
      homeFuels: [
        {
          id: "fuels_toggle",
          question:
            "Do you use any non-electric fuels at home? (heating/cooking/water heating)",
          field: "homeFuelsEnabled",
          type: "single_choice",
          required: true,
          options: [
            { value: "electricity_only", label: "No, I use electricity only", icon: "⚡" },
            { value: "yes_fuels", label: "Yes, I use other fuels", icon: "🔥" },
          ],
        },
        {
          id: "fuels_types",
          question: "Which fuels do you use at home?",
          field: "selectedFuels",
          type: "multi_select",
          condition: { field: "homeFuelsEnabled", values: ["yes_fuels"] },
          options: [
            { value: "natural_gas", label: "Natural gas", icon: "🔥" },
            { value: "lpg", label: "LPG", icon: "🛢️" },
            { value: "heating_oil", label: "Heating oil", icon: "🛢️" },
            { value: "coal", label: "Coal", icon: "⚫" },
            { value: "wood", label: "Wood/biomass", icon: "🪵" },
            { value: "district_heating", label: "District heating", icon: "🏭" },
          ],
        },
        // Natural Gas - with unit conversion
        {
          id: "gas_usage",
          question: "What is your average natural gas use per month?",
          field: "gasUsage",
          type: "number_input_with_unit",
          icon: "flame",
          condition: { field: "selectedFuels", contains: "natural_gas" },
          placeholder: "Tap to enter (check your gas bill)",
          min: 0,
          max: 10000,
          units: [
            { value: "kwh", label: "kWh" },
            { value: "m3", label: "m³" },
            { value: "therms", label: "Therms" },
          ],
          defaultUnit: "kwh",
          required: true,
          defaultValue: 0,
        },
        // LPG - with unit conversion
        {
          id: "lpg_usage",
          question: "What is your average LPG use per month?",
          field: "lpgUsage",
          type: "number_input_with_unit",
          icon: "propane_tank",
          condition: { field: "selectedFuels", contains: "lpg" },
          placeholder: "Tap to enter",
          min: 0,
          max: 2000,
          units: [
            { value: "litres", label: "Litres" },
            { value: "kg", label: "kg" },
            { value: "kwh", label: "kWh" },
          ],
          defaultUnit: "litres",
          required: true,
          defaultValue: 0,
        },
        // Heating Oil - with unit conversion
        {
          id: "heating_oil_usage",
          question: "What is your average heating oil use per month?",
          field: "heatingOilUsage",
          type: "number_input_with_unit",
          icon: "oil_barrel",
          condition: { field: "selectedFuels", contains: "heating_oil" },
          placeholder: "Tap to enter",
          min: 0,
          max: 2000,
          units: [
            { value: "litres", label: "Litres" },
            { value: "gallons", label: "Gallons" },
            { value: "kwh", label: "kWh" },
          ],
          defaultUnit: "litres",
          required: true,
          defaultValue: 0,
        },
        // Coal - kWh only (electricity-style input)
        {
          id: "coal_usage",
          question: "How much coal energy do you use per month?",
          field: "coalKwhMonth",
          type: "kwh_input",
          icon: "coal",
          condition: { field: "selectedFuels", contains: "coal" },
          placeholder: "Tap to enter kWh",
          unit: "kWh/month",
          min: 0,
          max: 5000,
          defaultValue: 0,
        },
        // Wood/Biomass - type selection first, then amount with unit conversion
        {
          id: "wood_type",
          question: "What type of wood/biomass do you use?",
          field: "woodType",
          type: "single_choice",
          condition: { field: "selectedFuels", contains: "wood" },
          options: [
            { value: "logs", label: "Wood logs", icon: "🪵" },
            { value: "chips", label: "Wood chips", icon: "🪓" },
            { value: "pellets", label: "Wood pellets", icon: "⬤" },
          ],
        },
        {
          id: "wood_usage",
          question: "How much wood/biomass do you use per month?",
          field: "woodUsage",
          type: "number_input_with_unit",
          icon: "forest",
          condition: { field: "selectedFuels", contains: "wood" },
          placeholder: "Tap to enter",
          min: 0,
          max: 5000,
          units: [
            { value: "kg", label: "kg" },
            { value: "tonnes", label: "Tonnes" },
            { value: "kwh", label: "kWh" },
          ],
          defaultUnit: "kg",
          required: true,
          defaultValue: 0,
        },
        // District Heating - kWh only (standard unit)
        {
          id: "district_heat_usage",
          question: "What is your average district heating use per month?",
          field: "districtHeatKwhMonth",
          type: "kwh_input",
          icon: "heat",
          condition: { field: "selectedFuels", contains: "district_heating" },
          placeholder: "Tap to enter kWh",
          unit: "kWh/month",
          min: 0,
          max: 5000,
          defaultValue: 0,
        },
      ],

      // Section E - Transport (Required)
      transport: [
        {
          id: "transport_1",
          question: "What is your main daily travel mode?",
          field: "primaryMode",
          type: "single_choice",
          required: true,
          options: [
            { value: "car", label: "Car", icon: "🚗" },
            { value: "two_wheeler", label: "Two-wheeler (bike/scooter)", icon: "🏍️" },
            { value: "bus", label: "Bus", icon: "🚌" },
            { value: "metro_train", label: "Metro/Train", icon: "🚇" },
            { value: "bicycle", label: "Bicycle", icon: "🚲" },
            { value: "walking", label: "Walking", icon: "🚶" },
            { value: "work_from_home", label: "I work from home", icon: "🏠" },
          ],
        },
        {
          id: "transport_2",
          question: "What type of car do you drive?",
          field: "carFuelType",
          type: "single_choice",
          condition: { field: "primaryMode", values: ["car"] },
          required: true,
          options: [
            { value: "petrol", label: "Petrol", icon: "⛽" },
            { value: "diesel", label: "Diesel", icon: "⛽" },
            { value: "lpg", label: "LPG/CNG", icon: "🛢️" },
            { value: "hybrid", label: "Hybrid", icon: "🔋" },
            { value: "ev", label: "Electric (EV)", icon: "⚡" },
          ],
        },
        {
          id: "transport_3",
          question: "How far do you usually travel per day?",
          field: "distanceRange",
          type: "single_choice_with_other",
          required: true,
          options: [
            { value: "0_5", label: "0-5 km", icon: "📍", avgKm: 2.5, minKm: 0, maxKm: 5 },
            { value: "6_15", label: "6-15 km", icon: "🛣️", avgKm: 10.5, minKm: 6, maxKm: 15 },
            { value: "16_30", label: "16-30 km", icon: "🛣️", avgKm: 23, minKm: 16, maxKm: 30 },
            { value: "31_50", label: "31-50 km", icon: "🛣️", avgKm: 40.5, minKm: 31, maxKm: 50 },
            { value: "51_plus", label: "51+ km (enter exact)", icon: "🌍", hasInput: true, inputPlaceholder: "Enter km", minKm: 51, maxKm: 1000 },
          ],
        },
        {
          id: "transport_5",
          question: "When you travel by car, how many people are usually in the car (including you)?",
          field: "occupancy",
          type: "number_input",
          condition: { field: "primaryMode", values: ["car"] },
          required: true,
          defaultValue: 1,
          min: 1,
          max: 10,
          placeholder: "Number of people",
        },
        {
          id: "transport_6",
          question: "What is your car's fuel efficiency?",
          field: "mileageBracket",
          type: "single_choice",
          condition: { field: "carFuelType", values: ["petrol", "diesel", "lpg"] },
          options: [
            { value: "less_than_10", label: "<10 km/l (low)", icon: "📉" },
            { value: "10_15", label: "10-15 km/l (average)", icon: "📊" },
            { value: "16_25", label: "16-25 km/l (good)", icon: "📈" },
            { value: "25_plus", label: "25+ km/l (excellent)", icon: "⚡" },
          ],
        },
      ],

      // Section F - Flights (Required)
      flights: [
        {
          id: "flights_1",
          question: "How many flights do you take per year?",
          field: "flightsPerYear",
          type: "multi_input",
          description: "Enter number of flights by haul type and cabin class.",
          categories: [
            { name: "Short-haul (1-3 hrs)", field: "short_haul" },
            { name: "Medium-haul (4-7 hrs)", field: "medium_haul" },
            { name: "Long-haul (8+ hrs)", field: "long_haul" },
          ],
          classes: ["Economy", "Premium Economy", "Business", "First"],
          required: true,
        },
      ],

      // Section G - Food (Required)
      diet: [
        {
          id: "diet_1",
          question: "Which best describes your diet?",
          field: "dietCategory",
          type: "single_choice",
          required: true,
          options: [
            { value: "vegan", label: "Vegan", icon: "🌱" },
            { value: "vegetarian", label: "Vegetarian", icon: "🥗" },
            { value: "pescetarian", label: "Pescetarian (fish only)", icon: "🐟" },
            { value: "low_meat", label: "Meat (not beef)", icon: "🍗" },
            { value: "high_meat", label: "Meat (including beef)", icon: "🥩" },
          ],
        },
        {
          id: "diet_2",
          question: "On average, how many meals do you eat per day?",
          field: "mealsPerDay",
          type: "single_choice",
          required: true,
          options: [
            { value: 1, label: "1", icon: "🍽️" },
            { value: 2, label: "2", icon: "🍽️" },
            { value: 3, label: "3", icon: "🍽️" },
            { value: 4, label: "4+", icon: "🍽️" },
          ],
        },
      ],

      // Section L - Lifestyle (Devices, Hotels, Water, Clothing)
      lifestyle: [
        // L0. Device Matrix
        {
          id: "devices_matrix",
          question: "What personal devices do you own?",
          field: "devices",
          type: "device_matrix",
          required: true,
          description: "Enter the number of each device you own and how often you replace them.",
          devices: [
            { name: "Smartphone", field: "smartphone", defaultCount: 1, defaultYears: 3, icon: "📱" },
            { name: "Laptop", field: "laptop", defaultCount: 1, defaultYears: 4, icon: "💻" },
            { name: "TV", field: "tv", defaultCount: 0, defaultYears: 8, icon: "📺" },
          ],
        },

        // H0. Hotel nights per year
        {
          id: "hotel_nights",
          question: "About how many hotel nights do you stay per year?",
          field: "hotelNightsPerYear",
          type: "number_input",
          required: true,
          defaultValue: 0,
          min: 0,
          max: 366,
          placeholder: "Tap to enter number of nights",
        },

        // H0.5 Hotel room occupancy (conditional)
        {
          id: "hotel_occupancy",
          question: "Including yourself, how many people typically stay in your hotel room?",
          field: "hotelRoomOccupancy",
          type: "number_input",
          required: true,
          defaultValue: 1,
          min: 1,
          max: 10,
          placeholder: "Tap to enter number of people",
          condition: { field: "hotelNightsPerYear", greaterThan: 0 },
        },

        // Clothing items per year - separate items for accurate calculation
        {
          id: "clothing_matrix",
          question: "How many new clothing items do you buy per year?",
          field: "clothing",
          type: "clothing_matrix",
          required: true,
          description: "Enter the average number of each item you purchase yearly.",
          items: [
            { name: "T-shirts / Tops", field: "tshirts", defaultCount: 0, icon: "👕", ef: 7.5 },
            { name: "Jeans / Trousers", field: "jeans", defaultCount: 0, icon: "👖", ef: 21.042 },
            { name: "Shoes (pairs)", field: "shoes", defaultCount: 0, icon: "👟", ef: 14.0 },
          ],
        },
      ],
    };

    return res.status(200).json({
      questions,
      totalQuestions: Object.values(questions).flat().length,
      message: "EcoCue onboarding questions retrieved successfully",
    });
  } catch (error) {
    console.error("getOnboardingQuestions error:", error);
    return res
      .status(500)
      .json({ error: "Failed to fetch onboarding questions." });
  }
};

// Validate onboarding responses for new carbon footprint structure
const validateOnboardingData = (onboardingData) => {
  const errors = [];

  // Required fields
  if (!onboardingData.householdSize || onboardingData.householdSize < 1) {
    errors.push("Household size is required (minimum 1)");
  }
  if (
    !onboardingData.electricityKwhMonth &&
    onboardingData.electricityKwhMonth !== 0
  ) {
    errors.push("Monthly electricity consumption is required");
  }
  if (!onboardingData.primaryMode) {
    errors.push("Primary transport mode is required");
  }
  if (!onboardingData.distanceRange && !onboardingData.kmPerDay && !onboardingData.exactKmPerDay) {
    errors.push("Daily travel distance is required");
  }
  if (!onboardingData.dietCategory) {
    errors.push("Diet category is required");
  }
  if (!onboardingData.mealsPerDay) {
    errors.push("Meals per day is required");
  }

  // Conditional validations for cars
  if (onboardingData.primaryMode === "car") {
    if (!onboardingData.carFuelType) {
      errors.push("Car fuel type is required for car users");
    }
    if (!onboardingData.occupancy || onboardingData.occupancy < 1) {
      errors.push("Car occupancy is required for car users");
    }
    // ICE car mileage validation
    const iceFuels = ["petrol", "diesel", "lpg"];
    if (iceFuels.includes(onboardingData.carFuelType)) {
      if (!onboardingData.mileageBracket) {
        errors.push("Mileage bracket is required for petrol/diesel/LPG cars");
      }
    }
  }

  if (errors.length > 0) {
    return {
      isValid: false,
      errors,
      message: errors.join(", "),
    };
  }

  return { isValid: true };
};

// Helper function to convert distance range to km
const getKmFromDistanceRange = (distanceRange, exactKmPerDay) => {
  const rangeToKm = {
    "0_5": 2.5,
    "6_15": 10.5,
    "16_30": 23,
    "31_50": 40.5,
    "51_plus": parseFloat(exactKmPerDay) || 60,
  };
  return rangeToKm[distanceRange] || 10;
};

export const submitOnboarding = async (req, res) => {
  try {
    const uid = req.user.uid;
    const onboardingData = req.body;

    if (typeof onboardingData !== "object" || Array.isArray(onboardingData)) {
      return res.status(400).json({ error: "Invalid onboarding data format" });
    }

    // Log-only validation for now (does not reject) so we can measure how much
    // real traffic would fail before enforcing. Flip to a 400 in a later phase.
    const onboardingValidation = validateOnboardingData(onboardingData);
    if (!onboardingValidation.isValid) {
      console.warn(
        `[onboarding] validation issues for ${uid}: ${onboardingValidation.message}`
      );
    }

    const db = admin.firestore();
    const DAYS_PER_MONTH = 30.4;

    // Fetch user's country from their profile if not provided in submission
    let userCountry = onboardingData.country;
    if (!userCountry) {
      const userDoc = await db.doc(`users/${uid}`).get();
      if (userDoc.exists) {
        userCountry = userDoc.data().country;
      }
    }
    userCountry = userCountry || "United Kingdom"; // Final fallback

    // Prepare structured onboarding profile based on new spec
    const profileData = {
      profile: {
        householdSize: parseInt(onboardingData.householdSize) || 1,
        country: userCountry,
      },
      electricity: {
        kwhMonth: parseFloat(onboardingData.electricityKwhMonth) || 0,
      },
      homeFuels: {
        enabled: onboardingData.homeFuelsEnabled === "yes_fuels",
        selectedFuels: onboardingData.selectedFuels || [],
        // Natural Gas - now with value/unit format
        gas: {
          value: parseFloat(onboardingData.gasUsage?.value) || 0,
          unit: onboardingData.gasUsage?.unit || "kwh",
        },
        // LPG - now with value/unit format
        lpg: {
          value: parseFloat(onboardingData.lpgUsage?.value) || 0,
          unit: onboardingData.lpgUsage?.unit || "litres",
        },
        // Heating Oil - now with value/unit format
        heatingOil: {
          value: parseFloat(onboardingData.heatingOilUsage?.value) || 0,
          unit: onboardingData.heatingOilUsage?.unit || "litres",
        },
        // Coal - still kWh only
        coalKwhMonth: parseFloat(onboardingData.coalKwhMonth) || 0,
        // Wood/Biomass - now with value/unit format
        wood: {
          value: parseFloat(onboardingData.woodUsage?.value) || 0,
          unit: onboardingData.woodUsage?.unit || "kg",
          type: onboardingData.woodType || "logs",
        },
        // District Heating - still kWh only
        districtHeatKwhMonth: parseFloat(onboardingData.districtHeatKwhMonth) || 0,
      },
      transport: {
        primaryMode: onboardingData.primaryMode,
        carFuelType: onboardingData.carFuelType,
        distanceRange: onboardingData.distanceRange,
        // Use directly provided kmPerDay if available, otherwise calculate from distanceRange
        kmPerDay: onboardingData.kmPerDay
          ? parseFloat(onboardingData.kmPerDay)
          : getKmFromDistanceRange(onboardingData.distanceRange, onboardingData.exactKmPerDay),
        occupancy: parseInt(onboardingData.occupancy) || 1,
        mileageBracket: onboardingData.mileageBracket,
      },
      flights: {
        flightsPerYear: onboardingData.flightsPerYear || {},
      },
      diet: {
        category: onboardingData.dietCategory,
        mealsPerDay: parseInt(onboardingData.mealsPerDay) || 3,
      },
      lifestyle: {
        devices: {
          smartphone: {
            count: parseInt(onboardingData.devices?.smartphone?.count) || 1,
            replaceYears: parseInt(onboardingData.devices?.smartphone?.replaceYears) || 3,
          },
          laptop: {
            count: parseInt(onboardingData.devices?.laptop?.count) || 1,
            replaceYears: parseInt(onboardingData.devices?.laptop?.replaceYears) || 4,
          },
          tv: {
            count: parseInt(onboardingData.devices?.tv?.count) || 0,
            replaceYears: parseInt(onboardingData.devices?.tv?.replaceYears) || 8,
          },
        },
        hotel: {
          nightsPerYear: parseInt(onboardingData.hotelNightsPerYear) || 0,
          roomOccupancy: parseInt(onboardingData.hotelRoomOccupancy) || 1,
        },
        water: (() => {
          const value = parseFloat(onboardingData.waterUsage?.value) || 0;
          const unit = onboardingData.waterUsage?.unit || "m3";
          // Convert to m³ for storage and calculation
          let m3PerMonth = value;
          if (unit === "litres") {
            m3PerMonth = value / 1000;
          } else if (unit === "gallons") {
            m3PerMonth = value * 0.00454609;
          }
          return {
            usageValue: value,
            usageUnit: unit,
            usageM3Month: m3PerMonth,
          };
        })(),
        clothing: {
          tshirts: {
            count: parseFloat(onboardingData.clothing?.tshirts?.count ?? onboardingData.clothing?.tshirts) || 0,
            period: onboardingData.clothing?.tshirts?.period || 'yearly',
          },
          jeans: {
            count: parseFloat(onboardingData.clothing?.jeans?.count ?? onboardingData.clothing?.jeans) || 0,
            period: onboardingData.clothing?.jeans?.period || 'yearly',
          },
          shoes: {
            count: parseFloat(onboardingData.clothing?.shoes?.count ?? onboardingData.clothing?.shoes) || 0,
            period: onboardingData.clothing?.shoes?.period || 'yearly',
          },
        },
      },
    };

    // Sanitize for Firestore
    const sanitizeForFirestore = (obj) => {
      const clean = {};
      for (const [k, v] of Object.entries(obj)) {
        if (v !== undefined && v !== null) {
          if (Array.isArray(v)) {
            clean[k] = v;
          } else if (typeof v === "object") {
            clean[k] = sanitizeForFirestore(v);
          } else {
            clean[k] = v;
          }
        }
      }
      return clean;
    };

    const sanitizedProfile = sanitizeForFirestore(profileData);

    // Save onboarding profile
    const onboardingRef = db.doc(`users/${uid}/onboardingProfile/data`);
    await onboardingRef.set({
      ...sanitizedProfile,
      completedAt: FieldValue.serverTimestamp(),
      version: "4.0", // new spec version
    });

    // ========================================
    // CALCULATE CARBON FOOTPRINT
    // Using formulas from spec document
    // ========================================
    const breakdown = {};
    const householdSize = profileData.profile.householdSize;
    const country = profileData.profile.country;

    // 1. ELECTRICITY (kg CO2e/day)
    // Formula: (kwhMonth / DAYS_PER_MONTH / householdSize) * grid_EF
    const countryDocId = country.toLowerCase().replace(/\s+/g, "_");
    const electricityEfDoc = await db
      .collection("electricity_efs")
      .doc(countryDocId)
      .get();
    const gridEF = electricityEfDoc.exists
      ? electricityEfDoc.data().SUM
      : 0.4; // fallback

    const electricityDaily =
      (profileData.electricity.kwhMonth / DAYS_PER_MONTH / householdSize) *
      gridEF;

    breakdown.electricity = parseFloat(electricityDaily.toFixed(3));

    // 2. HOME FUELS (kg CO2e/day)
    let homeFuelsDaily = 0;
    if (profileData.homeFuels.enabled) {
      const selectedFuels = profileData.homeFuels.selectedFuels;

      // Natural gas - with unit conversion
      if (selectedFuels.includes("natural_gas") && profileData.homeFuels.gas.value > 0) {
        const gasValue = profileData.homeFuels.gas.value;
        const gasUnit = profileData.homeFuels.gas.unit;

        // Convert to kWh for calculation (EF is per kWh)
        let gasKwh = gasValue;
        let gasDocId = "natural_gas_kwh_net_cv";

        if (gasUnit === "m3") {
          // Use m³-specific EF instead of converting
          gasDocId = "natural_gas_cubic_metres";
        } else if (gasUnit === "therms") {
          // 1 therm = 29.3071 kWh
          gasKwh = gasValue * 29.3071;
        }
        // kWh stays as-is

        const gasEfDoc = await db.collection("fuel_efs").doc(gasDocId).get();
        const gasEF = gasEfDoc.exists ? gasEfDoc.data().WTW_kgCO2e : 0.184;
        const gasDaily = (gasUnit === "m3" ? gasValue : gasKwh) / DAYS_PER_MONTH / householdSize * gasEF;
        homeFuelsDaily += gasDaily;
      }

      // LPG - with unit conversion
      if (selectedFuels.includes("lpg") && profileData.homeFuels.lpg.value > 0) {
        const lpgValue = profileData.homeFuels.lpg.value;
        const lpgUnit = profileData.homeFuels.lpg.unit;

        // Convert to litres for calculation (EF is per litre)
        let lpgLitres = lpgValue;
        if (lpgUnit === "kg") {
          // 1 kg LPG ≈ 1.96 litres
          lpgLitres = lpgValue * 1.96;
        } else if (lpgUnit === "kwh") {
          // 1 litre LPG ≈ 7.08 kWh
          lpgLitres = lpgValue / 7.08;
        }
        // litres stays as-is

        const lpgEfDoc = await db.collection("fuel_efs").doc("lpg_litres").get();
        const lpgEF = lpgEfDoc.exists ? lpgEfDoc.data().WTW_kgCO2e : 1.55;
        const lpgDaily = lpgLitres / DAYS_PER_MONTH / householdSize * lpgEF;
        homeFuelsDaily += lpgDaily;
      }

      // Heating oil - with unit conversion
      if (selectedFuels.includes("heating_oil") && profileData.homeFuels.heatingOil.value > 0) {
        const oilValue = profileData.homeFuels.heatingOil.value;
        const oilUnit = profileData.homeFuels.heatingOil.unit;

        // Convert to litres for calculation (EF is per litre)
        let oilLitres = oilValue;
        if (oilUnit === "gallons") {
          // 1 UK gallon = 4.54609 litres
          oilLitres = oilValue * 4.54609;
        } else if (oilUnit === "kwh") {
          // 1 litre burning oil ≈ 10.35 kWh
          oilLitres = oilValue / 10.35;
        }
        // litres stays as-is

        const oilEfDoc = await db.collection("fuel_efs").doc("burning_oil_litres").get();
        const oilEF = oilEfDoc.exists ? oilEfDoc.data().WTW_kgCO2e : 2.96;
        const oilDaily = oilLitres / DAYS_PER_MONTH / householdSize * oilEF;
        homeFuelsDaily += oilDaily;
      }

      // Coal - kWh only (no conversion needed)
      if (selectedFuels.includes("coal") && profileData.homeFuels.coalKwhMonth > 0) {
        const coalKwh = profileData.homeFuels.coalKwhMonth;
        const coalEfDoc = await db.collection("fuel_efs").doc("coal_domestic_kwh_net_cv").get();
        const coalEF = coalEfDoc.exists ? coalEfDoc.data().WTW_kgCO2e : 0.39;
        const coalDaily = coalKwh / DAYS_PER_MONTH / householdSize * coalEF;
        homeFuelsDaily += coalDaily;
      }

      // Wood/biomass - with unit conversion
      if (selectedFuels.includes("wood") && profileData.homeFuels.wood.value > 0) {
        const woodValue = profileData.homeFuels.wood.value;
        const woodUnit = profileData.homeFuels.wood.unit;
        const woodType = profileData.homeFuels.wood.type || "logs";

        // Energy content per kg (kWh/kg) varies by wood type
        const woodEnergyContent = {
          logs: 4.1,    // kWh per kg
          chips: 3.5,   // kWh per kg
          pellets: 4.8, // kWh per kg
        };

        // Convert to kWh for calculation
        let woodKwh = woodValue;
        if (woodUnit === "kg") {
          woodKwh = woodValue * (woodEnergyContent[woodType] || 4.1);
        } else if (woodUnit === "tonnes") {
          woodKwh = woodValue * 1000 * (woodEnergyContent[woodType] || 4.1);
        }
        // kWh stays as-is

        const woodDocId = `wood_${woodType}_kwh`;
        const woodEfDoc = await db.collection("fuel_efs").doc(woodDocId).get();
        const woodEF = woodEfDoc.exists ? woodEfDoc.data().WTW_kgCO2e : 0.015;
        const woodDaily = woodKwh / DAYS_PER_MONTH / householdSize * woodEF;
        homeFuelsDaily += woodDaily;
      }

      // District heating - kWh only (no conversion needed)
      if (selectedFuels.includes("district_heating") && profileData.homeFuels.districtHeatKwhMonth > 0) {
        const districtKwh = profileData.homeFuels.districtHeatKwhMonth;
        const districtEfDoc = await db.collection("fuel_efs").doc("district_heat_and_steam_kwh").get();
        const districtEF = districtEfDoc.exists ? districtEfDoc.data().WTW_kgCO2e : 0.08;
        const districtDaily = districtKwh / DAYS_PER_MONTH / householdSize * districtEF;
        homeFuelsDaily += districtDaily;
      }
    }
    breakdown.homeFuels = parseFloat(homeFuelsDaily.toFixed(3));

    // 3. TRANSPORT (kg CO2e/day)
    // Formula: kmPerDay * EF_eff (where EF_eff = EF_vehicle_km / occupancy for cars)
    let transportDaily = 0;
    const primaryMode = profileData.transport.primaryMode;
    const carFuelType = profileData.transport.carFuelType;
    const kmPerDay = profileData.transport.kmPerDay;
    const occupancy = profileData.transport.occupancy || 1;

    if (primaryMode === "car") {
      if (carFuelType === "ev") {
        // EV: lookup country-specific EV factor
        const evDocId = `${countryDocId}_car_battery_ev`;
        const evEfDoc = await db.collection("transport_car_efs").doc(evDocId).get();
        const evEF = evEfDoc.exists ? evEfDoc.data().EF_kgCO2e_per_unit : 0.05;
        transportDaily = (kmPerDay * evEF) / occupancy;
      } else if (carFuelType === "hybrid") {
        // Hybrid: use reduced petrol factor
        const mileage = profileData.transport.mileageBracket || "16_25";
        const mileageDocId = `petrol_${mileage}`;
        const carEfDoc = await db.collection("car_mileage_efs").doc(mileageDocId).get();
        const carEF = carEfDoc.exists ? carEfDoc.data().WTW_kgCO2e_per_vehicle_km : 0.15;
        transportDaily = (kmPerDay * carEF * 0.7) / occupancy; // 30% reduction for hybrid
      } else if (["petrol", "diesel", "lpg"].includes(carFuelType)) {
        // ICE car: lookup mileage-based factor
        const mileage = profileData.transport.mileageBracket || "10_15";
        const mileageDocId = `${carFuelType}_${mileage}`;
        const carEfDoc = await db.collection("car_mileage_efs").doc(mileageDocId).get();
        const carEF = carEfDoc.exists ? carEfDoc.data().WTW_kgCO2e_per_vehicle_km : 0.2;
        transportDaily = (kmPerDay * carEF) / occupancy;
      }
    } else if (primaryMode === "bus") {
      // Bus: per passenger-km
      transportDaily = kmPerDay * 0.089;
    } else if (primaryMode === "metro_train") {
      // Metro/Train: per passenger-km
      transportDaily = kmPerDay * 0.041;
    } else if (primaryMode === "two_wheeler") {
      // Two-wheeler: approximate factor
      transportDaily = kmPerDay * 0.08;
    }
    // bicycle, walking, work_from_home = 0

    breakdown.transport = parseFloat(transportDaily.toFixed(3));

    // 4. FLIGHTS (kg CO2e/day)
    // Formula: SUM(flights_per_year * EF_avg_flight) / 365
    let flightsAnnual = 0;
    const flightsPerYear = profileData.flights.flightsPerYear || {};

    // Handle both flat format (short_haul_Economy: 2) and nested format ({short_haul: {Economy: 2}})
    for (const [key, value] of Object.entries(flightsPerYear)) {
      if (typeof value === "object" && value !== null) {
        // Nested format: {short_haul: {Economy: 2, Business: 1}}
        const haul = key;
        for (const [cabinClass, count] of Object.entries(value)) {
          if (count > 0) {
            const flightDocId = `${haul}_${cabinClass.toLowerCase().replace(/\s+/g, "_")}`;
            const flightEfDoc = await db.collection("flight_efs").doc(flightDocId).get();
            const flightEF = flightEfDoc.exists ? flightEfDoc.data().EF_kgCO2e_per_avg_flight : 500;
            flightsAnnual += count * flightEF;
          }
        }
      } else if (typeof value === "number" && value > 0) {
        // Flat format: short_haul_Economy: 2
        // Key format: {haul}_{class} e.g., "short_haul_Economy" or "long_haul_Premium_Economy"
        const flightDocId = key.toLowerCase();
        const flightEfDoc = await db.collection("flight_efs").doc(flightDocId).get();
        const flightEF = flightEfDoc.exists ? flightEfDoc.data().EF_kgCO2e_per_avg_flight : 500;
        flightsAnnual += value * flightEF;
      }
    }
    breakdown.flights = parseFloat((flightsAnnual / 365).toFixed(3));

    // 5. FOOD (kg CO2e/day)
    // Formula: EF_diet_kg_per_day (directly from Food_EFs)
    const dietCategory = profileData.diet.category || "vegetarian";
    const foodEfDoc = await db.collection("food_efs").doc(dietCategory).get();
    const foodDaily = foodEfDoc.exists
      ? foodEfDoc.data().EF_kgCO2e_per_day
      : 3.5;
    breakdown.food = parseFloat(foodDaily.toFixed(3));

    // Store food per meal for daily logging
    const foodPerMeal = foodDaily / profileData.diet.mealsPerDay;

    // 6. LIFESTYLE (kg CO2e/day)
    // Devices, Hotels, Water, Clothing
    let lifestyleDaily = 0;

    // 6a. Devices - amortized embodied emissions
    const deviceEFs = {
      smartphone: 55,   // kgCO2e embodied (iPhone 17)
      laptop: 198,      // kgCO2e embodied (MacBook Pro 14")
      tv: 1502,         // kgCO2e embodied (Samsung 75" QLED)
    };

    const devices = profileData.lifestyle.devices;
    const smartphoneDaily = (devices.smartphone.count * deviceEFs.smartphone) / (devices.smartphone.replaceYears * 365);
    const laptopDaily = (devices.laptop.count * deviceEFs.laptop) / (devices.laptop.replaceYears * 365);
    const tvDaily = (devices.tv.count * deviceEFs.tv) / (devices.tv.replaceYears * 365);

    lifestyleDaily += smartphoneDaily + laptopDaily + tvDaily;

    // 6b. Hotels - country-specific EF
    let hotelDaily = 0;
    if (profileData.lifestyle.hotel.nightsPerYear > 0) {
      const hotelEfDoc = await db.collection("hotel_efs").doc(countryDocId).get();
      const hotelEF = hotelEfDoc.exists ? hotelEfDoc.data().kgCO2e_per_room_night : 25; // fallback median
      hotelDaily = (profileData.lifestyle.hotel.nightsPerYear * hotelEF) /
                       (365 * profileData.lifestyle.hotel.roomOccupancy);
      lifestyleDaily += hotelDaily;
    }

    // 6c. Water - UK2025 factors (supply + treatment)
    const waterEF = 0.1913 + 0.17088; // 0.36218 kgCO2e per m³
    const waterM3PerMonth = profileData.lifestyle.water.usageM3Month;
    const waterDaily = (waterM3PerMonth / DAYS_PER_MONTH / householdSize) * waterEF;
    lifestyleDaily += waterDaily;

    // 6d. Clothing - separate item EFs with monthly/yearly conversion
    // Each item has: { count, period } where period is 'monthly' or 'yearly'
    // If monthly, multiply by 12 to get yearly count, then divide by 365 for daily
    const clothingEFs = {
      tshirts: 7.5,    // kgCO2e per T-shirt/top
      jeans: 21.042,   // kgCO2e per jeans/trousers
      shoes: 14.0,     // kgCO2e per pair of shoes
    };
    const clothing = profileData.lifestyle.clothing;

    // Helper function to get yearly count from count and period
    const getYearlyCount = (item) => {
      const count = item?.count ?? item ?? 0; // Support both new and legacy format
      const period = item?.period || 'yearly';
      return period === 'monthly' ? count * 12 : count;
    };

    const tshirtsYearly = getYearlyCount(clothing.tshirts);
    const jeansYearly = getYearlyCount(clothing.jeans);
    const shoesYearly = getYearlyCount(clothing.shoes);

    const tshirtsDaily = (tshirtsYearly * clothingEFs.tshirts) / 365;
    const jeansDaily = (jeansYearly * clothingEFs.jeans) / 365;
    const shoesDaily = (shoesYearly * clothingEFs.shoes) / 365;
    const clothingDaily = tshirtsDaily + jeansDaily + shoesDaily;
    lifestyleDaily += clothingDaily;

    breakdown.lifestyle = parseFloat(lifestyleDaily.toFixed(3));

    // TOTAL
    const total = Object.values(breakdown).reduce((sum, val) => sum + val, 0);

    const carbonData = {
      totalCarbonFootprint: parseFloat(total.toFixed(2)),
      breakdown,
      foodPerMeal: parseFloat(foodPerMeal.toFixed(3)),
      unit: "kg CO2e per day",
      category: calculateCarbonCategory(total),
      calculatedAt: FieldValue.serverTimestamp(),
    };

    // Save carbon profile
    const carbonRef = db.doc(`users/${uid}/carbonProfile/baseline`);
    await carbonRef.set(carbonData);

    // Gamification (award onboarding bonus)
    const gamificationRef = db.doc(`users/${uid}/gamification/data`);
    const gamificationDoc = await gamificationRef.get();

    if (!gamificationDoc.exists) {
      await gamificationRef.set({
        ecoPoints: 50,
        onboardingBonus: 50,
        level: 1,
        totalChallengesCompleted: 0,
        createdAt: FieldValue.serverTimestamp(),
        lastUpdated: FieldValue.serverTimestamp(),
      });
    } else {
      const existing = gamificationDoc.data();
      if (!existing.onboardingBonus) {
        await gamificationRef.update({
          ecoPoints: FieldValue.increment(50),
          onboardingBonus: 50,
          lastUpdated: FieldValue.serverTimestamp(),
        });
      }
    }

    return res.status(200).json({
      message: "EcoCue onboarding completed successfully!",
      carbonData,
      gamificationBonus: 50,
      recommendations: generateRecommendations(profileData, total),
    });
  } catch (error) {
    console.error("submitOnboarding error:", error);
    return res.status(500).json({
      error: "Failed to save onboarding data.",
      details: error.message,
    });
  }
};

// Helper function to categorize carbon footprint
const getCarbonCategory = (carbonFootprint) => {
  if (carbonFootprint < 10) return "Low Impact";
  if (carbonFootprint < 20) return "Moderate Impact";
  if (carbonFootprint < 30) return "High Impact";
  return "Very High Impact";
};

// Helper function to generate personalized recommendations
// const generateRecommendations = (profileData, carbonFootprint) => {
//   const recommendations = [];

//   // Transport recommendations
//   if (profileData.transport.primaryMode === "personal_car") {
//     recommendations.push({
//       category: "Transportation",
//       suggestion:
//         "Consider using public transport or carpooling 2-3 days per week",
//       potentialSaving: "3-5 kg CO2e per day",
//     });
//   }

//   // Diet recommendations
//   if ((profileData.diet.meatPercentage || 0) > 50) {
//     recommendations.push({
//       category: "Diet",
//       suggestion:
//         "Try reducing meat consumption by 20-30% and increase plant-based meals",
//       potentialSaving: "1-3 kg CO2e per day",
//     });
//   }

//   // Electricity recommendations
//   if (profileData.electricity.appliances?.includes("air_conditioner")) {
//     recommendations.push({
//       category: "Energy",
//       suggestion:
//         "Set AC temperature to 24°C and use fans to supplement cooling",
//       potentialSaving: "1-2 kg CO2e per day",
//     });
//   }

//   // Lifestyle recommendations
//   if (profileData.lifestyle.wasteManagement === "throw_everything") {
//     recommendations.push({
//       category: "Waste",
//       suggestion:
//         "Start with basic waste segregation - separate dry and wet waste",
//       potentialSaving: "0.5-1 kg CO2e per day",
//     });
//   }

//   return recommendations.slice(0, 3); // Return top 3 recommendations
// };

// Get onboarding progress
export const getOnboardingProgress = async (req, res) => {
  try {
    const uid = req.user.uid;

    const onboardingRef = admin
      .firestore()
      .doc(`users/${uid}/onboardingProfile/data`);
    const onboardingDoc = await onboardingRef.get();

    if (!onboardingDoc.exists) {
      return res.status(200).json({
        isCompleted: false,
        progress: 0,
        totalQuestions: 18,
        completedQuestions: 0,
        nextQuestion: 1,
      });
    }

    const onboardingData = onboardingDoc.data();

    // Check if survey was completed with the NEW structure
    // New structure nests data: profile.householdSize, diet.category, etc.
    // Also check for completedAt timestamp which is set on successful submission
    const hasNewStructure = onboardingData.completedAt &&
      (onboardingData.profile?.householdSize !== undefined ||
       onboardingData.diet?.category !== undefined ||
       onboardingData.version === "4.0");

    const isCompleted = hasNewStructure && onboardingData.completedAt;

    if (isCompleted) {
      return res.status(200).json({
        isCompleted: true,
        progress: 100,
        totalQuestions: 18,
        completedQuestions: 18,
        nextQuestion: null,
        lastUpdated: onboardingData.completedAt || onboardingData.lastUpdated,
      });
    }

    // If not completed with new structure, always start fresh
    return res.status(200).json({
      isCompleted: false,
      progress: 0,
      totalQuestions: 18,
      completedQuestions: 0,
      nextQuestion: 1,
    });
  } catch (error) {
    console.error("getOnboardingProgress error:", error);
    return res
      .status(500)
      .json({ error: "Failed to fetch onboarding progress." });
  }
};


export const allCarbonData = async (req, res) => {
  try {
    const db = admin.firestore();

 
    const { uid } = req.user;
    const carbonProfiles = [];
    const pageSize = 1000; 
    let lastDocSnapshot = null;
    let hasMore = true;
    let currentUserCarbonData = null;

    while (hasMore) {
      let query = db.collectionGroup("carbonProfile").orderBy("__name__"); 

      if (lastDocSnapshot) {
        query = query.startAfter(lastDocSnapshot);
      }

      const snapshot = await query.limit(pageSize).get();

      if (snapshot.empty) {
        hasMore = false;
        break;
      }

      // Extract user IDs from the collection path
      snapshot.docs.forEach((doc) => {
        const pathSegments = doc.ref.path.split("/");
        const userId = pathSegments[1]; 
        const data = doc.data();

        const profileData = {
          uid: userId,
          totalCarbonFootprint: data.totalCarbonFootprint,
        };

        carbonProfiles.push(profileData);

        // Store current user's carbon data
        if (userId === uid) {
          currentUserCarbonData = profileData;
        }
      });

      lastDocSnapshot = snapshot.docs[snapshot.docs.length - 1];
    }

    // Calculate average carbon footprint
    const totalCarbonFootprint = carbonProfiles.reduce(
      (sum, profile) => sum + profile.totalCarbonFootprint,
      0
    );
    const averageCarbonFootprint =
      carbonProfiles.length > 0
        ? totalCarbonFootprint / carbonProfiles.length
        : 0;

  
    const highestCarbonUser = carbonProfiles.reduce(
      (max, profile) =>
        profile.totalCarbonFootprint > max.totalCarbonFootprint ? profile : max,
      carbonProfiles[0] || { uid: null, totalCarbonFootprint: 0 }
    );

 
    const lowestCarbonUser = carbonProfiles.reduce(
      (min, profile) =>
        profile.totalCarbonFootprint < min.totalCarbonFootprint ? profile : min,
      carbonProfiles[0] || { uid: null, totalCarbonFootprint: 0 }
    );

    return res.status(200).json({
      currentUser: currentUserCarbonData || {
        uid,
        totalCarbonFootprint: null,
        message: "User has not completed onboarding",
      },
      // allUsers: carbonProfiles,
      summary: {
        totalUsers: carbonProfiles.length,
        averageCarbonFootprint: parseFloat(averageCarbonFootprint.toFixed(2)),
        totalCarbonFootprintSum: parseFloat(totalCarbonFootprint.toFixed(2)),
        highestCarbonUser: {
          uid: highestCarbonUser.uid,
          totalCarbonFootprint: parseFloat(
            highestCarbonUser.totalCarbonFootprint.toFixed(2)
          ),
        },
        lowestCarbonUser: {
          uid: lowestCarbonUser.uid,
          totalCarbonFootprint: parseFloat(
            lowestCarbonUser.totalCarbonFootprint.toFixed(2)
          ),
        },
      },
    });
  } catch (error) {
    console.error("Error fetching all carbon data:", error);
    return res.status(500).json({ error: "Failed to fetch all carbon data." });
  }
};

// Get current user's baseline carbon profile
export const getCarbonProfile = async (req, res) => {
  try {
    const { uid } = req.user;
    const db = admin.firestore();

    const carbonRef = db.doc(`users/${uid}/carbonProfile/baseline`);
    const carbonDoc = await carbonRef.get();

    if (!carbonDoc.exists) {
      return res.status(404).json({
        error: "Carbon profile not found",
        message: "User has not completed onboarding survey",
      });
    }

    const carbonData = carbonDoc.data();

    return res.status(200).json({
      totalCarbonFootprint: carbonData.totalCarbonFootprint || 0,
      breakdown: carbonData.breakdown || {},
      unit: carbonData.unit || "kg CO2e per day",
      category: carbonData.category || "Unknown",
      calculatedAt: carbonData.calculatedAt || null,
    });
  } catch (error) {
    console.error("Error fetching carbon profile:", error);
    return res.status(500).json({ error: "Failed to fetch carbon profile." });
  }
};

export const getDashboardData = async (req, res) => {
  try {
    const uid = req.user.uid;

    const userRef = admin.firestore().doc(`users/${uid}`);
    const gamificationRef = admin
      .firestore()
      .doc(`users/${uid}/gamification/data`);
    const carbonRef = admin
      .firestore()
      .doc(`users/${uid}/carbonProfile/baseline`);

    const [userDoc, gamificationDoc, carbonDoc] = await Promise.all([
      userRef.get(),
      gamificationRef.get(),
      carbonRef.get(),
    ]);

    // Get current gamification data
    let gamificationData = gamificationDoc.exists
      ? gamificationDoc.data()
      : {
          ecoPoints: 0,
          level: 1,
          badges: [],
          totalChallengesCompleted: 0,
        };

    // Validate streak continuity but be less aggressive about breaking streaks
    if (
      gamificationData.dailyLogStreak > 0 &&
      gamificationData.lastDailyLogDate
    ) {
      const lastDate = new Date(gamificationData.lastDailyLogDate);
      const today = new Date();
      const daysSinceLastLog = Math.floor(
        (today - lastDate) / (1000 * 60 * 60 * 24)
      );

      // Only break streaks if they're really stale (more than 2 days)
      // Let the daily logs controller handle 1-day gaps naturally
      if (daysSinceLastLog > 2) {
        // Streak is very stale - reset it
        // Save the previous best streak if it was better
        let updateFields = {
          dailyLogStreak: 0,
          lastDailyLogDate: null,
          streakStartDate: null,
        };

        if (
          gamificationData.dailyLogStreak >
          (gamificationData.previousBestStreak || 0)
        ) {
          updateFields.previousBestStreak = gamificationData.dailyLogStreak;
        }

        await gamificationRef.update(updateFields);

        // Update our local data
        gamificationData.dailyLogStreak = 0;
        gamificationData.lastDailyLogDate = null;
        gamificationData.streakStartDate = null;
        if (updateFields.previousBestStreak) {
          gamificationData.previousBestStreak = updateFields.previousBestStreak;
        }
      } else if (
        !gamificationData.streakStartDate &&
        gamificationData.dailyLogStreak > 0
      ) {
        // Backfill start date for existing streaks
        const startDate = new Date(lastDate);
        startDate.setDate(
          startDate.getDate() - (gamificationData.dailyLogStreak - 1)
        );
        const calculatedStartDate = startDate.toISOString().split("T")[0];

        // Update the database with calculated start date
        await gamificationRef.update({
          streakStartDate: calculatedStartDate,
        });

        // Update our local data
        gamificationData.streakStartDate = calculatedStartDate;
      }
    }

    // Get recent challenge completions for updated points calculation
    const challengesCollection = admin
      .firestore()
      .collection("users")
      .doc(uid)
      .collection("challenges");

    // Get completed challenges
    const completedChallengesSnapshot = await challengesCollection
      .where("isCompleted", "==", true)
      .get();

    // Get active challenges
    const activeChallengesSnapshot = await challengesCollection
      .where("isCompleted", "==", false)
      .get();

    // Calculate total points from completed challenges
    let totalChallengePoints = 0;
    const recentCompletedChallenges = [];

    completedChallengesSnapshot.forEach((doc) => {
      const challengeData = doc.data();
      if (challengeData.pointsEarned) {
        totalChallengePoints += challengeData.pointsEarned;
      }
      recentCompletedChallenges.push({
        id: doc.id,
        name: challengeData.challengeName,
        pointsEarned: challengeData.pointsEarned || 0,
        completedAt: challengeData.completedAt,
        badgeEarned: challengeData.badgeEarned,
      });
    });

    // gamificationData is already defined above with backfill logic

    // Calculate updated eco points including challenge rewards
    const baseEcoPoints = gamificationData.ecoPoints || 0;
    const updatedEcoPoints = baseEcoPoints; // Challenges already add points to gamification

    // Calculate current level based on total points
    const currentLevel = Math.floor(updatedEcoPoints / 100) + 1;

    const dashboardData = {
      name: userDoc.exists ? userDoc.data().name : null,
      profilePictureUrl: userDoc.exists
        ? userDoc.data().profilePictureUrl
        : null,
      ecoPoints: updatedEcoPoints,
      level: currentLevel,
      badges: gamificationData.badges || [],
      baselineCarbonFootprint: carbonDoc.exists ? carbonDoc.data() : null,

      // Enhanced dashboard data
      challengeStats: {
        totalCompleted: recentCompletedChallenges.length,
        totalActive: activeChallengesSnapshot.size,
        totalPointsFromChallenges: totalChallengePoints,
        recentCompletions: recentCompletedChallenges
          .sort((a, b) => (b.completedAt || 0) - (a.completedAt || 0))
          .slice(0, 5), // Last 5 completed
      },

      // Points breakdown
      pointsBreakdown: {
        total: updatedEcoPoints,
        fromChallenges: totalChallengePoints,
        fromOnboarding: 50, // Onboarding bonus
        fromDailyLogs: Math.max(
          0,
          updatedEcoPoints - totalChallengePoints - 50
        ),
      },

      // Current streak and level info (with intelligent validation)
      streakInfo: {
        count: gamificationData.dailyLogStreak || 0,
        lastDate: gamificationData.lastDailyLogDate || null,
        startDate: gamificationData.streakStartDate || null,
        previousBestStreak: gamificationData.previousBestStreak || 0,
        streakBadges: gamificationData.streakBadges || [],
        // Streak is valid if: no streak (0) OR last log was within 2 days
        isValid:
          gamificationData.dailyLogStreak === 0 ||
          (gamificationData.lastDailyLogDate &&
            Math.floor(
              (new Date() - new Date(gamificationData.lastDailyLogDate)) /
                (1000 * 60 * 60 * 24)
            ) <= 2),
      },
      levelProgress: {
        currentLevel: currentLevel,
        pointsInCurrentLevel: updatedEcoPoints % 100,
        pointsToNextLevel: 100 - (updatedEcoPoints % 100),
        totalPointsForNextLevel: currentLevel * 100,
      },

      // Additional active challenges info
      activeChallenges: [],
    };

    // Add active challenges details
    activeChallengesSnapshot.forEach((doc) => {
      const challengeData = doc.data();
      dashboardData.activeChallenges.push({
        id: doc.id,
        name: challengeData.challengeName,
        type: challengeData.challengeType,
        progress: challengeData.progress || 0,
        duration: challengeData.duration || 1,
        pointsReward: challengeData.pointsReward || 0,
        badgeReward: challengeData.badgeReward,
        lastProgressDate: challengeData.lastProgressDate,
      });
    });

    return res.status(200).json({
      message: "Dashboard data retrieved successfully",
      dashboardData,
    });
  } catch (error) {
    console.error("getDashboardData error:", error);
    return res.status(500).json({ error: "Failed to fetch dashboard data." });
  }
};

// ========================================
// GUEST MODE ENDPOINTS
// ========================================

/**
 * Calculate carbon footprint without saving to user account.
 * For guest users who haven't signed up yet.
 */
export const calculateCarbonOnly = async (req, res) => {
  try {
    const onboardingData = req.body;

    if (typeof onboardingData !== "object" || Array.isArray(onboardingData)) {
      return res.status(400).json({ error: "Invalid onboarding data format" });
    }

    const db = admin.firestore();
    const DAYS_PER_MONTH = 30.4;

    // Use provided country or default to UK
    const userCountry = onboardingData.country || "United Kingdom";

    // Build profile data (same logic as submitOnboarding)
    const profileData = {
      profile: {
        householdSize: parseInt(onboardingData.householdSize) || 1,
        country: userCountry,
      },
      electricity: {
        kwhMonth: parseFloat(onboardingData.electricityKwhMonth) || 0,
      },
      homeFuels: {
        enabled: onboardingData.homeFuelsEnabled === "yes_fuels",
        selectedFuels: onboardingData.selectedFuels || [],
        gas: {
          value: parseFloat(onboardingData.gasUsage?.value) || 0,
          unit: onboardingData.gasUsage?.unit || "kwh",
        },
        lpg: {
          value: parseFloat(onboardingData.lpgUsage?.value) || 0,
          unit: onboardingData.lpgUsage?.unit || "litres",
        },
        heatingOil: {
          value: parseFloat(onboardingData.heatingOilUsage?.value) || 0,
          unit: onboardingData.heatingOilUsage?.unit || "litres",
        },
        coalKwhMonth: parseFloat(onboardingData.coalKwhMonth) || 0,
        wood: {
          value: parseFloat(onboardingData.woodUsage?.value) || 0,
          unit: onboardingData.woodUsage?.unit || "kg",
          type: onboardingData.woodType || "logs",
        },
        districtHeatKwhMonth: parseFloat(onboardingData.districtHeatKwhMonth) || 0,
      },
      transport: {
        primaryMode: onboardingData.primaryMode,
        carFuelType: onboardingData.carFuelType,
        distanceRange: onboardingData.distanceRange,
        kmPerDay: onboardingData.kmPerDay
          ? parseFloat(onboardingData.kmPerDay)
          : getKmFromDistanceRange(onboardingData.distanceRange, onboardingData.exactKmPerDay),
        occupancy: parseInt(onboardingData.occupancy) || 1,
        mileageBracket: onboardingData.mileageBracket,
      },
      flights: {
        flightsPerYear: onboardingData.flightsPerYear || {},
      },
      diet: {
        category: onboardingData.dietCategory,
        mealsPerDay: parseInt(onboardingData.mealsPerDay) || 3,
      },
      lifestyle: {
        devices: {
          smartphone: {
            count: parseInt(onboardingData.devices?.smartphone?.count) || 1,
            replaceYears: parseInt(onboardingData.devices?.smartphone?.replaceYears) || 3,
          },
          laptop: {
            count: parseInt(onboardingData.devices?.laptop?.count) || 1,
            replaceYears: parseInt(onboardingData.devices?.laptop?.replaceYears) || 4,
          },
          tv: {
            count: parseInt(onboardingData.devices?.tv?.count) || 0,
            replaceYears: parseInt(onboardingData.devices?.tv?.replaceYears) || 8,
          },
        },
        hotel: {
          nightsPerYear: parseInt(onboardingData.hotelNightsPerYear) || 0,
          roomOccupancy: parseInt(onboardingData.hotelRoomOccupancy) || 1,
        },
        water: (() => {
          const value = parseFloat(onboardingData.waterUsage?.value) || 0;
          const unit = onboardingData.waterUsage?.unit || "m3";
          let m3PerMonth = value;
          if (unit === "litres") {
            m3PerMonth = value / 1000;
          } else if (unit === "gallons") {
            m3PerMonth = value * 0.00454609;
          }
          return {
            usageValue: value,
            usageUnit: unit,
            usageM3Month: m3PerMonth,
          };
        })(),
        clothing: {
          tshirts: {
            count: parseFloat(onboardingData.clothing?.tshirts?.count ?? onboardingData.clothing?.tshirts) || 0,
            period: onboardingData.clothing?.tshirts?.period || 'yearly',
          },
          jeans: {
            count: parseFloat(onboardingData.clothing?.jeans?.count ?? onboardingData.clothing?.jeans) || 0,
            period: onboardingData.clothing?.jeans?.period || 'yearly',
          },
          shoes: {
            count: parseFloat(onboardingData.clothing?.shoes?.count ?? onboardingData.clothing?.shoes) || 0,
            period: onboardingData.clothing?.shoes?.period || 'yearly',
          },
        },
      },
    };

    // ========================================
    // CALCULATE CARBON FOOTPRINT (same as submitOnboarding)
    // ========================================
    const breakdown = {};
    const householdSize = profileData.profile.householdSize;
    const country = profileData.profile.country;

    // 1. ELECTRICITY
    const countryDocId = country.toLowerCase().replace(/\s+/g, "_");
    const electricityEfDoc = await db
      .collection("electricity_efs")
      .doc(countryDocId)
      .get();
    const gridEF = electricityEfDoc.exists
      ? electricityEfDoc.data().SUM
      : 0.4;

    const electricityDaily =
      (profileData.electricity.kwhMonth / DAYS_PER_MONTH / householdSize) *
      gridEF;
    breakdown.electricity = parseFloat(electricityDaily.toFixed(3));

    // 2. HOME FUELS
    let homeFuelsDaily = 0;
    if (profileData.homeFuels.enabled) {
      const selectedFuels = profileData.homeFuels.selectedFuels;

      if (selectedFuels.includes("natural_gas") && profileData.homeFuels.gas.value > 0) {
        const gasValue = profileData.homeFuels.gas.value;
        const gasUnit = profileData.homeFuels.gas.unit;
        let gasKwh = gasValue;
        let gasDocId = "natural_gas_kwh_net_cv";
        if (gasUnit === "m3") {
          gasDocId = "natural_gas_cubic_metres";
        } else if (gasUnit === "therms") {
          gasKwh = gasValue * 29.3071;
        }
        const gasEfDoc = await db.collection("fuel_efs").doc(gasDocId).get();
        const gasEF = gasEfDoc.exists ? gasEfDoc.data().WTW_kgCO2e : 0.184;
        const gasDaily = (gasUnit === "m3" ? gasValue : gasKwh) / DAYS_PER_MONTH / householdSize * gasEF;
        homeFuelsDaily += gasDaily;
      }

      if (selectedFuels.includes("lpg") && profileData.homeFuels.lpg.value > 0) {
        const lpgValue = profileData.homeFuels.lpg.value;
        const lpgUnit = profileData.homeFuels.lpg.unit;
        let lpgLitres = lpgValue;
        if (lpgUnit === "kg") {
          lpgLitres = lpgValue * 1.96;
        } else if (lpgUnit === "kwh") {
          lpgLitres = lpgValue / 7.08;
        }
        const lpgEfDoc = await db.collection("fuel_efs").doc("lpg_litres").get();
        const lpgEF = lpgEfDoc.exists ? lpgEfDoc.data().WTW_kgCO2e : 1.55;
        const lpgDaily = lpgLitres / DAYS_PER_MONTH / householdSize * lpgEF;
        homeFuelsDaily += lpgDaily;
      }

      if (selectedFuels.includes("heating_oil") && profileData.homeFuels.heatingOil.value > 0) {
        const oilValue = profileData.homeFuels.heatingOil.value;
        const oilUnit = profileData.homeFuels.heatingOil.unit;
        let oilLitres = oilValue;
        if (oilUnit === "gallons") {
          oilLitres = oilValue * 4.54609;
        } else if (oilUnit === "kwh") {
          oilLitres = oilValue / 10.35;
        }
        const oilEfDoc = await db.collection("fuel_efs").doc("burning_oil_litres").get();
        const oilEF = oilEfDoc.exists ? oilEfDoc.data().WTW_kgCO2e : 2.96;
        const oilDaily = oilLitres / DAYS_PER_MONTH / householdSize * oilEF;
        homeFuelsDaily += oilDaily;
      }

      if (selectedFuels.includes("coal") && profileData.homeFuels.coalKwhMonth > 0) {
        const coalKwh = profileData.homeFuels.coalKwhMonth;
        const coalEfDoc = await db.collection("fuel_efs").doc("coal_domestic_kwh_net_cv").get();
        const coalEF = coalEfDoc.exists ? coalEfDoc.data().WTW_kgCO2e : 0.39;
        const coalDaily = coalKwh / DAYS_PER_MONTH / householdSize * coalEF;
        homeFuelsDaily += coalDaily;
      }

      if (selectedFuels.includes("wood") && profileData.homeFuels.wood.value > 0) {
        const woodValue = profileData.homeFuels.wood.value;
        const woodUnit = profileData.homeFuels.wood.unit;
        const woodType = profileData.homeFuels.wood.type || "logs";
        const woodEnergyContent = { logs: 4.1, chips: 3.5, pellets: 4.8 };
        let woodKwh = woodValue;
        if (woodUnit === "kg") {
          woodKwh = woodValue * (woodEnergyContent[woodType] || 4.1);
        } else if (woodUnit === "tonnes") {
          woodKwh = woodValue * 1000 * (woodEnergyContent[woodType] || 4.1);
        }
        const woodDocId = `wood_${woodType}_kwh`;
        const woodEfDoc = await db.collection("fuel_efs").doc(woodDocId).get();
        const woodEF = woodEfDoc.exists ? woodEfDoc.data().WTW_kgCO2e : 0.015;
        const woodDaily = woodKwh / DAYS_PER_MONTH / householdSize * woodEF;
        homeFuelsDaily += woodDaily;
      }

      if (selectedFuels.includes("district_heating") && profileData.homeFuels.districtHeatKwhMonth > 0) {
        const districtKwh = profileData.homeFuels.districtHeatKwhMonth;
        const districtEfDoc = await db.collection("fuel_efs").doc("district_heat_and_steam_kwh").get();
        const districtEF = districtEfDoc.exists ? districtEfDoc.data().WTW_kgCO2e : 0.08;
        const districtDaily = districtKwh / DAYS_PER_MONTH / householdSize * districtEF;
        homeFuelsDaily += districtDaily;
      }
    }
    breakdown.homeFuels = parseFloat(homeFuelsDaily.toFixed(3));

    // 3. TRANSPORT
    let transportDaily = 0;
    const primaryMode = profileData.transport.primaryMode;
    const carFuelType = profileData.transport.carFuelType;
    const kmPerDay = profileData.transport.kmPerDay;
    const occupancy = profileData.transport.occupancy || 1;

    if (primaryMode === "car") {
      if (carFuelType === "ev") {
        const evDocId = `${countryDocId}_car_battery_ev`;
        const evEfDoc = await db.collection("transport_car_efs").doc(evDocId).get();
        const evEF = evEfDoc.exists ? evEfDoc.data().EF_kgCO2e_per_unit : 0.05;
        transportDaily = (kmPerDay * evEF) / occupancy;
      } else if (carFuelType === "hybrid") {
        const mileage = profileData.transport.mileageBracket || "16_25";
        const mileageDocId = `petrol_${mileage}`;
        const carEfDoc = await db.collection("car_mileage_efs").doc(mileageDocId).get();
        const carEF = carEfDoc.exists ? carEfDoc.data().WTW_kgCO2e_per_vehicle_km : 0.15;
        transportDaily = (kmPerDay * carEF * 0.7) / occupancy;
      } else if (["petrol", "diesel", "lpg"].includes(carFuelType)) {
        const mileage = profileData.transport.mileageBracket || "10_15";
        const mileageDocId = `${carFuelType}_${mileage}`;
        const carEfDoc = await db.collection("car_mileage_efs").doc(mileageDocId).get();
        const carEF = carEfDoc.exists ? carEfDoc.data().WTW_kgCO2e_per_vehicle_km : 0.2;
        transportDaily = (kmPerDay * carEF) / occupancy;
      }
    } else if (primaryMode === "bus") {
      transportDaily = kmPerDay * 0.089;
    } else if (primaryMode === "metro_train") {
      transportDaily = kmPerDay * 0.041;
    } else if (primaryMode === "two_wheeler") {
      transportDaily = kmPerDay * 0.08;
    }
    breakdown.transport = parseFloat(transportDaily.toFixed(3));

    // 4. FLIGHTS
    let flightsAnnual = 0;
    const flightsPerYear = profileData.flights.flightsPerYear || {};
    for (const [key, value] of Object.entries(flightsPerYear)) {
      if (typeof value === "object" && value !== null) {
        const haul = key;
        for (const [cabinClass, count] of Object.entries(value)) {
          if (count > 0) {
            const flightDocId = `${haul}_${cabinClass.toLowerCase().replace(/\s+/g, "_")}`;
            const flightEfDoc = await db.collection("flight_efs").doc(flightDocId).get();
            const flightEF = flightEfDoc.exists ? flightEfDoc.data().EF_kgCO2e_per_avg_flight : 500;
            flightsAnnual += count * flightEF;
          }
        }
      } else if (typeof value === "number" && value > 0) {
        const flightDocId = key.toLowerCase();
        const flightEfDoc = await db.collection("flight_efs").doc(flightDocId).get();
        const flightEF = flightEfDoc.exists ? flightEfDoc.data().EF_kgCO2e_per_avg_flight : 500;
        flightsAnnual += value * flightEF;
      }
    }
    breakdown.flights = parseFloat((flightsAnnual / 365).toFixed(3));

    // 5. FOOD
    const dietCategory = profileData.diet.category || "vegetarian";
    const foodEfDoc = await db.collection("food_efs").doc(dietCategory).get();
    const foodDaily = foodEfDoc.exists ? foodEfDoc.data().EF_kgCO2e_per_day : 3.5;
    breakdown.food = parseFloat(foodDaily.toFixed(3));
    const foodPerMeal = foodDaily / profileData.diet.mealsPerDay;

    // 6. LIFESTYLE
    let lifestyleDaily = 0;

    // Devices
    const deviceEFs = { smartphone: 55, laptop: 198, tv: 1502 };
    const devices = profileData.lifestyle.devices;
    const smartphoneDaily = (devices.smartphone.count * deviceEFs.smartphone) / (devices.smartphone.replaceYears * 365);
    const laptopDaily = (devices.laptop.count * deviceEFs.laptop) / (devices.laptop.replaceYears * 365);
    const tvDaily = (devices.tv.count * deviceEFs.tv) / (devices.tv.replaceYears * 365);
    lifestyleDaily += smartphoneDaily + laptopDaily + tvDaily;

    // Hotels
    if (profileData.lifestyle.hotel.nightsPerYear > 0) {
      const hotelEfDoc = await db.collection("hotel_efs").doc(countryDocId).get();
      const hotelEF = hotelEfDoc.exists ? hotelEfDoc.data().kgCO2e_per_room_night : 25;
      const hotelDaily = (profileData.lifestyle.hotel.nightsPerYear * hotelEF) /
                         (365 * profileData.lifestyle.hotel.roomOccupancy);
      lifestyleDaily += hotelDaily;
    }

    // Water
    const waterEF = 0.1913 + 0.17088;
    const waterM3PerMonth = profileData.lifestyle.water.usageM3Month;
    const waterDaily = (waterM3PerMonth / DAYS_PER_MONTH / householdSize) * waterEF;
    lifestyleDaily += waterDaily;

    // Clothing
    const clothingEFs = { tshirts: 7.5, jeans: 21.042, shoes: 14.0 };
    const clothing = profileData.lifestyle.clothing;
    const getYearlyCount = (item) => {
      const count = item?.count ?? item ?? 0;
      const period = item?.period || 'yearly';
      return period === 'monthly' ? count * 12 : count;
    };
    const tshirtsYearly = getYearlyCount(clothing.tshirts);
    const jeansYearly = getYearlyCount(clothing.jeans);
    const shoesYearly = getYearlyCount(clothing.shoes);
    const clothingDaily = (tshirtsYearly * clothingEFs.tshirts + jeansYearly * clothingEFs.jeans + shoesYearly * clothingEFs.shoes) / 365;
    lifestyleDaily += clothingDaily;

    breakdown.lifestyle = parseFloat(lifestyleDaily.toFixed(3));

    // TOTAL
    const total = Object.values(breakdown).reduce((sum, val) => sum + val, 0);

    const carbonData = {
      totalCarbonFootprint: parseFloat(total.toFixed(2)),
      breakdown,
      foodPerMeal: parseFloat(foodPerMeal.toFixed(3)),
      unit: "kg CO2e per day",
      category: calculateCarbonCategory(total),
      isGuestCalculation: true,
    };

    return res.status(200).json({
      message: "Carbon footprint calculated successfully (guest mode)",
      carbonData,
      recommendations: generateRecommendations(profileData, total),
    });
  } catch (error) {
    console.error("calculateCarbonOnly error:", error);
    return res.status(500).json({
      error: "Failed to calculate carbon footprint",
      details: error.message,
    });
  }
};

/**
 * Migrate guest survey data to authenticated user account.
 * Called after guest creates an account.
 */
export const migrateGuestData = async (req, res) => {
  try {
    const uid = req.user.uid;
    const guestData = req.body;

    if (typeof guestData !== "object" || Array.isArray(guestData)) {
      return res.status(400).json({ error: "Invalid guest data format" });
    }

    // Use the same submission logic as submitOnboarding
    // This ensures the data is saved in the exact same format
    const db = admin.firestore();
    const DAYS_PER_MONTH = 30.4;

    let userCountry = guestData.country;
    if (!userCountry) {
      const userDoc = await db.doc(`users/${uid}`).get();
      if (userDoc.exists) {
        userCountry = userDoc.data().country;
      }
    }
    userCountry = userCountry || "United Kingdom";

    // Build profile data
    const profileData = {
      profile: {
        householdSize: parseInt(guestData.householdSize) || 1,
        country: userCountry,
      },
      electricity: {
        kwhMonth: parseFloat(guestData.electricityKwhMonth) || 0,
      },
      homeFuels: {
        enabled: guestData.homeFuelsEnabled === "yes_fuels",
        selectedFuels: guestData.selectedFuels || [],
        gas: {
          value: parseFloat(guestData.gasUsage?.value) || 0,
          unit: guestData.gasUsage?.unit || "kwh",
        },
        lpg: {
          value: parseFloat(guestData.lpgUsage?.value) || 0,
          unit: guestData.lpgUsage?.unit || "litres",
        },
        heatingOil: {
          value: parseFloat(guestData.heatingOilUsage?.value) || 0,
          unit: guestData.heatingOilUsage?.unit || "litres",
        },
        coalKwhMonth: parseFloat(guestData.coalKwhMonth) || 0,
        wood: {
          value: parseFloat(guestData.woodUsage?.value) || 0,
          unit: guestData.woodUsage?.unit || "kg",
          type: guestData.woodType || "logs",
        },
        districtHeatKwhMonth: parseFloat(guestData.districtHeatKwhMonth) || 0,
      },
      transport: {
        primaryMode: guestData.primaryMode,
        carFuelType: guestData.carFuelType,
        distanceRange: guestData.distanceRange,
        kmPerDay: guestData.kmPerDay
          ? parseFloat(guestData.kmPerDay)
          : getKmFromDistanceRange(guestData.distanceRange, guestData.exactKmPerDay),
        occupancy: parseInt(guestData.occupancy) || 1,
        mileageBracket: guestData.mileageBracket,
      },
      flights: {
        flightsPerYear: guestData.flightsPerYear || {},
      },
      diet: {
        category: guestData.dietCategory,
        mealsPerDay: parseInt(guestData.mealsPerDay) || 3,
      },
      lifestyle: {
        devices: {
          smartphone: {
            count: parseInt(guestData.devices?.smartphone?.count) || 1,
            replaceYears: parseInt(guestData.devices?.smartphone?.replaceYears) || 3,
          },
          laptop: {
            count: parseInt(guestData.devices?.laptop?.count) || 1,
            replaceYears: parseInt(guestData.devices?.laptop?.replaceYears) || 4,
          },
          tv: {
            count: parseInt(guestData.devices?.tv?.count) || 0,
            replaceYears: parseInt(guestData.devices?.tv?.replaceYears) || 8,
          },
        },
        hotel: {
          nightsPerYear: parseInt(guestData.hotelNightsPerYear) || 0,
          roomOccupancy: parseInt(guestData.hotelRoomOccupancy) || 1,
        },
        water: (() => {
          const value = parseFloat(guestData.waterUsage?.value) || 0;
          const unit = guestData.waterUsage?.unit || "m3";
          let m3PerMonth = value;
          if (unit === "litres") {
            m3PerMonth = value / 1000;
          } else if (unit === "gallons") {
            m3PerMonth = value * 0.00454609;
          }
          return {
            usageValue: value,
            usageUnit: unit,
            usageM3Month: m3PerMonth,
          };
        })(),
        clothing: {
          tshirts: {
            count: parseFloat(guestData.clothing?.tshirts?.count ?? guestData.clothing?.tshirts) || 0,
            period: guestData.clothing?.tshirts?.period || 'yearly',
          },
          jeans: {
            count: parseFloat(guestData.clothing?.jeans?.count ?? guestData.clothing?.jeans) || 0,
            period: guestData.clothing?.jeans?.period || 'yearly',
          },
          shoes: {
            count: parseFloat(guestData.clothing?.shoes?.count ?? guestData.clothing?.shoes) || 0,
            period: guestData.clothing?.shoes?.period || 'yearly',
          },
        },
      },
    };

    // Sanitize for Firestore
    const sanitizeForFirestore = (obj) => {
      const clean = {};
      for (const [k, v] of Object.entries(obj)) {
        if (v !== undefined && v !== null) {
          if (Array.isArray(v)) {
            clean[k] = v;
          } else if (typeof v === "object") {
            clean[k] = sanitizeForFirestore(v);
          } else {
            clean[k] = v;
          }
        }
      }
      return clean;
    };

    const sanitizedProfile = sanitizeForFirestore(profileData);

    // Save onboarding profile
    const onboardingRef = db.doc(`users/${uid}/onboardingProfile/data`);
    await onboardingRef.set({
      ...sanitizedProfile,
      completedAt: FieldValue.serverTimestamp(),
      version: "4.0",
      migratedFromGuest: true,
    });

    // Calculate carbon footprint (reuse calculation logic)
    const breakdown = {};
    const householdSize = profileData.profile.householdSize;
    const country = profileData.profile.country;
    const countryDocId = country.toLowerCase().replace(/\s+/g, "_");

    // ELECTRICITY
    const electricityEfDoc = await db.collection("electricity_efs").doc(countryDocId).get();
    const gridEF = electricityEfDoc.exists ? electricityEfDoc.data().SUM : 0.4;
    breakdown.electricity = parseFloat(((profileData.electricity.kwhMonth / DAYS_PER_MONTH / householdSize) * gridEF).toFixed(3));

    // HOME FUELS
    let homeFuelsDaily = 0;
    if (profileData.homeFuels.enabled) {
      const selectedFuels = profileData.homeFuels.selectedFuels;
      if (selectedFuels.includes("natural_gas") && profileData.homeFuels.gas.value > 0) {
        const gasEfDoc = await db.collection("fuel_efs").doc("natural_gas_kwh_net_cv").get();
        const gasEF = gasEfDoc.exists ? gasEfDoc.data().WTW_kgCO2e : 0.184;
        homeFuelsDaily += (profileData.homeFuels.gas.value / DAYS_PER_MONTH / householdSize) * gasEF;
      }
      // Add other fuels as needed (simplified for migration)
    }
    breakdown.homeFuels = parseFloat(homeFuelsDaily.toFixed(3));

    // TRANSPORT
    let transportDaily = 0;
    const kmPerDay = profileData.transport.kmPerDay;
    const occupancy = profileData.transport.occupancy || 1;
    if (profileData.transport.primaryMode === "car") {
      const carEF = 0.2;
      transportDaily = (kmPerDay * carEF) / occupancy;
    } else if (profileData.transport.primaryMode === "bus") {
      transportDaily = kmPerDay * 0.089;
    } else if (profileData.transport.primaryMode === "metro_train") {
      transportDaily = kmPerDay * 0.041;
    } else if (profileData.transport.primaryMode === "two_wheeler") {
      transportDaily = kmPerDay * 0.08;
    }
    breakdown.transport = parseFloat(transportDaily.toFixed(3));

    // FLIGHTS
    let flightsAnnual = 0;
    for (const [key, value] of Object.entries(profileData.flights.flightsPerYear || {})) {
      if (typeof value === "object") {
        for (const [, count] of Object.entries(value)) {
          if (count > 0) flightsAnnual += count * 500;
        }
      } else if (typeof value === "number" && value > 0) {
        flightsAnnual += value * 500;
      }
    }
    breakdown.flights = parseFloat((flightsAnnual / 365).toFixed(3));

    // FOOD
    const foodEfDoc = await db.collection("food_efs").doc(profileData.diet.category || "vegetarian").get();
    const foodDaily = foodEfDoc.exists ? foodEfDoc.data().EF_kgCO2e_per_day : 3.5;
    breakdown.food = parseFloat(foodDaily.toFixed(3));
    const foodPerMeal = foodDaily / profileData.diet.mealsPerDay;

    // LIFESTYLE
    let lifestyleDaily = 0;
    const deviceEFs = { smartphone: 55, laptop: 198, tv: 1502 };
    const devices = profileData.lifestyle.devices;
    lifestyleDaily += (devices.smartphone.count * deviceEFs.smartphone) / (devices.smartphone.replaceYears * 365);
    lifestyleDaily += (devices.laptop.count * deviceEFs.laptop) / (devices.laptop.replaceYears * 365);
    lifestyleDaily += (devices.tv.count * deviceEFs.tv) / (devices.tv.replaceYears * 365);
    const waterEF = 0.36218;
    lifestyleDaily += (profileData.lifestyle.water.usageM3Month / DAYS_PER_MONTH / householdSize) * waterEF;
    breakdown.lifestyle = parseFloat(lifestyleDaily.toFixed(3));

    // TOTAL
    const total = Object.values(breakdown).reduce((sum, val) => sum + val, 0);

    const carbonData = {
      totalCarbonFootprint: parseFloat(total.toFixed(2)),
      breakdown,
      foodPerMeal: parseFloat(foodPerMeal.toFixed(3)),
      unit: "kg CO2e per day",
      category: calculateCarbonCategory(total),
      calculatedAt: FieldValue.serverTimestamp(),
    };

    // Save carbon profile
    const carbonRef = db.doc(`users/${uid}/carbonProfile/baseline`);
    await carbonRef.set(carbonData);

    // Gamification (award onboarding bonus)
    const gamificationRef = db.doc(`users/${uid}/gamification/data`);
    const gamificationDoc = await gamificationRef.get();

    if (!gamificationDoc.exists) {
      await gamificationRef.set({
        ecoPoints: 50,
        onboardingBonus: 50,
        level: 1,
        totalChallengesCompleted: 0,
        createdAt: FieldValue.serverTimestamp(),
        lastUpdated: FieldValue.serverTimestamp(),
      });
    } else {
      const existing = gamificationDoc.data();
      if (!existing.onboardingBonus) {
        await gamificationRef.update({
          ecoPoints: FieldValue.increment(50),
          onboardingBonus: 50,
          lastUpdated: FieldValue.serverTimestamp(),
        });
      }
    }

    return res.status(200).json({
      message: "Guest data migrated successfully!",
      carbonData,
      gamificationBonus: 50,
      recommendations: generateRecommendations(profileData, total),
    });
  } catch (error) {
    console.error("migrateGuestData error:", error);
    return res.status(500).json({
      error: "Failed to migrate guest data",
      details: error.message,
    });
  }
};
