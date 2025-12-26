/**
 * Climate News Controller
 * Handles HTTP requests for climate news endpoints
 */

import ClimateNewsService from "../services/climateNews.service.js";
import {
  sendSuccessResponse,
  sendErrorResponse,
} from "../utils/response.js";

/**
 * Get climate news articles
 * GET /api/news/climate
 */
export const getClimateNews = async (req, res) => {
  try {
    const limit = parseInt(req.query.limit) || 10;

    // Validate limit
    if (limit < 1 || limit > 50) {
      return sendErrorResponse(
        res,
        400,
        "Limit must be between 1 and 50"
      );
    }

    const newsData = await ClimateNewsService.getClimateNews(limit);

    return sendSuccessResponse(res, 200, "Climate news retrieved successfully", {
      articles: newsData.articles,
      cachedAt: newsData.cachedAt,
      cacheExpiresAt: newsData.cacheExpiresAt,
      fromCache: newsData.fromCache || false,
    });
  } catch (error) {
    console.error("Get climate news error:", error);
    return sendErrorResponse(
      res,
      500,
      "Failed to retrieve climate news",
      { error: error.message }
    );
  }
};

/**
 * Refresh climate news cache (admin only)
 * POST /api/news/climate/refresh
 */
export const refreshClimateNews = async (req, res) => {
  try {
    const limit = parseInt(req.query.limit) || 10;

    const newsData = await ClimateNewsService.refreshCache(limit);

    return sendSuccessResponse(res, 200, "Climate news cache refreshed", {
      articles: newsData.articles,
      cachedAt: newsData.cachedAt,
      cacheExpiresAt: newsData.cacheExpiresAt,
      articleCount: newsData.articles.length,
    });
  } catch (error) {
    console.error("Refresh climate news error:", error);
    return sendErrorResponse(
      res,
      500,
      "Failed to refresh climate news cache",
      { error: error.message }
    );
  }
};

/**
 * Clear climate news cache (admin only)
 * DELETE /api/news/climate/cache
 */
export const clearClimateNewsCache = async (req, res) => {
  try {
    const success = await ClimateNewsService.clearCache();

    if (success) {
      return sendSuccessResponse(res, 200, "Climate news cache cleared");
    } else {
      return sendErrorResponse(res, 500, "Failed to clear cache");
    }
  } catch (error) {
    console.error("Clear climate news cache error:", error);
    return sendErrorResponse(
      res,
      500,
      "Failed to clear climate news cache",
      { error: error.message }
    );
  }
};
