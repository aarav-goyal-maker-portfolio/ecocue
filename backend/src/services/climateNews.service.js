/**
 * Climate News Service
 * Fetches environmental and climate news from external APIs
 * with server-side caching to reduce API calls
 */

import { db } from "../config/firebase.js";

class ClimateNewsService {
  constructor() {
    // Cache settings
    this.cacheCollection = "climateNewsCache";
    this.cacheDurationHours = 2; // Cache news for 2 hours

    // GNews API configuration
    // Free tier: 100 requests/day
    // Get your API key at: https://gnews.io/
    this.gnewsApiKey = process.env.GNEWS_API_KEY;
    this.gnewsBaseUrl = "https://gnews.io/api/v4";
  }

  /**
   * Get climate news articles
   * First checks cache, then fetches from API if needed
   */
  async getClimateNews(limit = 10) {
    try {
      // Check cache first
      const cachedNews = await this.getCachedNews();
      if (cachedNews && cachedNews.articles.length > 0) {
        console.log("Returning cached climate news");
        return {
          articles: cachedNews.articles.slice(0, limit),
          cachedAt: cachedNews.cachedAt,
          cacheExpiresAt: cachedNews.cacheExpiresAt,
          fromCache: true,
        };
      }

      // Fetch fresh news from API
      console.log("Fetching fresh climate news from GNews API");
      const freshNews = await this.fetchFromGNewsAPI(limit);

      // Cache the results
      await this.cacheNews(freshNews);

      return {
        articles: freshNews,
        cachedAt: new Date(),
        cacheExpiresAt: this.getCacheExpiryTime(),
        fromCache: false,
      };
    } catch (error) {
      console.error("Error in getClimateNews:", error);

      // Try to return stale cache if API fails
      const staleCache = await this.getCachedNews(true); // Allow stale
      if (staleCache && staleCache.articles.length > 0) {
        console.log("Returning stale cache due to API error");
        return {
          articles: staleCache.articles.slice(0, limit),
          cachedAt: staleCache.cachedAt,
          cacheExpiresAt: staleCache.cacheExpiresAt,
          fromCache: true,
          stale: true,
        };
      }

      throw error;
    }
  }

  /**
   * Fetch news from GNews API
   */
  async fetchFromGNewsAPI(limit = 10) {
    if (!this.gnewsApiKey) {
      console.warn("GNEWS_API_KEY not configured, returning empty results");
      return [];
    }

    try {
      // Search for climate and environment related news
      const searchQuery = "climate change OR environment OR sustainability OR renewable energy";
      const url = `${this.gnewsBaseUrl}/search?q=${encodeURIComponent(searchQuery)}&lang=en&country=us&max=${limit}&apikey=${this.gnewsApiKey}`;

      const response = await fetch(url);

      if (!response.ok) {
        const errorText = await response.text();
        console.error("GNews API error:", response.status, errorText);

        if (response.status === 403) {
          console.error("GNews API key invalid or quota exceeded");
        }

        return [];
      }

      const data = await response.json();

      if (!data.articles || !Array.isArray(data.articles)) {
        console.warn("No articles in GNews response");
        return [];
      }

      // Transform to our format
      return data.articles.map((article, index) => ({
        id: `gnews_${Date.now()}_${index}`,
        title: article.title || "",
        description: article.description || "",
        imageUrl: article.image || null,
        source: article.source?.name || "Unknown",
        publishedAt: article.publishedAt || new Date().toISOString(),
        url: article.url || "",
      }));
    } catch (error) {
      console.error("Error fetching from GNews API:", error);
      return [];
    }
  }

  /**
   * Get cached news from Firestore
   */
  async getCachedNews(allowStale = false) {
    try {
      const cacheDoc = await db
        .collection(this.cacheCollection)
        .doc("latest")
        .get();

      if (!cacheDoc.exists) {
        return null;
      }

      const cacheData = cacheDoc.data();
      const cachedAt = cacheData.cachedAt?.toDate?.() || new Date(cacheData.cachedAt);
      const cacheExpiresAt = this.getCacheExpiryTime(cachedAt);

      // Check if cache is still valid
      if (!allowStale && new Date() > cacheExpiresAt) {
        console.log("Cache expired");
        return null;
      }

      return {
        articles: cacheData.articles || [],
        cachedAt,
        cacheExpiresAt,
      };
    } catch (error) {
      console.error("Error getting cached news:", error);
      return null;
    }
  }

  /**
   * Cache news articles in Firestore
   */
  async cacheNews(articles) {
    try {
      const cacheData = {
        articles,
        cachedAt: new Date(),
        articleCount: articles.length,
        updatedAt: new Date(),
      };

      await db
        .collection(this.cacheCollection)
        .doc("latest")
        .set(cacheData, { merge: true });

      console.log(`Cached ${articles.length} climate news articles`);
    } catch (error) {
      console.error("Error caching news:", error);
      // Don't throw - caching failure shouldn't break the API
    }
  }

  /**
   * Calculate cache expiry time
   */
  getCacheExpiryTime(fromDate = new Date()) {
    const expiryTime = new Date(fromDate);
    expiryTime.setHours(expiryTime.getHours() + this.cacheDurationHours);
    return expiryTime;
  }

  /**
   * Manually refresh cache (admin endpoint)
   */
  async refreshCache(limit = 10) {
    console.log("Manually refreshing climate news cache");
    const freshNews = await this.fetchFromGNewsAPI(limit);
    await this.cacheNews(freshNews);
    return {
      articles: freshNews,
      cachedAt: new Date(),
      cacheExpiresAt: this.getCacheExpiryTime(),
    };
  }

  /**
   * Clear cache (admin endpoint)
   */
  async clearCache() {
    try {
      await db.collection(this.cacheCollection).doc("latest").delete();
      console.log("Climate news cache cleared");
      return true;
    } catch (error) {
      console.error("Error clearing cache:", error);
      return false;
    }
  }
}

export default new ClimateNewsService();
