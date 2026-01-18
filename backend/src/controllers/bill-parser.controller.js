// src/controllers/bill-parser.controller.js

import multer from "multer";
import billParserService from "../services/bill-parser.service.js";

// Configure multer for memory storage (files stored in buffer, not on disk)
const storage = multer.memoryStorage();

// File filter to accept only images and PDFs
const fileFilter = (req, file, cb) => {
  const allowedTypes = [
    "image/jpeg",
    "image/jpg",
    "image/png",
    "application/pdf",
  ];

  if (allowedTypes.includes(file.mimetype)) {
    cb(null, true);
  } else {
    cb(
      new Error(
        "Invalid file type. Only JPG, PNG, and PDF files are allowed."
      ),
      false
    );
  }
};

// Multer upload configuration
const upload = multer({
  storage,
  limits: {
    fileSize: 15 * 1024 * 1024, // 15MB limit
  },
  fileFilter,
});

// Export middleware for single file upload
export const billUploadMiddleware = upload.single("bill");

// Error handler for multer errors
export const handleBillUploadErrors = (err, req, res, next) => {
  if (err instanceof multer.MulterError) {
    if (err.code === "LIMIT_FILE_SIZE") {
      return res.status(413).json({
        success: false,
        error: "File too large",
        message: "Maximum file size is 15MB. Please upload a smaller file.",
      });
    }
    return res.status(400).json({
      success: false,
      error: "Upload error",
      message: err.message,
    });
  } else if (err) {
    return res.status(400).json({
      success: false,
      error: "Invalid file",
      message: err.message,
    });
  }
  next();
};

/**
 * Parse a utility bill using Gemini AI
 * POST /api/onboarding/parse-bill
 *
 * Body (multipart/form-data):
 * - bill: File (required) - the bill image or PDF
 * - billType: string (required) - "electricity" or "water"
 */
export const parseBillController = async (req, res) => {
  try {
    // Check if file was uploaded
    if (!req.file) {
      return res.status(400).json({
        success: false,
        error: "No file uploaded",
        message: "Please upload a bill image or PDF.",
      });
    }

    // Get bill type from request body
    const { billType } = req.body;

    // Validate bill type
    if (!billType) {
      return res.status(400).json({
        success: false,
        error: "Missing bill type",
        message: "Please specify the bill type: 'electricity' or 'water'.",
      });
    }

    if (!["electricity", "water"].includes(billType)) {
      return res.status(400).json({
        success: false,
        error: "Invalid bill type",
        message: "Bill type must be 'electricity' or 'water'.",
      });
    }

    // Log for debugging (remove in production)
    console.log(
      `Parsing ${billType} bill: ${req.file.originalname}, size: ${req.file.size} bytes, type: ${req.file.mimetype}`
    );

    // Call the bill parser service
    const result = await billParserService.parseBill(
      req.file.buffer,
      req.file.mimetype,
      billType
    );

    // Prepare response
    const response = {
      success: result.success,
      extracted: result,
      billType,
      message: result.success
        ? "Bill parsed successfully. Please verify the extracted values."
        : result.notes || "Could not extract values from bill. Please enter manually.",
    };

    // Add confidence-based message
    if (result.success && result.confidence === "low") {
      response.message =
        "Values extracted but confidence is low. Please verify carefully.";
    } else if (result.success && result.confidence === "medium") {
      response.message =
        "Values extracted. Please verify the values are correct.";
    }

    return res.status(200).json(response);
  } catch (error) {
    console.error("Bill parsing controller error:", error);
    return res.status(500).json({
      success: false,
      error: "Server error",
      message: "Failed to process bill. Please try again or enter values manually.",
    });
  }
};
