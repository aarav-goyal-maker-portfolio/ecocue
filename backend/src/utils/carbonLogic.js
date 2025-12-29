// Carbon Footprint Utility Functions
// Based on EcoCue Onboarding Survey Spec v4.0

/**
 * Categorize total carbon footprint into Low / Moderate / High / Very High
 * @param {number} total - daily carbon footprint (kg CO2e/day)
 * @returns {string} category
 */
export const calculateCarbonCategory = (total) => {
  if (total < 5) return "Low"; // Minimal footprint
  if (total >= 5 && total < 15) return "Moderate"; // Typical average user
  if (total >= 15 && total < 25) return "High"; // Heavy lifestyle
  return "Very High"; // Frequent flights, high meat consumption, etc.
};

/**
 * Generate personalized recommendations based on onboarding answers
 * and emission breakdown.
 * @param {object} profileData - user onboarding data (new structure)
 * @param {number} totalCarbon - total daily CO2e footprint
 * @returns {string[]} actionable tips
 */
export const generateRecommendations = (profileData, totalCarbon) => {
  const recs = [];

  // Electricity recommendations
  if (profileData.electricity?.kwhMonth > 500) {
    recs.push(
      "Your electricity usage is high. Consider switching off unused appliances and using energy-efficient lighting."
    );
  }

  // Home fuels recommendations
  if (profileData.homeFuels?.enabled) {
    const selectedFuels = profileData.homeFuels.selectedFuels || [];
    if (selectedFuels.includes("coal")) {
      recs.push(
        "Consider switching from coal to cleaner fuels like natural gas or heat pumps to significantly reduce emissions."
      );
    }
    if (selectedFuels.includes("heating_oil")) {
      recs.push(
        "Heating oil has high emissions. Consider upgrading to a heat pump or district heating if available."
      );
    }
    if (
      selectedFuels.includes("natural_gas") &&
      profileData.homeFuels.gasKwhMonth > 300
    ) {
      recs.push(
        "High gas usage detected. Improving home insulation can significantly reduce heating needs."
      );
    }
  }

  // Transport recommendations
  const carModes = ["car_petrol", "car_diesel", "car_lpg"];
  if (carModes.includes(profileData.transport?.primaryMode)) {
    recs.push(
      "Try carpooling or using public transport 2-3 times a week to reduce transport emissions."
    );
    if (profileData.transport?.occupancy === 1) {
      recs.push(
        "Driving alone doubles your per-person emissions. Consider carpooling when possible."
      );
    }
  }
  if (
    profileData.transport?.primaryMode === "car_ev" &&
    profileData.profile?.country
  ) {
    recs.push(
      "Great choice with an EV! Consider charging during off-peak hours or with renewable energy for even lower emissions."
    );
  }
  if (profileData.transport?.kmPerDay > 50) {
    recs.push(
      "Long daily commute detected. Consider working remotely or clustering errands to reduce travel."
    );
  }

  // Flight recommendations
  const flights = profileData.flights?.flightsPerYear || {};
  let totalFlights = 0;
  for (const [haul, classData] of Object.entries(flights)) {
    if (typeof classData === "object") {
      for (const count of Object.values(classData)) {
        totalFlights += count || 0;
      }
    }
  }
  if (totalFlights > 4) {
    recs.push(
      "Frequent flyer detected! Each long-haul flight can add over 1 tonne of CO2. Consider train alternatives where possible."
    );
  } else if (totalFlights > 0) {
    recs.push(
      "When flying, choose economy class and direct flights to minimize your aviation footprint."
    );
  }

  // Diet recommendations
  if (profileData.diet?.category === "high_meat") {
    recs.push(
      "Reducing beef and lamb consumption can cut diet emissions by up to 30%. Try plant-based meals 2-3 times a week."
    );
  } else if (profileData.diet?.category === "low_meat") {
    recs.push(
      "Good job reducing meat! Further reducing beef specifically has the biggest impact."
    );
  } else if (
    profileData.diet?.category === "vegetarian" ||
    profileData.diet?.category === "vegan"
  ) {
    recs.push(
      "Great dietary choices! Focus on reducing food waste and choosing local, seasonal produce."
    );
  }

  // Household size recommendation
  if (profileData.profile?.householdSize === 1) {
    recs.push(
      "Living alone increases per-person emissions. Consider sharing resources or accommodation when possible."
    );
  }

  // General fallback
  if (recs.length === 0) {
    recs.push(
      "You're already doing well! Keep tracking your daily activities to maintain low emissions."
    );
  }

  return recs.slice(0, 5); // Return top 5 recommendations
};

/**
 * Calculate walking carbon avoided (steps to avoided car emissions)
 * @param {number} steps - number of steps walked
 * @returns {number} avoided carbon in kg CO2e
 */
export const calculateWalkingAvoidedCarbon = (steps) => {
  const stepLengthMeters = 0.762;
  const distanceKm = (steps * stepLengthMeters) / 1000;
  const avoidedCarbon = distanceKm * 0.21; // Average car emission per km
  return parseFloat(avoidedCarbon.toFixed(2));
};

/**
 * Calculate daily carbon from daily log data
 * This is used for the daily logging feature
 * @param {object} dailyLogData - daily log answers
 * @param {object} baseline - user's baseline profile
 * @returns {object} calculated carbon breakdown
 */
export const calculateCarbonFootprintFromDailyLog = (dailyLogData, baseline) => {
  let transportCF = 0;
  let dietCF = 0;
  let electricityCF = 0;

  // Transport daily override
  if (dailyLogData.transport) {
    const { totalDistanceTraveled, primaryTransportMode } = dailyLogData.transport;

    const transportFactors = {
      car_petrol: 0.2,
      car_diesel: 0.25,
      car_lpg: 0.18,
      car_ev: 0.05,
      two_wheeler: 0.08,
      bus: 0.089,
      metro_train: 0.041,
      bicycle: 0,
      walking: 0,
      work_from_home: 0,
    };

    const factor = transportFactors[primaryTransportMode] || 0.15;
    transportCF = (totalDistanceTraveled || 0) * factor;
  }

  // Diet daily override
  if (dailyLogData.diet) {
    const { totalMealsToday, mealsWithMeat, ateOutsideOrOrdered } = dailyLogData.diet;
    const baselinePerMeal = baseline?.foodPerMeal || 1.2;

    // Calculate based on actual meals
    const meatCF = (mealsWithMeat || 0) * 2.5; // Higher for meat meals
    const vegCF = ((totalMealsToday || 0) - (mealsWithMeat || 0)) * baselinePerMeal;
    dietCF = meatCF + vegCF;

    // Add delivery overhead if ordered
    if (ateOutsideOrOrdered) {
      dietCF *= 1.2; // 20% overhead for delivery/restaurant
    }
  }

  // Electricity daily override
  if (dailyLogData.electricity) {
    const { acUsageHours, highPowerAppliances } = dailyLogData.electricity;

    // AC usage
    const acHourMap = {
      none: 0,
      less_than_2: 1,
      "2_to_4": 3,
      "4_to_6": 5,
      more_than_6: 7,
    };
    const hours = acHourMap[acUsageHours] || 0;
    electricityCF += hours * 1.5 * 0.5; // ~1.5 kWh/hour * grid factor

    // High power appliances
    const applianceFactors = {
      geyser: 2.0,
      washing_machine: 0.5,
      dryer: 2.0,
      oven: 1.0,
      dishwasher: 0.8,
    };
    if (highPowerAppliances && Array.isArray(highPowerAppliances)) {
      highPowerAppliances.forEach((appliance) => {
        electricityCF += applianceFactors[appliance] || 0.5;
      });
    }
  }

  const total = parseFloat(
    (transportCF + dietCF + electricityCF).toFixed(2)
  );

  return {
    total,
    breakdown: {
      transport: parseFloat(transportCF.toFixed(2)),
      diet: parseFloat(dietCF.toFixed(2)),
      electricity: parseFloat(electricityCF.toFixed(2)),
    },
  };
};

/**
 * Constants for carbon calculations
 */
export const CARBON_CONSTANTS = {
  DAYS_PER_MONTH: 30.4,
  DAYS_PER_YEAR: 365,

  // Default emission factors (fallbacks)
  DEFAULT_GRID_EF: 0.4, // kg CO2e per kWh
  DEFAULT_CAR_EF: 0.2, // kg CO2e per km
  DEFAULT_FOOD_EF: 3.5, // kg CO2e per day

  // Transport emission factors (per km)
  TRANSPORT_EFS: {
    bus: 0.089,
    metro_train: 0.041,
    two_wheeler: 0.08,
    bicycle: 0,
    walking: 0,
    work_from_home: 0,
  },
};
