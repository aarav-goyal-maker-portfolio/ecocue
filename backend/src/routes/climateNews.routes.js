/**
 * Climate News Routes
 * Endpoints for fetching environmental and climate news
 */

import express from "express";
import {
  getClimateNews,
  refreshClimateNews,
  clearClimateNewsCache,
} from "../controllers/climateNews.controller.js";
import { verifyToken, verifyAdmin } from "../middlewares/auth.middleware.js";

const router = express.Router();

/**
 * @swagger
 * components:
 *   schemas:
 *     ClimateNewsArticle:
 *       type: object
 *       properties:
 *         id:
 *           type: string
 *           description: Unique identifier for the article
 *         title:
 *           type: string
 *           description: Article headline
 *         description:
 *           type: string
 *           description: Article summary/description
 *         imageUrl:
 *           type: string
 *           nullable: true
 *           description: URL to article thumbnail image
 *         source:
 *           type: string
 *           description: News source name
 *         publishedAt:
 *           type: string
 *           format: date-time
 *           description: Publication timestamp
 *         url:
 *           type: string
 *           description: Link to full article
 *     ClimateNewsResponse:
 *       type: object
 *       properties:
 *         success:
 *           type: boolean
 *         message:
 *           type: string
 *         data:
 *           type: object
 *           properties:
 *             articles:
 *               type: array
 *               items:
 *                 $ref: '#/components/schemas/ClimateNewsArticle'
 *             cachedAt:
 *               type: string
 *               format: date-time
 *             cacheExpiresAt:
 *               type: string
 *               format: date-time
 *             fromCache:
 *               type: boolean
 */

/**
 * @swagger
 * /api/news/climate:
 *   get:
 *     summary: Get climate and environmental news articles
 *     description: Fetches climate news from external APIs with server-side caching (2 hour cache)
 *     tags: [Climate News]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: query
 *         name: limit
 *         schema:
 *           type: integer
 *           minimum: 1
 *           maximum: 50
 *           default: 10
 *         description: Number of articles to return
 *     responses:
 *       200:
 *         description: Climate news retrieved successfully
 *         content:
 *           application/json:
 *             schema:
 *               $ref: '#/components/schemas/ClimateNewsResponse'
 *       401:
 *         description: Unauthorized - invalid or missing token
 *       500:
 *         description: Server error
 */
router.get("/climate", verifyToken, getClimateNews);

/**
 * @swagger
 * /api/news/climate/refresh:
 *   post:
 *     summary: Force refresh climate news cache (Admin only)
 *     description: Clears existing cache and fetches fresh news from API
 *     tags: [Climate News]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: query
 *         name: limit
 *         schema:
 *           type: integer
 *           default: 10
 *         description: Number of articles to fetch
 *     responses:
 *       200:
 *         description: Cache refreshed successfully
 *       401:
 *         description: Unauthorized
 *       403:
 *         description: Forbidden - admin access required
 *       500:
 *         description: Server error
 */
router.post("/climate/refresh", verifyToken, verifyAdmin, refreshClimateNews);

/**
 * @swagger
 * /api/news/climate/cache:
 *   delete:
 *     summary: Clear climate news cache (Admin only)
 *     description: Removes cached news data from database
 *     tags: [Climate News]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Cache cleared successfully
 *       401:
 *         description: Unauthorized
 *       403:
 *         description: Forbidden - admin access required
 *       500:
 *         description: Server error
 */
router.delete("/climate/cache", verifyToken, verifyAdmin, clearClimateNewsCache);

export default router;
