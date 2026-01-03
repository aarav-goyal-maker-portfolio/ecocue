# EcoCue Daily Log (fast, daily footprint + factor mapping)

This daily log produces a **full CO₂e estimate for that specific day** (not “added on” to onboarding).  
To keep it short, it uses onboarding answers as **defaults** (country, household size, monthly electricity, diet, car type + efficiency, etc.), and the daily log captures what **actually changes day-to-day**.

All sheet/column names below match **EcoCue_master_factors_and_mapping_v4.xlsx**.

---

## Pre-filled profile values (from onboarding; not re-asked daily)

- `user_country`
- `household_size`
- `electricity_kWh_month` (household)
- home fuels: list of fuels used + `fuel_amount_month` + units (if any)
- car profile: fuel type + efficiency bracket (or km/L) + typical occupancy (if you store it)
- diet category + `baseline_meals_per_day`
- water `m3_month` (household)
- (optional) default hotel room occupancy

These power defaults and keep the daily log short.

---

## Daily Log Questions (what users see each day)

### D1) Trips today (repeatable “Add trip” rows)

**Ask per trip:**

- `mode` (Car / Taxi / Bus / Metro / Train / Tram / E-bike / E-scooter / Walk / Bike / etc.)
- `distance_km`
- `occupancy` (only if the mode is **private vehicle** and your EF is per _vehicle-km_)

**Factors (Excel):**

- **Petrol/Diesel/LPG private car (vehicle-km):** `Car_EFs_by_Mileage.WTW_kgCO2e_per_vehicle_km`
- **EV private car (country-specific, vehicle-km):** `Transport_Cars_and_Motorbikes` where  
  `Country = user_country`, `TravelCategory = "Car – battery EV"`, use `EF_kgCO2e_per_unit`
- **Taxi / ride-hailing (usually passenger-km):** `Transport_Cars_and_Motorbikes` (row for Taxi)
- **Bus:** `Transport_Buses_and_Coaches`
- **Metro / Rail / Tram:** `Transport_Rail_and_Metro`
- **E-bike / E-scooter / Walk / Bike:** `Transport_Micromobility_and_Wal`

**Formula (per trip):**

1. Lookup the row for the selected `mode`:
   - If `Unit == "passenger-km"`:
     - `kg_trip = distance_km * EF_kgCO2e_per_unit`
   - If `Unit == "vehicle-km"` (private vehicles):
     - `kg_trip = distance_km * (EF_kgCO2e_per_unit / occupancy)`

**Daily transport total:**

- `transport_today = SUM(kg_trip)`

---

### D2) Home electricity today (no kWh required)

People don’t know kWh. Instead, estimate electricity from **AC + major appliances**, anchored to the user’s **monthly bill**.

**Ask:**

1. **Overall home electricity level today** (one tap):
   - `overall_level = Low / Typical / High`
2. **AC usage today**
   - `ac_hours` (0–24)
   - `ac_size_ton` (pick: 1 / 2 / 3 / 4 / 5) _(default to 2 if unsure)_
   - `seer` (pick: 14 / 16 / 18 / 20) _(default 16 if unsure)_
3. **Major appliance cycles today** (integers):
   - `wash_cycles`
   - `dishwasher_cycles`
   - `dryer_cycles_heat_pump`
   - `dryer_cycles_vented`

> UX tip: put AC + appliances in a collapsible “Details” section. Most days the user can just pick Low/Typical/High and hit Save.

#### Step A — compute kWh from AC

**Factors (Excel):**

- `AC_Estimation_Watts.kWh_per_hour_full_load` matched by (`AC_size_ton`, `SEER`)

**Formula:**

- `kWh_ac_full = ac_hours * kWh_per_hour_full_load`

AC units cycle on/off; use a **duty-cycle** constant:

- `ac_duty_cycle = 0.60` _(app constant; tune later)_

- `kWh_ac = kWh_ac_full * ac_duty_cycle`

#### Step B — compute kWh from major appliances

**Factors (Excel):**

- `Appliance_kWh_defaults.Typical_kWh` matched by `Appliance`

**Formula:**

- `kWh_appliances = (wash_cycles * kWh_wash) + (dishwasher_cycles * kWh_dishwasher) + (dryer_cycles_heat_pump * kWh_dryer_hp) + (dryer_cycles_vented * kWh_dryer_vented)`

Where:

- `kWh_wash` = row where `Appliance="Washing machine (Eco 40–60)"`
- `kWh_dishwasher` = row where `Appliance="Dishwasher (Eco program)"`
- `kWh_dryer_hp` = row where `Appliance="Tumble dryer (heat pump)"`
- `kWh_dryer_vented` = row where `Appliance="Tumble dryer (vented or condenser)"`

#### Step C — anchor to monthly bill and avoid double-counting

Compute the household’s typical daily electricity from onboarding:

- `kWh_base = electricity_kWh_month / 30.4`

Map `overall_level` to a multiplier (app constants):

- `m_low = 0.85`
- `m_typical = 1.00`
- `m_high = 1.20`

- `kWh_bill_est = kWh_base * m_level`

To avoid double-counting (bill already includes “some AC/appliances”), use this rule:

- Define a floor for “everything else” (fridge, lights, charging):

  - `kWh_floor = max(2.0, 0.25 * kWh_base)` _(app constant rule)_

- **Household kWh today:**
  - `kWh_today_household = max(kWh_bill_est, kWh_floor + kWh_ac + kWh_appliances)`

Then allocate per person:

- `kWh_today_per_person = kWh_today_household / household_size`

#### Step D — convert kWh to CO₂e

**Factor (Excel):**

- `Electricity_EFs_by_country.EF_WTW_kgCO2e_per_kWh` where `Country=user_country`

**Formula:**

- `electricity_today = kWh_today_per_person * EF_WTW_kgCO2e_per_kWh`

---

### D3) Home fuels today (if the household uses fuels)

This should appear on the daily log screen **only if** the user said they use fuels in onboarding.  
Keep it fast by defaulting to the user’s typical daily amount.

**Ask (per fuel used):**

- `fuel_amount_today` (units depend on fuel; default is “Typical”)

**Default if user doesn’t edit:**

- `fuel_amount_today_default = fuel_amount_month / 30.4`

**Factor (Excel):**

- `Fuel_EFs_UK2025.WTW_kgCO2e` matched by (`Fuel`, `Unit`)

**Formula (household → per person):**

- `home_fuels_today = ( SUM(fuel_amount_today * WTW_kgCO2e) ) / household_size`

---

### D4) Meals today

**Ask:**

- `meals_today` (0–10)
- Optional: “Diet different today?” → `diet_today` (else use onboarding diet)

**Factor (Excel):**

- `Food_EFs.EF_kgCO2e_per_day` matched by `DietCategory`

**Formula (per-meal scaling):**

- `food_today = (EF_diet_per_day / baseline_meals_per_day) * meals_today`

---

### D5) Flights today (visible “Add flight” on the screen)

**Ask per entry:**

- `FlightType` (Short / Medium / Long)
- `CabinClass` (Economy / Premium Economy / Business / First)
- `count`

**Factor (Excel):**

- `Flight_EFs.EF_kgCO2e_per_avg_flight` matched by (`FlightType`, `CabinClass`)

**Formula:**

- `flights_today = SUM(count * EF_kgCO2e_per_avg_flight)`

---

### D6) Hotel stay today (visible “Add hotel” on the screen)

**Ask per entry:**

- `room_nights_today` (usually 0 or 1)
- `hotel_country` (default to user_country)
- `people_in_room`

**Factor (Excel):**

- `Hotel_Stay_EFs_by_country.kgCO2e_per_room_night` matched by `Country=hotel_country`

**Formula:**

- `hotel_today = (room_nights_today * kgCO2e_per_room_night) / people_in_room`

---

### D7) Water today (no m³ required)

Most users don’t know daily m³. Anchor it to onboarding monthly water and let them pick Low/Typical/High.

**Ask:**

- `water_level = Low / Typical / High`

**Defaults:**

- `m3_base = m3_month / 30.4`
- multipliers (app constants):
  - `w_low = 0.85`, `w_typical = 1.00`, `w_high = 1.20`
- `m3_today_household = m3_base * w_level`
- `m3_today_per_person = m3_today_household / household_size`

**Factors (Excel):**

- `Water_EFs_UK2025.kgCO2e` where:
  - `Activity="Water supply"`
  - `Activity="Water treatment"`

Let:

- `EF_supply = kgCO2e (Water supply)`
- `EF_treat  = kgCO2e (Water treatment)`

**Formula:**

- `water_today = m3_today_per_person * (EF_supply + EF_treat)`

---

## Lifestyle (devices + clothing)

For daily graphs, lifestyle is usually **kept smooth** (calculated automatically each day from onboarding) so users don’t have to log purchases. For this, we will not be asking any additional questions to the user -- just using the information already provided by them in the onboarding. For example, the devices calculation will be based on the same "number of devices" + "replacement years" calculation as before. Same for each item in the clothing. So ideally u can just take the lifestyle value from onboarding and use that for each day's daily log.

**Factors (Excel):**

- `Shopping_item_EFs.Embodied_kgCO2e_per_item` for each device/clothing item

**Formulas:**

- Devices (amortized):
  - `devices_today = SUM(count * (Embodied_kgCO2e_per_item / (replace_years * 365)))`
- Clothing (from onboarding monthly counts):

  - `clothing_today = (tshirts_month*EF_tshirt + jeans_month*EF_jeans + shoes_month*EF_shoes) / 30.4`

- `lifestyle_today = devices_today + clothing_today`

---

## Daily total (what you graph)

`total_today = electricity_today + home_fuels_today + transport_today + flights_today + food_today + hotel_today + water_today + lifestyle_today`

---

## Notes on consistency (important)

1. The electricity anchoring rule `max(bill_est, floor + AC + appliances)` prevents double-counting while still allowing spikes on high-usage days.
