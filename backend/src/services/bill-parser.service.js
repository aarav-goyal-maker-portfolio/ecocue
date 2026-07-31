// src/services/bill-parser.service.js

import { GoogleGenerativeAI } from "@google/generative-ai";

const ELECTRICITY_BILL_PROMPT = `You are analyzing an electricity bill image. Extract the total electricity consumption.

TASK: Find the monthly/billing period electricity usage in kWh (kilowatt-hours).

IMPORTANT GUIDELINES:
1. Look for terms like: "kWh", "Units", "Consumption", "Usage", "Energy Used", "Total Units", "Units Consumed"
2. If multiple values exist, extract the TOTAL consumption for the billing period (not daily average)
3. Convert if needed: 1 Unit = 1 kWh
4. If the bill shows only a daily average, multiply by the number of billing days if visible
5. Look for the main/prominent consumption number, usually in a summary section
6. Ignore previous period comparisons - focus on current billing period

RESPONSE FORMAT (JSON only, no markdown):
{
  "success": true,
  "kWh": <number>,
  "confidence": "high" | "medium" | "low",
  "billingPeriod": "<detected period like 'Jan 2025' or null>",
  "notes": "<any relevant notes about the extraction or null>"
}

If you cannot find electricity usage, return:
{
  "success": false,
  "kWh": null,
  "confidence": "low",
  "notes": "<explanation of why extraction failed>"
}

Return ONLY the JSON object, no other text.`;

const WATER_BILL_PROMPT = `You are analyzing a water bill image. Extract the total water consumption.

TASK: Find the monthly/billing period water usage. Identify the unit used and convert to cubic meters (m3).

IMPORTANT GUIDELINES:
1. Look for terms like: "m3", "m³", "cubic meters", "litres", "L", "gallons", "gal", "kL", "kilolitres", "CCF", "HCF", "Consumption", "Usage"
2. Common units and their conversion to m3:
   - 1 m3 = 1 m³ = 1 cubic meter (no conversion needed)
   - 1 kL (kilolitre) = 1 m3
   - 1000 litres = 1 m3
   - 1 CCF (hundred cubic feet) = 2.832 m3
   - 1 HCF = 2.832 m3
   - 1 US gallon = 0.003785 m3
   - 1 UK/Imperial gallon = 0.004546 m3
3. Extract the raw value AND the unit as shown on the bill
4. Calculate the converted value in m3
5. Focus on current billing period, not comparisons

RESPONSE FORMAT (JSON only, no markdown):
{
  "success": true,
  "value": <number as shown on bill>,
  "unit": "<MUST be one of: m3, litres, gallons, kL - normalize any variant to these exact strings>",
  "valueInM3": <converted value in cubic meters>,
  "confidence": "high" | "medium" | "low",
  "billingPeriod": "<detected period like 'Jan 2025' or null>",
  "notes": "<any relevant notes about the extraction or null>"
}

UNIT NORMALIZATION:
- "m³", "cubic meters", "cubic metre", "cbm" → return "m3"
- "L", "liters", "litres", "ltr" → return "litres"
- "gal", "gallons", "US gal", "UK gal" → return "gallons"
- "kL", "kilolitres", "kiloliters", "1000L" → return "kL"
- For CCF/HCF: convert to m3 and return unit as "m3"

If you cannot find water usage, return:
{
  "success": false,
  "value": null,
  "unit": null,
  "valueInM3": null,
  "confidence": "low",
  "notes": "<explanation of why extraction failed>"
}

Return ONLY the JSON object, no other text.`;

class BillParserService {
  constructor() {
    if (!process.env.GEMINI_API_KEY) {
      throw new Error("GEMINI_API_KEY is required");
    }
    // Trim defensively: a stray space/newline pasted into .env yields the
    // confusing "API key not valid" error.
    this.genAI = new GoogleGenerativeAI(process.env.GEMINI_API_KEY.trim());
    // gemini-2.5-flash: solid vision OCR, available on the free tier.
    // Override with GEMINI_BILL_MODEL (e.g. gemini-2.5-flash-lite for more
    // free-tier daily headroom) without a code change.
    this.modelName = process.env.GEMINI_BILL_MODEL || "gemini-2.5-flash";
    this.model = this.genAI.getGenerativeModel({ model: this.modelName });
  }

  /**
   * Parse a utility bill to extract consumption data
   * @param {Buffer} fileBuffer - The file buffer
   * @param {string} mimeType - MIME type of the file
   * @param {string} billType - Type of bill: 'electricity' or 'water'
   * @returns {Object} Parsed bill data with extracted values
   */
  async parseBill(fileBuffer, mimeType, billType) {
    try {
      // Validate inputs
      if (!fileBuffer || fileBuffer.length === 0) {
        return {
          success: false,
          notes: "Empty file provided",
        };
      }

      if (!["electricity", "water"].includes(billType)) {
        return {
          success: false,
          notes: "Invalid bill type. Must be 'electricity' or 'water'",
        };
      }

      // File size check (15MB limit)
      const maxSize = 15 * 1024 * 1024;
      if (fileBuffer.length > maxSize) {
        return {
          success: false,
          notes: "File too large. Maximum size is 15MB.",
        };
      }

      // Convert buffer to base64
      const base64Data = Buffer.from(fileBuffer).toString("base64");

      // Select the appropriate prompt
      const prompt =
        billType === "electricity"
          ? ELECTRICITY_BILL_PROMPT
          : WATER_BILL_PROMPT;

      // Create the image part for Gemini
      const imagePart = {
        inlineData: {
          data: base64Data,
          mimeType: mimeType,
        },
      };

      // Call Gemini API
      const result = await this.model.generateContent([prompt, imagePart]);
      const response = await result.response;
      const text = response.text();

      // Parse the JSON response
      const parsed = this.parseGeminiResponse(text, billType);

      // Validate extracted values
      return this.validateExtraction(parsed, billType);
    } catch (error) {
      console.error("Bill parsing error:", error);
      return {
        success: false,
        notes: `Failed to analyze bill: ${error.message}. Please enter values manually.`,
      };
    }
  }

  /**
   * Parse Gemini's text response into structured data
   */
  parseGeminiResponse(text, billType) {
    try {
      // Clean up the response text
      let cleanText = text.trim();

      // Remove any markdown code blocks
      cleanText = cleanText.replace(/```json\s*/g, "").replace(/```\s*/g, "");

      // Find the JSON object
      const jsonStart = cleanText.indexOf("{");
      const jsonEnd = cleanText.lastIndexOf("}") + 1;

      if (jsonStart === -1 || jsonEnd === 0) {
        throw new Error("No JSON found in response");
      }

      const jsonStr = cleanText.slice(jsonStart, jsonEnd);
      return JSON.parse(jsonStr);
    } catch (error) {
      console.error("Error parsing Gemini response:", error);
      console.error("Raw response:", text);
      return {
        success: false,
        notes: "Failed to parse AI response. Please enter values manually.",
      };
    }
  }

  /**
   * Validate and sanitize extracted values
   */
  validateExtraction(parsed, billType) {
    if (!parsed.success) {
      return parsed;
    }

    if (billType === "electricity") {
      // Validate kWh value
      const kWh = parsed.kWh;

      if (kWh === null || kWh === undefined) {
        return {
          ...parsed,
          success: false,
          notes: "Could not extract kWh value from bill.",
        };
      }

      // Check for unrealistic values
      if (kWh < 0) {
        return {
          ...parsed,
          success: false,
          notes: "Extracted negative value, which is invalid.",
        };
      }

      if (kWh > 50000) {
        return {
          ...parsed,
          confidence: "low",
          notes:
            "Extracted value seems unusually high. Please verify: " +
            kWh +
            " kWh",
        };
      }

      // Round to reasonable precision
      parsed.kWh = Math.round(kWh);
    } else {
      // Water bill validation
      const value = parsed.value;
      const valueInM3 = parsed.valueInM3;

      if (value === null || value === undefined) {
        return {
          ...parsed,
          success: false,
          notes: "Could not extract water usage value from bill.",
        };
      }

      if (value < 0 || (valueInM3 !== null && valueInM3 < 0)) {
        return {
          ...parsed,
          success: false,
          notes: "Extracted negative value, which is invalid.",
        };
      }

      // Check for unrealistic values (more than 1000 m3/month is unusual for residential)
      if (valueInM3 !== null && valueInM3 > 1000) {
        return {
          ...parsed,
          confidence: "low",
          notes:
            "Extracted value seems unusually high. Please verify: " +
            valueInM3 +
            " m3",
        };
      }

      // Round to reasonable precision
      if (parsed.value !== null) {
        parsed.value = Math.round(parsed.value * 100) / 100;
      }
      if (parsed.valueInM3 !== null) {
        parsed.valueInM3 = Math.round(parsed.valueInM3 * 100) / 100;
      }
    }

    return parsed;
  }
}

export default new BillParserService();
