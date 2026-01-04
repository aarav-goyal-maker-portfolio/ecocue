import express from "express";
import multer from "multer";
import { verifyToken } from "../middlewares/auth.middleware.js";
import { submitFeedback, getFAQs } from "../controllers/feedback.controller.js";
import { generalLimiter } from "../middlewares/rateLimiter.middleware.js";

const router = express.Router();

// Multer config for screenshot upload
const storage = multer.memoryStorage();
const upload = multer({
  storage,
  limits: {
    fileSize: 10 * 1024 * 1024, // 10MB limit for screenshots
  },
  fileFilter: (req, file, cb) => {
    // Allow only images
    if (file.mimetype.startsWith("image/")) {
      cb(null, true);
    } else {
      cb(new Error("Only image files are allowed for screenshots"), false);
    }
  },
});

/**
 * @swagger
 * tags:
 *   name: Feedback
 *   description: User feedback and FAQ endpoints
 */

/**
 * @swagger
 * /api/feedback/submit:
 *   post:
 *     summary: Submit user feedback with optional screenshot
 *     tags: [Feedback]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         multipart/form-data:
 *           schema:
 *             type: object
 *             required:
 *               - feedback
 *             properties:
 *               feedback:
 *                 type: string
 *                 maxLength: 2000
 *                 example: "I love the app! It would be great if you could add..."
 *               screenshot:
 *                 type: string
 *                 format: binary
 *                 description: "Optional screenshot - max 10MB"
 *               platform:
 *                 type: string
 *                 example: "ios"
 *               appVersion:
 *                 type: string
 *                 example: "3.4.0"
 *     responses:
 *       201:
 *         description: Feedback submitted successfully
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 success:
 *                   type: boolean
 *                   example: true
 *                 message:
 *                   type: string
 *                   example: "Thank you for your feedback! We appreciate your input."
 *                 data:
 *                   type: object
 *                   properties:
 *                     feedbackId:
 *                       type: string
 *                       example: "uuid-here"
 *                     hasScreenshot:
 *                       type: boolean
 *                       example: true
 *       400:
 *         description: Validation error
 *       401:
 *         description: Unauthorized
 *       500:
 *         description: Internal server error
 */
router.post(
  "/submit",
  generalLimiter,
  verifyToken,
  upload.single("screenshot"),
  submitFeedback
);

/**
 * @swagger
 * /api/feedback/faqs:
 *   get:
 *     summary: Get frequently asked questions
 *     tags: [Feedback]
 *     responses:
 *       200:
 *         description: FAQs retrieved successfully
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 success:
 *                   type: boolean
 *                   example: true
 *                 message:
 *                   type: string
 *                   example: "FAQs retrieved successfully"
 *                 data:
 *                   type: object
 *                   properties:
 *                     faqs:
 *                       type: array
 *                       items:
 *                         type: object
 *                         properties:
 *                           id:
 *                             type: string
 *                           question:
 *                             type: string
 *                           answer:
 *                             type: string
 *                     count:
 *                       type: integer
 *       500:
 *         description: Internal server error
 */
router.get("/faqs", getFAQs);

export default router;
