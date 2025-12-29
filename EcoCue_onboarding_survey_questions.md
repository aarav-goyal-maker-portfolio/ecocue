# EcoCue Onboarding Survey (Baseline) — Questions + Factor Mapping + Formulas

This onboarding survey is designed to compute an **average daily personal footprint** in **kg CO₂e/day**.

**Baseline total (kg CO₂e/day)** is the sum of:

- Home electricity
- Home fuels (gas/LPG/heating oil/coal/wood/district heat) — if applicable
- Daily transport (commute / typical travel)
- Food (diet-based)
- Flights (annual flights amortized to per-day)

---

## Notation used in formulas

- `grid_EF` = `Electricity_EFs_by_country.SUM` (kg CO₂e per kWh), looked up by `Country`
- `days_per_month` = 30.4 (or you can use 365/12)
- All **home energy** is converted to a **per-person** value using `household_size`

---

## Section A — Profile (Required)

### S1. Household size

**Question:** How many people live in your household (including you)?  
**Store:** `household_size` (people)

**Excel needed:** none

---

## Section B — Home electricity (Required)

### S3. Average household electricity use per month

**Question:** What is your average household electricity consumption per month?  
**Store:** `electricity_kwh_month` (kWh/month)

**Excel needed:**

- Sheet: `Electricity_EFs_by_country`
- Column: `SUM`
- Lookup: `Country == country`

**Formula (kg CO₂e/day, per person):**

```
electricity_kg_per_day =
  (electricity_kwh_month / days_per_month / household_size) * grid_EF
```

---

## Section C — Home fuels (Optional but important for accuracy)

> Ask this if the user uses **non-electric fuels** for **space heating, water heating, or cooking**.

### S4. Home fuel usage toggle

**Question:** Do you use any non-electric fuels at home? (heating/cooking/water heating)  
**Inputs:** Electricity only / Natural gas / LPG / Heating oil / Coal / Wood/biomass / District heating  
**Store:** `home_fuels_enabled` + list of selected fuels

---

### S4a. Natural gas (if selected)

**Question:** What is your average natural gas use per month?  
**Store:** either:

- `gas_kwh_month` (kWh/month), OR
- `gas_m3_month` (m³/month)

**Excel needed:**

- Sheet: `Fuel_EFs_UK2025`
- Lookup:
  - If kWh: `Fuel == "Natural gas" AND Unit == "kWh (Net CV)"`
  - If m³: `Fuel == "Natural gas" AND Unit == "cubic metres"`
- Column: `WTW_kgCO2e` (kg CO₂e per unit)

**Formula (kg CO₂e/day, per person):**

```
gas_kg_per_day =
  (gas_amount_month / days_per_month / household_size) * EF_WTW
```

---

### S4b. LPG (if selected)

**Question:** What is your average LPG use per month?  
**Store:** `lpg_litres_month` (litres/month)

**Excel needed:**

- Sheet: `Fuel_EFs_UK2025`
- Lookup: `Fuel == "LPG" AND Unit == "litres"`
- Column: `WTW_kgCO2e`

**Formula:**

```
lpg_kg_per_day =
  (lpg_litres_month / days_per_month / household_size) * EF_WTW
```

---

### S4c. Heating oil (if selected)

**Question:** What is your average heating oil use per month?  
**Store:** `heating_oil_litres_month` (litres/month)

**Excel needed:**

- Sheet: `Fuel_EFs_UK2025`
- Lookup: `Fuel == "Burning oil" AND Unit == "litres"`
- Column: `WTW_kgCO2e`

**Formula:**

```
heating_oil_kg_per_day =
  (heating_oil_litres_month / days_per_month / household_size) * EF_WTW
```

---

### S4d. Coal (if selected)

**Question:** How much coal energy do you use per month?  
**Store:** `coal_kwh_month` (kWh/month)

**Excel needed:**

- Sheet: `Fuel_EFs_UK2025`
- Lookup: `Fuel == "Coal (domestic)" AND Unit == "kWh (Net CV)"`
- Column: `WTW_kgCO2e`

**Formula:**

```
coal_kg_per_day =
  (coal_kwh_month / days_per_month / household_size) * EF_WTW
```

---

### S4e. Wood/biomass (if selected)

**Question:** Roughly how much wood/biomass energy do you use per month?  
**Store:** `wood_kwh_month` (kWh/month) and `wood_type` (logs / chips / pellets)

**Excel needed:**

- Sheet: `Fuel_EFs_UK2025`
- Lookup: `Fuel == wood_type AND Unit == "kWh"`
- Column: `WTW_kgCO2e`

**Formula:**

```
wood_kg_per_day =
  (wood_kwh_month / days_per_month / household_size) * EF_WTW
```

---

### S4f. District heating (if selected)

**Question:** What is your average district heating use per month?  
**Store:** `district_heat_kwh_month` (kWh/month)

**Excel needed:**

- Sheet: `Fuel_EFs_UK2025`
- Lookup: `Fuel == "District heat and steam" AND Unit == "kWh"`
- Column: `WTW_kgCO2e`

**Formula:**

```
district_heat_kg_per_day =
  (district_heat_kwh_month / days_per_month / household_size) * EF_WTW
```

---

## Section E — Transport (Required)

### S6. Primary daily travel mode

**Question:** What is your main daily travel mode?  
**Store:** `primary_mode`

**Excel needed:** depends on mode:

- EV car → `Transport_Cars_and_Motorbikes` (country-specific EV factor)
- Petrol/diesel/LPG car → `Car_EFs_by_Mileage`
- Bus/rail/metro → the relevant `Transport_*` sheet

---

### S7. Typical total distance travelled per day

**Question:** About how many km do you travel in a typical day?  
**Store:** `km_per_day` (km/day)

---

### S7a. Typical car occupancy (if mode is private car/EV)

**Question:** When you travel by car, how many people are usually in the car (including you)?  
**Store:** `occupancy` (people)

---

### S8. Car fuel type (if car)

**Question:** What type of car do you drive most often?  
**Store:** `car_fuel` (petrol / diesel / LPG / EV)

---

### S8a. Car mileage bracket (if petrol/diesel/LPG)

**Question:** What is your car’s mileage?  
**Store:** `mileage_bracket` (<10, 10–15, 16–25, 25+ km/l)

**Excel needed:**

- Sheet: `Car_EFs_by_Mileage`
- Lookup: `Fuel == car_fuel AND MileageBracket == mileage_bracket`
- Column: `WTW_kgCO2e_per_vehicle_km`

---

### S8b. EV factor (if EV)

**Excel needed:**

- Sheet: `Transport_Cars_and_Motorbikes`
- Lookup: `Country == country AND TravelCategory == "Car – battery EV"`
- Column: `EF_kgCO2e_per_unit` (vehicle-km)

---

### Transport baseline formula (kg/day)

Compute an **effective factor** for the selected mode:

- If the factor is **per passenger-km** (bus/rail/metro):  
  `EF_eff = EF_passenger_km`
- If the factor is **per vehicle-km** (private car/EV):  
  `EF_eff = EF_vehicle_km / occupancy`

Then:

```
transport_kg_per_day = km_per_day * EF_eff
```

---

## Section F — Flights (ALREADY PRESENT IN THE SURVEY EXACTLY AS NEEDED)

### S9. Flights per year

**Question:** How many flights do you take per year?  
Collect: count by haul (short/medium/long) and cabin class.

**Excel needed:**

- Sheet: `Flight_EFs`
- Lookup: `FlightType + CabinClass`
- Column: `EF_kgCO2e_per_avg_flight`

**Formula (kg/day):**

```
flights_kg_per_day = SUM(flights_per_year * EF_avg_flight) / 365
```

---

## Section G — Food (Required)

### S10. Diet category

**Question:** Which best describes your diet?  
**Store:** `diet_category`

**Excel needed:**

- Sheet: `Food_EFs`
- Lookup: `DietCategory == diet_category`
- Column: `EF_kgCO2e_per_day`

**Formula (kg/day):**

```
food_kg_per_day = EF_diet_kg_per_day
```

---

### S11. Meals per day (for future daily log scaling)

**Question:** On average, how many meals do you eat per day?  
**Store:** `meals_per_day`

**Excel needed:**

- Sheet: `Food_EFs`
- Lookup: `DietCategory == diet_category`
- Column: `EF_kgCO2e_per_day`

**Derived value to store (for daily log):**

```
food_kg_per_meal = EF_diet_kg_per_day / meals_per_day
```

---

## Section H — Baseline total (computed)

### S12. Total baseline footprint (kg CO₂e/day)

Compute:

```
home_fuels_kg_per_day =
  gas_kg_per_day + lpg_kg_per_day + heating_oil_kg_per_day +
  coal_kg_per_day + wood_kg_per_day + district_heat_kg_per_day
```

Then:

```
baseline_total_kg_per_day =
  electricity_kg_per_day +
  home_fuels_kg_per_day +
  transport_kg_per_day +
  food_kg_per_day +
  flights_kg_per_day
```
