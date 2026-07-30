// Rate limiting middleware (express-rate-limit v8).
// The app binds 127.0.0.1 behind a reverse proxy, so app.js must set
// `trust proxy` for these to key on the real client IP.

import rateLimit from "express-rate-limit";

const baseOptions = {
  standardHeaders: true, // RateLimit-* headers
  legacyHeaders: false, // disable X-RateLimit-* headers
};

// General API limit — applied globally in app.js.
export const generalLimiter = rateLimit({
  ...baseOptions,
  windowMs: 15 * 60 * 1000,
  max: 300,
  message: {
    message: "Too many requests. Please slow down and try again shortly.",
  },
});

// Strict limit for auth endpoints (login/signup/social/refresh) — blocks
// credential stuffing.
export const authLimiter = rateLimit({
  ...baseOptions,
  windowMs: 15 * 60 * 1000,
  max: 20,
  message: {
    message: "Too many attempts. Please wait a few minutes and try again.",
  },
});

// Password reset — very strict.
export const passwordResetLimiter = rateLimit({
  ...baseOptions,
  windowMs: 60 * 60 * 1000,
  max: 5,
  message: {
    message:
      "Too many password reset requests. Please try again in an hour.",
  },
});

// Paid AI (Gemini bill parsing). Public/guest-accessible, so keyed by IP to
// cap unmetered billing abuse.
export const geminiLimiter = rateLimit({
  ...baseOptions,
  windowMs: 15 * 60 * 1000,
  max: 10,
  message: {
    message: "Too many bill scans. Please wait a few minutes and try again.",
  },
});

// Media upload endpoints.
export const uploadLimiter = rateLimit({
  ...baseOptions,
  windowMs: 15 * 60 * 1000,
  max: 20,
  message: {
    message: "Too many uploads. Please wait a few minutes and try again.",
  },
});
