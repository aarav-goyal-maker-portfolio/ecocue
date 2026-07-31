import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import { setupSwaggerDocs } from "./config/swagger.js";
import morgan from "morgan";
import { admin } from "./config/firebase.js";
import schedulerService from "./services/scheduler.service.js";
admin;

import authRoutes from "./routes/auth.routes.js";
import userRoutes from "./routes/user.routes.js";
import onboardingRoutes from "./routes/onboarding.routes.js";
import dailyLogsRoutes from "./routes/dailyLogs.routes.js";
// import carbonRoutes from "./routes/carbon.routes.js";
// import tipsRoutes from "./routes/tips.routes.js";
import gamificationRoutes from "./routes/gamification.routes.js";
import aiTipsRoutes from "./routes/aiTips.routes.js";
import socialFeedRoutes from "./routes/socialFeed.routes.js";
import challengesRoutes from "./routes/challenges.routes.js";
import adminRoutes from "./routes/admin.routes.js";
import climateNewsRoutes from "./routes/climateNews.routes.js";
import notificationRoutes from "./routes/notification.routes.js";
import feedbackRoutes from "./routes/feedback.routes.js";
import communitiesRoutes from "./routes/communities.routes.js";

import { errorHandler } from "./middlewares/error.middleware.js";
import { generalLimiter } from "./middlewares/rateLimiter.middleware.js";

dotenv.config();

const app = express();

// Server binds 127.0.0.1 behind a reverse proxy — trust the first hop so
// express-rate-limit and req.ip see the real client IP, not the proxy's.
app.set("trust proxy", 1);

// Swagger exposes the entire API surface (including admin routes). Keep it off
// in production unless explicitly enabled via ENABLE_API_DOCS=true.
if (process.env.ENABLE_API_DOCS === "true") {
  setupSwaggerDocs(app);
}

//  Middlewares
const allowedOrigins = (process.env.ALLOWED_ORIGINS || "")
  .split(",")
  .map((s) => s.trim())
  .filter(Boolean);
app.use(
  cors({
    origin: (origin, cb) => {
      // Non-browser clients (the mobile app, curl) send no Origin — allow them.
      if (!origin) return cb(null, true);
      if (allowedOrigins.includes(origin)) return cb(null, true);
      // 403, not a generic 500 — keeps scanner/bot hits out of the error log
      // as full stack traces.
      const err = new Error("Not allowed by CORS");
      err.status = 403;
      return cb(err);
    },
    credentials: true,
  })
);
app.use(express.json());
app.use(express.urlencoded({ extended: false }));
app.use(morgan("dev"));
app.use(generalLimiter);

// Routes
app.use("/api/auth", authRoutes);
app.use("/api/user", userRoutes);
app.use("/api/onboarding", onboardingRoutes);
app.use("/api/daily-logs", dailyLogsRoutes);
app.use("/api/ai-tips", aiTipsRoutes);
app.use("/api/gamification", gamificationRoutes);
app.use("/api/feed", socialFeedRoutes);
app.use("/api/challenges", challengesRoutes);
app.use("/api/admin", adminRoutes);
app.use("/api/news", climateNewsRoutes);
app.use("/api/notifications", notificationRoutes);
app.use("/api/feedback", feedbackRoutes);
app.use("/api/communities", communitiesRoutes);

// App version check endpoint (for forced updates)
app.get("/api/app-version", (req, res) => {
  const platform = req.query.platform || "android";

  // Minimum required app versions
  // Update these values when you need to force users to update
  const minVersions = {
    ios: "3.6.1",
    android: "3.6.1",
  };
  const minVersion = minVersions[platform] || minVersions.android;

  res.json({
    success: true,
    minVersion: minVersion,
    platform: platform,
    timestamp: new Date().toISOString(),
  });
});

// Apple Sign-In callback for Android
// This endpoint receives the POST from Apple and redirects to the app
app.post("/callbacks/sign_in_with_apple", express.urlencoded({ extended: true }), (req, res) => {
  const { code, state, id_token, user, error } = req.body;

  // Build the redirect URI for the Android app
  const params = new URLSearchParams();
  if (code) params.append('code', code);
  if (state) params.append('state', state);
  if (id_token) params.append('id_token', id_token);
  if (user) params.append('user', user);
  if (error) params.append('error', error);

  // Redirect to Android app using intent scheme
  const intentUri = `intent://callback?${params.toString()}#Intent;package=com.ecocue.health;scheme=signinwithapple;end`;

  res.redirect(303, intentUri);
});

// Also handle GET requests (for testing/fallback)
app.get("/callbacks/sign_in_with_apple", (req, res) => {
  const params = new URLSearchParams(req.query);
  const intentUri = `intent://callback?${params.toString()}#Intent;package=com.ecocue.health;scheme=signinwithapple;end`;
  res.redirect(303, intentUri);
});

// Email verification success page
app.get("/email-verified", (req, res) => {
  res.send(`
    <!DOCTYPE html>
    <html>
    <head>
      <meta charset="utf-8">
      <meta name="viewport" content="width=device-width, initial-scale=1.0">
      <title>Email Verified - EcoCue</title>
      <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
          font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
          background: linear-gradient(135deg, #f4f7f4 0%, #e8f5e0 100%);
          min-height: 100vh;
          display: flex;
          align-items: center;
          justify-content: center;
          padding: 20px;
        }
        .container {
          background: white;
          border-radius: 24px;
          padding: 48px;
          max-width: 420px;
          width: 100%;
          text-align: center;
          box-shadow: 0 4px 24px rgba(43, 71, 36, 0.1);
        }
        .icon {
          width: 80px;
          height: 80px;
          background: linear-gradient(135deg, #3BB814 0%, #4CAF50 100%);
          border-radius: 50%;
          display: flex;
          align-items: center;
          justify-content: center;
          margin: 0 auto 24px;
        }
        .icon svg {
          width: 40px;
          height: 40px;
          color: white;
        }
        h1 {
          color: #2B4724;
          font-size: 28px;
          font-weight: 700;
          margin-bottom: 12px;
        }
        p {
          color: #5C8A78;
          font-size: 16px;
          line-height: 1.6;
          margin-bottom: 32px;
        }
        .logo {
          color: #9EBAAB;
          font-size: 14px;
          font-weight: 600;
        }
        .logo span {
          color: #3BB814;
        }
      </style>
    </head>
    <body>
      <div class="container">
        <div class="icon">
          <svg fill="none" stroke="currentColor" stroke-width="3" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" d="M5 13l4 4L19 7"></path>
          </svg>
        </div>
        <h1>Email Verified!</h1>
        <p>Your email has been successfully verified. You can now close this page and return to the EcoCue app to continue.</p>
        <div class="logo">Eco<span>Cue</span></div>
      </div>
    </body>
    </html>
  `);
});

// Error handler
app.use(errorHandler);

// Start automated scheduled jobs
console.log("🤖 Initializing AI Tips Automation...");
schedulerService.startScheduledJobs();

// Graceful shutdown handler
process.on("SIGTERM", () => {
  console.log("SIGTERM received, stopping scheduled jobs...");
  schedulerService.stopAllJobs();
  process.exit(0);
});

process.on("SIGINT", () => {
  console.log("SIGINT received, stopping scheduled jobs...");
  schedulerService.stopAllJobs();
  process.exit(0);
});

export default app;
