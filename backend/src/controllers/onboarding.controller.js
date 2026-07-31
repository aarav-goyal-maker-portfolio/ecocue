import { admin } from "../config/firebase.js";
import { generateRecommendations } from "../utils/carbonLogic.js";
import { todayFor, diffDays, addDays } from "../utils/day.js";
import {
  computeBaseline,
  buildCountryComparison,
  buildVerdict,
} from "../services/carbon/baseline.js";
import {
  buildProfileFromSurvey,
  sanitizeForFirestore,
} from "../services/carbon/sanitize.js";
import { getEf } from "../services/carbon/efLookup.js";
import { awardPoints } from "../services/points.service.js";
import { countFailure } from "../utils/metrics.js";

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

// ---------------------------------------------------------------------------
// Methodology v2 (Phase 3): one carbon engine — services/carbon/ — replaces
// the three duplicated ~350-line calculation bodies that used to live in
// submitOnboarding / calculateCarbonOnly / migrateGuestData.
// ---------------------------------------------------------------------------

/**
 * Shared core for authenticated onboarding submission and guest migration:
 * resolve country, build the canonical profile, compute the v2 baseline,
 * persist profile + baseline, and award the one-time onboarding bonus
 * through the points ledger.
 */
const saveOnboardingAndBaseline = async (uid, rawData, extraProfileFields = {}) => {
  const db = admin.firestore();

  let userCountry = rawData.country;
  if (!userCountry) {
    const userDoc = await db.doc(`users/${uid}`).get();
    if (userDoc.exists) userCountry = userDoc.data().country;
  }
  userCountry = userCountry || "United Kingdom";

  const profileData = buildProfileFromSurvey(rawData, userCountry);

  await db.doc(`users/${uid}/onboardingProfile/data`).set({
    ...sanitizeForFirestore(profileData),
    completedAt: FieldValue.serverTimestamp(),
    version: "4.0",
    // Survey shortening (Phase 5): true when the user finished the quick
    // core and deferred the detail questions — drives the app's
    // "Complete your profile" card. Cleared by a full submission.
    quickComplete: rawData.quickComplete === true,
    ...extraProfileFields,
  });

  const baseline = await computeBaseline(profileData, getEf);
  const countryComparison = await buildCountryComparison(userCountry, getEf);

  const carbonData = {
    ...baseline,
    ...(countryComparison ? { countryComparison } : {}),
    verdict: buildVerdict(baseline.annualEstimate.totalTonnes),
    calculatedAt: FieldValue.serverTimestamp(),
  };
  await db.doc(`users/${uid}/carbonProfile/baseline`).set(carbonData);

  // One-time +50, now through the points ledger (idempotent by key). Users
  // from before the ledger carry an onboardingBonus flag instead of a ledger
  // entry — the guard keeps a resubmission from minting a second bonus.
  try {
    const gamDoc = await db.doc(`users/${uid}/gamification/data`).get();
    if (!gamDoc.exists || !gamDoc.data().onboardingBonus) {
      await awardPoints(
        uid,
        { key: "onboarding_bonus", points: 50, reason: "Onboarding complete" },
        { onboardingBonus: 50 }
      );
    }
  } catch (bonusErr) {
    countFailure("onboarding_bonus_award", bonusErr);
  }

  return { profileData, carbonData };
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

    const { profileData, carbonData } = await saveOnboardingAndBaseline(
      uid,
      onboardingData
    );

    return res.status(200).json({
      message: "EcoCue onboarding completed successfully!",
      carbonData,
      gamificationBonus: 50,
      recommendations: generateRecommendations(
        profileData,
        carbonData.totalCarbonFootprint
      ),
    });
  } catch (error) {
    console.error("submitOnboarding error:", error);
    return res.status(500).json({
      error: "Failed to save onboarding data.",
      details: error.message,
    });
  }
};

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

/**
 * Update the monthly electricity prior (U9: "Scan bill" in the daily loop).
 * The daily-log electricity model anchors its non-discretionary floor on
 * this number, so a fresh bill makes every subsequent day more accurate.
 * Recomputes and persists the baseline with the new figure.
 */
export const updateElectricityPrior = async (req, res) => {
  try {
    const uid = req.user.uid;
    const kwhMonth = parseFloat(req.body?.kwhMonth);
    if (!Number.isFinite(kwhMonth) || kwhMonth < 0 || kwhMonth > 100000) {
      return res
        .status(400)
        .json({ error: "kwhMonth must be a number between 0 and 100000" });
    }

    const db = admin.firestore();
    const profileRef = db.doc(`users/${uid}/onboardingProfile/data`);
    const profileDoc = await profileRef.get();
    if (!profileDoc.exists || !profileDoc.data()?.profile) {
      return res.status(404).json({
        error: "Onboarding profile not found",
        message: "Complete the survey before updating your electricity usage",
      });
    }

    await profileRef.set(
      {
        electricity: { kwhMonth },
        electricityPriorUpdatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    const profile = {
      ...profileDoc.data(),
      electricity: { ...(profileDoc.data().electricity || {}), kwhMonth },
    };
    const baseline = await computeBaseline(profile, getEf);
    const countryComparison = await buildCountryComparison(
      profile.profile.country,
      getEf
    );
    const carbonData = {
      ...baseline,
      ...(countryComparison ? { countryComparison } : {}),
      verdict: buildVerdict(baseline.annualEstimate.totalTonnes),
      calculatedAt: FieldValue.serverTimestamp(),
    };
    await db.doc(`users/${uid}/carbonProfile/baseline`).set(carbonData);

    return res.status(200).json({
      message: "Electricity usage updated",
      kwhMonth,
      carbonData,
    });
  } catch (error) {
    console.error("updateElectricityPrior error:", error);
    return res.status(500).json({ error: "Failed to update electricity usage" });
  }
};

// Lazily upgrade a stored baseline to methodology v2 on first read after
// deploy: recompute from the saved onboarding profile, write once (the
// stored methodologyVersion: 2 stops repeats), serve the fresh numbers.
// Any failure serves the stored doc unchanged.
const ensureBaselineV2 = async (uid, carbonDoc) => {
  const stored = carbonDoc.data();
  if (stored.methodologyVersion === 2) return stored;
  try {
    const db = admin.firestore();
    const onboardingDoc = await db
      .doc(`users/${uid}/onboardingProfile/data`)
      .get();
    if (!onboardingDoc.exists) return stored;
    const profile = onboardingDoc.data();
    if (!profile?.profile) return stored; // pre-4.0 shape — leave untouched

    const baseline = await computeBaseline(profile, getEf);
    const countryComparison = await buildCountryComparison(
      profile.profile.country,
      getEf
    );
    const updated = {
      ...baseline,
      ...(countryComparison ? { countryComparison } : {}),
      verdict: buildVerdict(baseline.annualEstimate.totalTonnes),
      calculatedAt: stored.calculatedAt || new Date(),
      recomputedAt: new Date(),
    };
    await db.doc(`users/${uid}/carbonProfile/baseline`).set(updated);
    return updated;
  } catch (err) {
    countFailure("baseline_v2_recompute", err);
    return stored;
  }
};

// Get current user's baseline carbon profile
export const getCarbonProfile = async (req, res) => {
  try {
    const { uid } = req.user;
    const db = admin.firestore();

    const carbonDoc = await db.doc(`users/${uid}/carbonProfile/baseline`).get();

    if (!carbonDoc.exists) {
      return res.status(404).json({
        error: "Carbon profile not found",
        message: "User has not completed onboarding survey",
      });
    }

    const carbonData = await ensureBaselineV2(uid, carbonDoc);

    return res.status(200).json({
      totalCarbonFootprint: carbonData.totalCarbonFootprint || 0,
      breakdown: carbonData.breakdown || {},
      unit: carbonData.unit || "kg CO2e per day",
      category: carbonData.category || "Unknown",
      calculatedAt: carbonData.calculatedAt || null,
      ...(carbonData.methodologyVersion === 2
        ? {
            methodologyVersion: 2,
            comparableDaily: carbonData.comparableDaily,
            annualEstimate: carbonData.annualEstimate,
            verdict: carbonData.verdict,
            ...(carbonData.countryComparison
              ? { countryComparison: carbonData.countryComparison }
              : {}),
          }
        : {}),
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

    // Methodology v2: recompute-on-read (write-once) for pre-v2 baselines.
    const baselineData = carbonDoc.exists
      ? await ensureBaselineV2(uid, carbonDoc)
      : null;

    // Get current gamification data
    let gamificationData = gamificationDoc.exists
      ? gamificationDoc.data()
      : {
          ecoPoints: 0,
          level: 1,
          badges: [],
          totalChallengesCompleted: 0,
        };

    // Streak display is READ-ONLY here (Design A): submit and the hourly
    // sweep own all streak writes. If the stored streak is stale on the
    // user's local calendar, show 0 — the sweep will persist the reset (and
    // its transparency event) on its own schedule.
    if (
      gamificationData.dailyLogStreak > 0 &&
      gamificationData.lastDailyLogDate
    ) {
      const userTzToday = todayFor(userDoc.exists ? userDoc.data() : {});
      const daysSinceLastLog = diffDays(
        gamificationData.lastDailyLogDate,
        userTzToday
      );

      if (daysSinceLastLog > 1) {
        gamificationData.dailyLogStreak = 0;
        gamificationData.streakStartDate = null;
      } else if (!gamificationData.streakStartDate) {
        gamificationData.streakStartDate = addDays(
          gamificationData.lastDailyLogDate,
          -(gamificationData.dailyLogStreak - 1)
        );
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
      baselineCarbonFootprint: baselineData,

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
        // Streak is valid if: no streak (0) OR last log was today/yesterday
        // on the user's local calendar (the display already zeroed stale ones)
        isValid:
          gamificationData.dailyLogStreak === 0 ||
          Boolean(gamificationData.lastDailyLogDate),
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
 * For guest users who haven't signed up yet. Same engine as the
 * authenticated path, so the number a guest sees is the number they keep
 * after signing up.
 */
export const calculateCarbonOnly = async (req, res) => {
  try {
    const onboardingData = req.body;

    if (typeof onboardingData !== "object" || Array.isArray(onboardingData)) {
      return res.status(400).json({ error: "Invalid onboarding data format" });
    }

    const userCountry = onboardingData.country || "United Kingdom";
    const profileData = buildProfileFromSurvey(onboardingData, userCountry);

    const baseline = await computeBaseline(profileData, getEf);
    const countryComparison = await buildCountryComparison(userCountry, getEf);

    const carbonData = {
      ...baseline,
      ...(countryComparison ? { countryComparison } : {}),
      verdict: buildVerdict(baseline.annualEstimate.totalTonnes),
      isGuestCalculation: true,
    };

    return res.status(200).json({
      message: "Carbon footprint calculated successfully (guest mode)",
      carbonData,
      recommendations: generateRecommendations(
        profileData,
        carbonData.totalCarbonFootprint
      ),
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
 * Runs the exact submitOnboarding pipeline (the old inline copy here had
 * degraded physics — flat 500 kg per flight, one car factor for every fuel
 * type, most home fuels and all hotels/clothing ignored — so migrated
 * guests were saved a different baseline than the one they had been shown).
 */
export const migrateGuestData = async (req, res) => {
  try {
    const uid = req.user.uid;
    const guestData = req.body;

    if (typeof guestData !== "object" || Array.isArray(guestData)) {
      return res.status(400).json({ error: "Invalid guest data format" });
    }

    const { profileData, carbonData } = await saveOnboardingAndBaseline(
      uid,
      guestData,
      { migratedFromGuest: true }
    );

    return res.status(200).json({
      message: "Guest data migrated successfully!",
      carbonData,
      gamificationBonus: 50,
      recommendations: generateRecommendations(
        profileData,
        carbonData.totalCarbonFootprint
      ),
    });
  } catch (error) {
    console.error("migrateGuestData error:", error);
    return res.status(500).json({
      error: "Failed to migrate guest data",
      details: error.message,
    });
  }
};
