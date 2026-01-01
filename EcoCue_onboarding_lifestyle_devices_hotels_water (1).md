# EcoCue Onboarding Survey — Lifestyle Add‑ons (Devices, Hotels, Water)

This document specifies a **compact** “Lifestyle” section you can add to onboarding so the initial footprint better reflects real-world consumption, without making the survey too long.

It is designed to plug into your workbook:

- **Workbook:** `EcoCue_master_factors_and_mapping_v3.xlsx`

All calculations below produce **kg CO₂e per day** so you can add them directly to your onboarding “baseline daily footprint”.

---

## General rules

### Use **Embodied** item factors (avoid double counting electricity)

Because your onboarding already asks for **household electricity (kWh/month)**, you should use:

- `Shopping_item_EFs.Embodied_kgCO2e_per_item`

…instead of `Total_lifecycle_kgCO2e_per_item`, to avoid counting electricity twice (device use-phase electricity is already inside household kWh).

### Amortize purchases over time (onboarding is a baseline)

For durable goods (phones/laptops/TVs), onboarding should capture **ownership + replacement frequency**, then amortize emissions over the replacement interval.

---

## Section L — Personal devices (1 screen / “matrix” UI)

### L0. Devices matrix input

Ask the user to fill a small table (defaults shown).

| Device     | Count | Replacement interval (years) |
| ---------- | ----: | ---------------------------: |
| Smartphone |     1 |                            3 |
| Laptop     |     1 |                            4 |
| TV         |     0 |                            8 |

**Data to store (per user)**

- `smartphone_count`, `smartphone_replace_years`
- `laptop_count`, `laptop_replace_years`
- `tv_count`, `tv_replace_years`

> UX tip: default the replacement years to the workbook defaults, and let users change only if they want.

---

### L1. Smartphone amortized footprint (kg/day)

**Factor source**

- Sheet: `Shopping_item_EFs`
- Lookup row where `Item == "Smartphone (Apple iPhone 17, 256GB)"`
- Use column: `Embodied_kgCO2e_per_item`

**Formula**
\[
\text{phone_kg/day} =
\frac{\text{smartphone_count} \times EF\_{phone,embodied}}{\text{smartphone_replace_years} \times 365}
\]

---

### L2. Laptop amortized footprint (kg/day)

**Factor source**

- Sheet: `Shopping_item_EFs`
- Lookup row where `Item == "Laptop (Apple MacBook Pro 14-inch, M4, 512GB)"`
- Use column: `Embodied_kgCO2e_per_item`

**Formula**
\[
\text{laptop_kg/day} =
\frac{\text{laptop_count} \times EF\_{laptop,embodied}}{\text{laptop_replace_years} \times 365}
\]

---

---

### L3. TV amortized footprint (kg/day)

**Factor source**

- Sheet: `Shopping_item_EFs`
- Lookup row where `Item == "TV (Samsung Neo QLED 75QN90C, 75-inch)"`
- Use column: `Embodied_kgCO2e_per_item`

**Formula**
\[
\text{tv_kg/day} =
\frac{\text{tv_count} \times EF\_{tv,embodied}}{\text{tv_replace_years} \times 365}
\]

---

### L5. Total device footprint (kg/day)

\[
\text{devices_kg/day} =
\text{phone_kg/day} + \text{laptop_kg/day} + \text{tv_kg/day}
\]

Add `devices_kg/day` to the onboarding baseline total.

---

## Section H — Hotel stays (simple but high-impact for travelers)

### H0. Hotel nights per year

**Question**

- “About how many **hotel nights** do you stay per year?” (0–365)

Optional (recommended for accuracy, minimal extra):

- “When you stay in hotels, how many people usually share your room?” (1 or 2)

**Data to store**

- `hotel_nights_per_year`
- `hotel_room_occupancy` (default 1)
- `hotel_factor_country` (default = user’s home country; allow override)

---

### H1. Hotel stay footprint (kg/day)

**Factor source**

- Sheet: `Hotel_Stay_EFs_by_country`
- Lookup row where `Country == hotel_factor_country`
- Use column: `kgCO2e_per_room_night`

**Fallback behavior**
If the user’s country is not present in the table, use:

- `median(Hotel_Stay_EFs_by_country.kgCO2e_per_room_night)` as a global default.

**Formula**
\[
\text{hotel_kg/day} =
\frac{\text{hotel_nights_per_year} \times EF\_{hotel,room_night}}{365 \times \text{hotel_room_occupancy}}
\]

Add `hotel_kg/day` to the onboarding baseline total.

> Note: This hotel factor is already a **per room-night footprint** (i.e., includes the hotel’s energy use and other hotel-related emissions). Do **not** separately add “hotel electricity” on top of this.

---

## Section W — Water use (monthly, like electricity)

### W0. Household water consumption

**Question**

- “Average **household water use per month**” (m³/month)

Allow the user to chose between litres, imperial gallons and m3 as the unit they give water usage in. Convert it to m3 before use.

- `1 m³ = 1000 litres`
- If user knows litres/day:  
  `m³/month ≈ litres_per_day × 30.4 / 1000`

**Data to store**

- `water_m3_per_month`
- `household_size` (already in your core survey)

---

### W1. Water footprint (kg/day)

**Factor source**

- Sheet: `Water_EFs_UK2025`
- You need BOTH rows:
  - `Activity == "Water supply"` → `kgCO2e`
  - `Activity == "Water treatment"` → `kgCO2e`

Let:

- `EF_supply = Water_EFs_UK2025.kgCO2e` where Activity = “Water supply”
- `EF_treat  = Water_EFs_UK2025.kgCO2e` where Activity = “Water treatment”
- `EF_water_total = EF_supply + EF_treat` (kgCO2e per m³)

**Formula**
\[
\text{water_kg/day} =
\Big(\frac{\text{water_m3_per_month}}{30.4 \times \text{household_size}}\Big) \times (EF*{supply} + EF*{treatment})
\]

Add `water_kg/day` to the onboarding baseline total.

> Note: These water factors are UK-average defaults in the workbook. Water is usually a relatively small share of total footprint, so using a single default is acceptable until you add country-specific water factors.

---

## Final: Add these to your onboarding baseline total

When you compute the onboarding daily footprint, add these new modules:

\[
\text{baseline_kg/day} =
\text{(your existing modules: electricity + fuels + transport + food + flights/365)} \\

- \text{devices_kg/day} + \text{hotel_kg/day} + \text{water_kg/day}
  \]

---

## Another question to be added

**“How many new clothing items do you buy per month?”**  
Then map to `Shopping_item_EFs` items like:

- `Cotton T-shirt (new)`
- `Jeans (new, e.g., Levi's 501)`
- `Running shoes (pair)`

and compute:
\[
\text{clothes_kg/day} = \frac{items_per_month \times EF\_{item}}{30.4}
\]

This also must be present in the survey, figure out a location to add it.
