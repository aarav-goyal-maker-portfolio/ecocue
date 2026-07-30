import axios from "axios";
import admin from "firebase-admin";
import jwt from "jsonwebtoken";
import {
  createUser,
  generateToken,
  getUserByEmail,
  linkSocialAccount,
  checkUserExists,
  generateTokenFromUID,
  generateTokenFromIdToken,
  updateEmailVerificationStatus,
} from "../services/user.service.js";
import { sendSuccessResponse, sendErrorResponse } from "../utils/response.js";
import {
  sendVerificationEmail,
  sendWelcomeEmail,
  sendResendVerificationEmail,
} from "../utils/emailService.js";
import dotenv from "dotenv";
import nodemailer from "nodemailer";
import NotificationService from "../services/notification.service.js";
import schedulerService, { SchedulerService } from "../services/scheduler.service.js";

dotenv.config();

// Helper function to generate referral code
const generateReferralCode = (name, email) => {
  const namePrefix = name ? name.substring(0, 3).toUpperCase() : "ECO";
  const emailPrefix = email.substring(0, 3).toUpperCase();
  const randomNum = Math.floor(Math.random() * 10000)
    .toString()
    .padStart(4, "0");
  return `${namePrefix}${emailPrefix}${randomNum}`;
};

// Helper function to get timezone based on country
const getTimezoneByCountry = (country) => {
  const timezones = {
    india: "Asia/Kolkata",
    uae: "Asia/Dubai",
    dubai: "Asia/Dubai",
    "united arab emirates": "Asia/Dubai",
    usa: "America/New_York",
    "united states": "America/New_York",
    uk: "Europe/London",
    "united kingdom": "Europe/London",
    canada: "America/Toronto",
    australia: "Australia/Sydney",
    singapore: "Asia/Singapore",
    japan: "Asia/Tokyo",
    germany: "Europe/Berlin",
    france: "Europe/Paris",
    brazil: "America/Sao_Paulo",
    china: "Asia/Shanghai",
    russia: "Europe/Moscow",
    "south africa": "Africa/Johannesburg",
    egypt: "Africa/Cairo",
    "saudi arabia": "Asia/Riyadh",
    kuwait: "Asia/Kuwait",
    qatar: "Asia/Qatar",
    bahrain: "Asia/Bahrain",
    oman: "Asia/Muscat",
  };

  const countryLower = country ? country.toLowerCase() : "india";
  return timezones[countryLower] || "Asia/Kolkata"; // Default to India timezone
};

export const signup = async (req, res, next) => {
  try {
    const {
      email,
      password,
      name,
      gender,
      role,
      country,
      referredBy,
      fcmToken,
    } = req.body;

    const existingUser = await checkUserExists(email);
    if (existingUser) {
      return sendErrorResponse(
        res,
        409,
        "An account with this email already exists. Please try logging in instead."
      );
    }

    // Validate referral code if provided
    let referrerData = null;
    let isNewReferral = false;

    if (referredBy) {
      const referrerQuery = await admin
        .firestore()
        .collection("users")
        .where("referralCode", "==", referredBy)
        .limit(1)
        .get();

      if (referrerQuery.empty) {
        return sendErrorResponse(res, 400, "Invalid referral code provided.");
      }

      referrerData = referrerQuery.docs[0].data();

      // Prevent self-referral: compare the referrer's email to the signup
      // email (case-insensitive). The old check compared a UID to an email
      // and was therefore never true.
      if (
        referrerData.email &&
        referrerData.email.toLowerCase() === String(email).toLowerCase()
      ) {
        return sendErrorResponse(res, 400, "You cannot refer yourself.");
      }

      isNewReferral = true;
    }

    // Default role to "user" if not provided, only allow "admin" for specific emails
    const userRole = role === "admin" && isAdminEmail(email) ? "admin" : "user";

    // Generate unique referral code
    const referralCode = generateReferralCode(name, email);

    // Get timezone based on country
    const timezone = getTimezoneByCountry(country);

    const user = await createUser(
      email,
      password,
      name,
      gender,
      userRole,
      country || "India",
      timezone,
      referralCode,
      referredBy,
      fcmToken
    );

    // If user was referred, update referrer's referral count and give bonus points to both users
    if (referrerData && isNewReferral) {
      const referrerRef = admin
        .firestore()
        .collection("users")
        .doc(referrerData.uid);
      const referrerGamificationRef = admin
        .firestore()
        .collection("users")
        .doc(referrerData.uid)
        .collection("gamification")
        .doc("data");

      const newUserGamificationRef = admin
        .firestore()
        .collection("users")
        .doc(user.uid)
        .collection("gamification")
        .doc("data");

      // Update referrer's referral count
      await referrerRef.update({
        referralCount: (referrerData.referralCount || 0) + 1,
        lastUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      // Give referrer bonus points (70 points for successful referral)
      await referrerGamificationRef.set(
        {
          ecoPoints: admin.firestore.FieldValue.increment(70),
          referralBonus: admin.firestore.FieldValue.increment(70),
          lastUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      // Give new user welcome bonus points (70 points for being referred)
      await newUserGamificationRef.set(
        {
          ecoPoints: 70,
          referralWelcomeBonus: 70,
          lastUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      console.log(
        `🎉 Referral success: ${referrerData.email} referred ${email}. Both users got 70 eco points!`
      );
    }

    // Prepare response data without duplicates
    const responseData = {
      uid: user.uid,
      email: user.email,
      name: user.displayName,
      role: userRole,
      country: country || "India",
      timezone,
      referralCode,
      profileComplete: false,
      emailVerified: false,
    };

    // Add referredBy only if it was provided
    if (referredBy) {
      responseData.referredBy = referredBy;
    }

    // 📧 Send verification email
    try {
      // Firebase requires a valid continue URL even for mobile-only apps
      // Using app deep link or fallback to your app's main URL
      const continueUrl =
        process.env.FRONTEND_URL ||
        process.env.APP_DEEP_LINK_URL ||
        "https://ecohealth.app";

      const verificationLink = await admin
        .auth()
        .generateEmailVerificationLink(email, {
          url: continueUrl,
          handleCodeInApp: true,
        });

      await sendVerificationEmail(email, name, verificationLink);
      console.log(`📧 Verification email sent to ${email}`);
    } catch (emailError) {
      console.error("Error sending verification email:", emailError);
      // Don't fail signup if email fails to send
    }

    return sendSuccessResponse(
      res,
      201,
      "Account created successfully! Please check your email to verify your account.",
      responseData
    );
  } catch (error) {
    console.error("Signup failed:", error);
    next(error);
  }
};

// Helper function to check if email is allowed to be admin
const isAdminEmail = (email) => {
  const adminEmails = [
    process.env.ADMIN_EMAIL,
    "admin@ecohealth.com",
    "devyavya@gmail.com",
    "user1@example.com", // Added for testing
    "test@admin.com", // Add more test admin emails here
  ];
  return adminEmails.includes(email);
};

export const login = async (req, res, next) => {
  try {
    const { email, password, fcmToken } = req.body;

    const userExists = await checkUserExists(email);
    if (!userExists) {
      return sendErrorResponse(
        res,
        404,
        "No account found with this email address. Please sign up first."
      );
    }

    // Check if user signed up via social login (Google/Apple)
    const userRecord = await admin.auth().getUser(userExists.uid);
    const providerIds = userRecord.providerData.map(p => p.providerId);
    const hasPasswordProvider = providerIds.includes('password');
    const hasGoogleProvider = providerIds.includes('google.com');
    const hasAppleProvider = providerIds.includes('apple.com');

    // If user only has social providers and no password, tell them to use social login
    if (!hasPasswordProvider && (hasGoogleProvider || hasAppleProvider)) {
      const provider = hasGoogleProvider ? 'Google' : 'Apple';
      return sendErrorResponse(
        res,
        400,
        `This account was created using ${provider} Sign-In. Please use "Continue with ${provider}" to log in.`,
        {
          socialLoginRequired: true,
          provider: provider.toLowerCase(),
        }
      );
    }

    // Check if email is verified (only for password-based accounts)
    if (hasPasswordProvider && !userRecord.emailVerified) {
      return sendErrorResponse(
        res,
        403,
        "Please verify your email before logging in. Check your inbox for the verification link.",
        {
          emailVerified: false,
          uid: userExists.uid,
          email: userExists.email,
          message:
            "Email verification required. Click the link in your verification email.",
        }
      );
    }

    const { access_Token, refresh_Token } = await generateToken(
      email,
      password
    );
    const user = await getUserByEmail(email);

    // Handle case where user document doesn't exist in Firestore
    if (!user) {
      return sendErrorResponse(
        res,
        500,
        "Account configuration error. Please contact support."
      );
    }

    // Best-effort: register/update FCM token on login if provided
    if (fcmToken && user?.uid) {
      try {
        await NotificationService.updateUserToken(user.uid, fcmToken);
      } catch (tokenError) {
        console.error("FCM token update failed during login:", tokenError?.message || tokenError);
      }
    }

    // Check if this is the first login after email verification
    // If Firestore doesn't have emailVerified=true yet, update it and send welcome email
    if (!user.emailVerified) {
      await updateEmailVerificationStatus(userRecord.uid, true);

      // Send welcome email (don't fail login if email fails)
      try {
        await sendWelcomeEmail(user.email, user.name);
        console.log(`✅ Welcome email sent to ${user.email}`);
      } catch (welcomeEmailError) {
        console.error("Error sending welcome email:", welcomeEmailError);
      }
    }

    const profileComplete = !!(
      user.name &&
      user.gender &&
      user.profilePictureUrl
    );

    // NOTE: Do not log access tokens.

    return sendSuccessResponse(res, 200, "Login successful!", {
      accessToken: access_Token,
      refreshToken: refresh_Token,
      user: {
        uid: user.uid,
        email: user.email,
        name: user.name,
        gender: user.gender,
        role: user.role || "user", // Include role in response
        profilePictureUrl: user.profilePictureUrl || null,
        profileComplete,
        emailVerified: true,
      },
    });
  } catch (error) {
    console.error("Login failed:", error.message);

    // Handle specific error types - RATE LIMITING DISABLED FOR TESTING
    if (
      error.message.includes("RATE_LIMITED") ||
      error.message.includes("TOO_MANY_ATTEMPTS")
    ) {
      return sendErrorResponse(
        res,
        401,
        "Please check your credentials. If you continue having issues, try resetting your password."
      );
    } else if (error.message.includes("INVALID_CREDENTIALS")) {
      return sendErrorResponse(res, 401, "Invalid email or password.");
    } else if (error.message.includes("ACCOUNT_DISABLED")) {
      return sendErrorResponse(
        res,
        403,
        "This account has been disabled. Please contact support."
      );
    } else if (error.message.includes("Firebase sign-in failed")) {
      return sendErrorResponse(
        res,
        401,
        "Login failed. Please check your credentials and try again."
      );
    }

    next(error);
  }
};

export const extractEmailFromIdToken = (idToken) => {
  try {
    const decoded = jwt.decode(idToken);
    if (decoded && decoded.email) {
      return decoded.email;
    } else {
      return null;
    }
  } catch (err) {
    console.error("Failed to decode token:", err);
    return null;
  }
};

export const socialLogin = async (req, res, next) => {
  try {
    const { idToken, photoUrl, displayName, fcmToken, timezone } = req.body;
    if (!idToken) {
      return res
        .status(400)
        .json({ success: false, message: "Firebase ID token is required." });
    }

    const email = extractEmailFromIdToken(idToken);
    if (!email) {
      return res
        .status(400)
        .json({ success: false, message: "Email not found in token." });
    }

    const usersRef = admin.firestore().collection("users");
    const userQuery = await usersRef.where("email", "==", email).limit(1).get();

    let userDoc;
    let isNewUser = false;

    if (userQuery.empty) {
      isNewUser = true;

      // First, try to get existing Firebase Auth user (may exist from client-side sign-in)
      let firebaseUser;
      try {
        firebaseUser = await admin.auth().getUserByEmail(email);
      } catch (authError) {
        // User doesn't exist in Firebase Auth, create new one
        if (authError.code === 'auth/user-not-found') {
          firebaseUser = await admin.auth().createUser({
            email,
            emailVerified: true,
            displayName: displayName || email.split("@")[0],
            photoURL: photoUrl || null,
          });
        } else {
          throw authError;
        }
      }

      const userTimezone = timezone || "Asia/Kolkata";
      const notificationTimeUTC = SchedulerService.calculateNotificationTimeUTC(userTimezone);

      const newUser = {
        uid: firebaseUser.uid,
        email,
        name: displayName || firebaseUser.displayName || email.split("@")[0],
        role: "user",
        profilePictureUrl: photoUrl || firebaseUser.photoURL || null,
        profileComplete: false, // New users need to complete their profile
        timezone: userTimezone, // Store device timezone
        notificationTimeUTC, // Pre-computed UTC time when it's 7 PM in user's timezone
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        lastUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
      };

      await usersRef.doc(firebaseUser.uid).set(newUser);
      userDoc = newUser;

      // Send welcome email for new social login users (Google/Apple)
      try {
        await sendWelcomeEmail(email, newUser.name);
        console.log(`✅ Welcome email sent to ${email} (social login)`);
      } catch (welcomeEmailError) {
        console.error("Error sending welcome email for social login:", welcomeEmailError);
        // Don't fail login if welcome email fails
      }
    } else {
      userDoc = userQuery.docs[0].data();
      const userRef = userQuery.docs[0].ref;

      // Update profile picture from Google if user doesn't have one
      if (photoUrl && !userDoc.profilePictureUrl) {
        await userRef.update({
          profilePictureUrl: photoUrl,
          lastUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        userDoc.profilePictureUrl = photoUrl;
      }

      // Update name from Google if user doesn't have one
      if (displayName && (!userDoc.name || userDoc.name === email.split("@")[0])) {
        await userRef.update({
          name: displayName,
          lastUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        userDoc.name = displayName;
      }

      // Update timezone if user doesn't have one set
      if (timezone && !userDoc.timezone) {
        await userRef.update({
          timezone: timezone,
          lastUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        userDoc.timezone = timezone;
      }
    }

    // Calculate profile complete status based on required fields
    const profileComplete = !!(
      userDoc.name &&
      userDoc.gender &&
      userDoc.country
    );

    const customToken = await admin.auth().createCustomToken(userDoc.uid);

    const apiKey = process.env.FIREBASE_API_KEY;
    const response = await axios.post(
      `https://identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key=${apiKey}`,
      {
        token: customToken,
        returnSecureToken: true,
      }
    );

    const { idToken: accessToken, refreshToken, expiresIn } = response.data;

    // NOTE: Do not log access tokens.

    // Best-effort: register/update FCM token on social login if provided
    if (fcmToken && userDoc?.uid) {
      try {
        await NotificationService.updateUserToken(userDoc.uid, fcmToken);
      } catch (tokenError) {
        console.error(
          "FCM token update failed during social login:",
          tokenError?.message || tokenError
        );
      }
    }

    return res.status(200).json({
      success: true,
      message: "Social login successful",
      accessToken,
      refreshToken,
      expiresIn,
      user: {
        uid: userDoc.uid,
        email: userDoc.email,
        name: userDoc.name,
        gender: userDoc.gender,
        country: userDoc.country,
        profilePictureUrl: userDoc.profilePictureUrl || null,
        profileComplete,
        isNewUser,
      },
    });
  } catch (error) {
    console.error("Social login error:", error);
    return res
      .status(500)
      .json({ success: false, message: "Internal server error" });
  }
};

const transporter = nodemailer.createTransport({
  service: "gmail",
  auth: {
    user: process.env.GMAIL_USER,
    pass: process.env.GMAIL_PASS,
  },
});

export const sendPasswordResetEmail = async (req, res, next) => {
  try {
    const { email } = req.body;

    const userExists = await checkUserExists(email);
    if (!userExists) {
      return sendSuccessResponse(
        res,
        200,
        "If an account with this email exists, a password reset link has been sent."
      );
    }

    const link = await admin.auth().generatePasswordResetLink(email);

    const mailOptions = {
      from: `"EcoCue" <${process.env.GMAIL_USER}>`,
      to: email,
      subject: "Reset Your Password - EcoCue",
      html: `
        <!DOCTYPE html>
        <html>
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1.0">
        </head>
        <body style="margin: 0; padding: 0; background-color: #f4f7f4; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;">
          <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color: #f4f7f4; padding: 40px 20px;">
            <tr>
              <td align="center">
                <table role="presentation" width="600" cellspacing="0" cellpadding="0" style="max-width: 600px; background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 24px rgba(43, 71, 36, 0.08);">
                  <!-- Header -->
                  <tr>
                    <td style="background: linear-gradient(135deg, #2B4724 0%, #3BB814 100%); padding: 40px 40px; text-align: center;">
                      <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                        <tr>
                          <td align="center">
                            <h1 style="color: #ffffff; margin: 0; font-size: 32px; font-weight: 700; letter-spacing: -0.5px;">EcoCue</h1>
                            <p style="color: rgba(255, 255, 255, 0.85); margin: 12px 0 0 0; font-size: 14px; font-weight: 400;">Password Reset Request</p>
                          </td>
                        </tr>
                      </table>
                    </td>
                  </tr>
                  <!-- Body -->
                  <tr>
                    <td style="padding: 48px 40px;">
                      <h2 style="color: #2B4724; margin: 0 0 8px 0; font-size: 24px; font-weight: 600;">Reset Your Password</h2>
                      <p style="color: #5C8A78; margin: 0 0 32px 0; font-size: 16px; line-height: 1.5;">We received a request to reset your password. Click the button below to create a new one.</p>

                      <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                        <tr>
                          <td align="center" style="padding: 8px 0 32px 0;">
                            <a href="${link}" style="display: inline-block; background: linear-gradient(135deg, #3BB814 0%, #4CAF50 100%); color: #ffffff; text-decoration: none; padding: 16px 48px; border-radius: 50px; font-weight: 600; font-size: 16px; box-shadow: 0 4px 16px rgba(59, 184, 20, 0.3);">
                              Reset Password
                            </a>
                          </td>
                        </tr>
                      </table>

                      <p style="color: #9EBAAB; font-size: 13px; margin: 0 0 8px 0;">If the button doesn't work, copy and paste this link:</p>
                      <p style="background: #f8faf8; padding: 14px 16px; border-radius: 8px; word-break: break-all; font-size: 12px; color: #5C8A78; margin: 0 0 32px 0; font-family: 'Courier New', monospace; border: 1px solid #e8f2ed;">
                        ${link}
                      </p>

                      <div style="background: linear-gradient(135deg, #fff8f0 0%, #fff5eb 100%); border-radius: 12px; padding: 20px; border-left: 4px solid #E67E22;">
                        <p style="color: #2B4724; margin: 0 0 12px 0; font-size: 14px; font-weight: 600;">Security Notice</p>
                        <ul style="color: #5C8A78; margin: 0; padding-left: 20px; font-size: 13px; line-height: 1.8;">
                          <li>This link expires in 1 hour</li>
                          <li>If you didn't request this, ignore this email</li>
                          <li>Your password won't change until you click the link</li>
                        </ul>
                      </div>
                    </td>
                  </tr>
                  <!-- Footer -->
                  <tr>
                    <td style="background-color: #f8faf8; padding: 24px 40px; border-top: 1px solid #e8f2ed;">
                      <p style="color: #9EBAAB; font-size: 12px; margin: 0;">
                        Need help? Contact us at <a href="mailto:${process.env.ADMIN_SUPPORT_EMAIL}" style="color: #3BB814; text-decoration: none;">${process.env.ADMIN_SUPPORT_EMAIL}</a>
                      </p>
                    </td>
                  </tr>
                  <!-- Copyright -->
                  <tr>
                    <td style="padding: 20px 40px; text-align: center;">
                      <p style="color: #9EBAAB; font-size: 11px; margin: 0;">© 2025 EcoCue. All rights reserved.</p>
                    </td>
                  </tr>
                </table>
              </td>
            </tr>
          </table>
        </body>
        </html>
      `,
    };

    await transporter.sendMail(mailOptions);

    return sendSuccessResponse(
      res,
      200,
      "Password reset instructions have been sent to your email. Please check your inbox and spam folder."
    );
  } catch (error) {
    console.error("❌ Password reset failed:", error.message);

    if (error.code === "auth/user-not-found") {
      return sendSuccessResponse(
        res,
        200,
        "If an account with this email exists, a password reset link has been sent."
      );
    }

    next(error);
  }
};

export const refreshToken = async (req, res, next) => {
  try {
    const { refreshToken } = req.body;

    if (!refreshToken) {
      return sendErrorResponse(res, 400, "Refresh token is required.");
    }

    const { refreshAccessToken } = await import("../services/user.service.js");
    const tokens = await refreshAccessToken(refreshToken);

    // Compatibility: return both flat token fields and `data` wrapper
    // so older mobile clients (expecting flat) and newer clients (expecting `data`) both work.
    return res.status(200).json({
      success: true,
      message: "Token refreshed successfully!",
      timestamp: new Date().toISOString(),
      ...tokens,
      data: tokens,
    });
  } catch (error) {
    console.error("Token refresh failed:", error);

    if (error.message.includes("refresh failed")) {
      return sendErrorResponse(
        res,
        401,
        "Invalid or expired refresh token. Please log in again."
      );
    }

    next(error);
  }
};

/**
 * Resend verification email
 * @route POST /api/auth/resend-verification-email
 */
export const resendVerificationEmail = async (req, res) => {
  try {
    const { email } = req.body;

    if (!email) {
      return sendErrorResponse(res, 400, "Email is required.");
    }

    // Check if user exists
    const userRecord = await admin.auth().getUserByEmail(email);

    if (userRecord.emailVerified) {
      return sendErrorResponse(res, 400, "Email is already verified.");
    }

    // Get user data from Firestore to get name
    const userDoc = await admin
      .firestore()
      .collection("users")
      .doc(userRecord.uid)
      .get();

    const name = userDoc.exists ? userDoc.data().name : "User";

    // Firebase requires a valid continue URL even for mobile-only apps
    // Using app deep link or fallback to your app's main URL
    const continueUrl =
      process.env.FRONTEND_URL ||
      process.env.APP_DEEP_LINK_URL ||
      "https://ecohealth.app";

    // Generate new verification link
    const verificationLink = await admin
      .auth()
      .generateEmailVerificationLink(email, {
        url: continueUrl,
        handleCodeInApp: true,
      });

    // Send email
    await sendResendVerificationEmail(email, name, verificationLink);

    return sendSuccessResponse(
      res,
      200,
      "Verification email resent successfully! Please check your inbox."
    );
  } catch (error) {
    console.error("Resend verification error:", error);

    if (error.code === "auth/user-not-found") {
      return sendErrorResponse(res, 404, "User not found.");
    }

    return sendErrorResponse(res, 500, "Failed to resend verification email.");
  }
};

/**
 * Verify email after user clicks link
 * @route POST /api/auth/verify-email-complete
 */
export const verifyEmailComplete = async (req, res) => {
  try {
    const { uid } = req.user;

    // Check if email is verified in Firebase Auth
    const userRecord = await admin.auth().getUser(uid);

    if (!userRecord.emailVerified) {
      return sendErrorResponse(
        res,
        400,
        "Email is not verified yet. Please click the verification link in your email."
      );
    }

    // Update Firestore
    await updateEmailVerificationStatus(uid, true);

    // Send welcome email
    const userDoc = await admin.firestore().collection("users").doc(uid).get();
    const userData = userDoc.data();

    try {
      await sendWelcomeEmail(userData.email, userData.name);
    } catch (welcomeEmailError) {
      console.error("Error sending welcome email:", welcomeEmailError);
      // Don't fail verification if welcome email fails
    }

    return sendSuccessResponse(res, 200, "Email verified successfully! 🎉", {
      emailVerified: true,
      message: "Your account is now fully activated.",
    });
  } catch (error) {
    console.error("Email verification complete error:", error);
    return sendErrorResponse(
      res,
      500,
      "Failed to complete email verification."
    );
  }
};

export const logout = async (req, res) => {
  return sendSuccessResponse(
    res,
    200,
    "Logout successful! Please clear your local session data."
  );
};

/**
 * Delete user account permanently
 * @route DELETE /api/auth/delete-account
 * @access Private
 */
export const deleteAccount = async (req, res) => {
  try {
    const uid = req.user?.uid;
    const email = req.user?.email;

    if (!uid) {
      return sendErrorResponse(res, 401, "Unauthorized - User not found.");
    }

    console.log(`🗑️ Starting account deletion process for user: ${email}`);

    const db = admin.firestore();
    const bucket = admin.storage().bucket();

    // Step 1: Get user data
    const userRef = db.collection("users").doc(uid);
    const userDoc = await userRef.get();

    if (!userDoc.exists) {
      return sendErrorResponse(res, 404, "User not found.");
    }

    const userData = userDoc.data();

    // Step 2: Delete user's profile picture from Storage if exists
    if (userData?.profilePictureUrl) {
      try {
        const fileName = userData.profilePictureUrl.split("/").pop();
        const profilePicturePath = `profile_pictures/${uid}/${fileName}`;
        await bucket
          .file(profilePicturePath)
          .delete()
          .catch(() => {
            // File might not exist, continue
          });
        console.log(`📸 Profile picture deleted for user: ${email}`);
      } catch (storageError) {
        console.warn(
          `⚠️ Error deleting profile picture: ${storageError.message}`
        );
      }
    }

    // Step 3: Delete user's posts and associated media
    try {
      const postsSnapshot = await db
        .collection("posts")
        .where("userId", "==", uid)
        .get();

      const batch = db.batch();

      for (const postDoc of postsSnapshot.docs) {
        const postData = postDoc.data();

        // Delete post media if exists
        if (postData?.imageUrl) {
          try {
            const imagePath = `posts_images/${postData.postId}.jpg`;
            await bucket
              .file(imagePath)
              .delete()
              .catch(() => {});
          } catch (err) {
            console.warn(`⚠️ Error deleting post image: ${err.message}`);
          }
        }

        if (postData?.videoUrl) {
          try {
            const videoPath = `posts_videos/${postData.postId}.mp4`;
            await bucket
              .file(videoPath)
              .delete()
              .catch(() => {});
          } catch (err) {
            console.warn(`⚠️ Error deleting post video: ${err.message}`);
          }
        }

        // Delete post document
        batch.delete(postDoc.ref);
      }

      await batch.commit();
      console.log(
        `📝 Deleted ${postsSnapshot.docs.length} posts for user: ${email}`
      );
    } catch (postsError) {
      console.warn(`⚠️ Error deleting posts: ${postsError.message}`);
    }

    // Step 4: Delete user's subcollections
    const subcollections = ["gamification", "onboarding", "dailyLogs"];

    for (const subcollection of subcollections) {
      try {
        const snapshot = await db
          .collection("users")
          .doc(uid)
          .collection(subcollection)
          .get();
        const batch = db.batch();

        snapshot.docs.forEach((doc) => {
          batch.delete(doc.ref);
        });

        if (snapshot.docs.length > 0) {
          await batch.commit();
          console.log(
            `📊 Deleted ${snapshot.docs.length} ${subcollection} documents for user: ${email}`
          );
        }
      } catch (error) {
        console.warn(`⚠️ Error deleting ${subcollection}: ${error.message}`);
      }
    }

    // Step 5: Delete user document from Firestore
    await userRef.delete();
    console.log(`👤 User document deleted for: ${email}`);

    // Step 6: Delete user from Firebase Authentication
    try {
      await admin.auth().deleteUser(uid);
      console.log(`🔐 Firebase Auth user deleted for: ${email}`);
    } catch (authError) {
      console.warn(
        `⚠️ Error deleting Firebase Auth user: ${authError.message}`
      );
      // Continue even if auth deletion fails
    }

    // Step 7: Send account deletion confirmation email
    try {
      const transporter = nodemailer.createTransport({
        service: "gmail",
        auth: {
          user: process.env.GMAIL_USER,
          pass: process.env.GMAIL_PASS,
        },
      });

      const mailOptions = {
        from: `"EcoCue" <${process.env.GMAIL_USER}>`,
        to: email,
        subject: "Account Deleted - EcoCue",
        html: `
          <!DOCTYPE html>
          <html>
          <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
          </head>
          <body style="margin: 0; padding: 0; background-color: #f4f7f4; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;">
            <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color: #f4f7f4; padding: 40px 20px;">
              <tr>
                <td align="center">
                  <table role="presentation" width="600" cellspacing="0" cellpadding="0" style="max-width: 600px; background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 24px rgba(43, 71, 36, 0.08);">
                    <!-- Header -->
                    <tr>
                      <td style="background: linear-gradient(135deg, #5C8A78 0%, #2B4724 100%); padding: 40px 40px; text-align: center;">
                        <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                          <tr>
                            <td align="center">
                              <h1 style="color: #ffffff; margin: 0; font-size: 32px; font-weight: 700; letter-spacing: -0.5px;">EcoCue</h1>
                              <p style="color: rgba(255, 255, 255, 0.85); margin: 12px 0 0 0; font-size: 14px; font-weight: 400;">Account Deleted</p>
                            </td>
                          </tr>
                        </table>
                      </td>
                    </tr>
                    <!-- Body -->
                    <tr>
                      <td style="padding: 48px 40px;">
                        <h2 style="color: #2B4724; margin: 0 0 8px 0; font-size: 24px; font-weight: 600;">Goodbye, ${userData.name || "User"}</h2>
                        <p style="color: #5C8A78; margin: 0 0 32px 0; font-size: 16px; line-height: 1.5;">Your EcoCue account has been successfully deleted. All your data has been permanently removed from our servers.</p>

                        <div style="background: #f8faf8; border-radius: 12px; padding: 24px; margin-bottom: 32px; border-left: 4px solid #5C8A78;">
                          <p style="color: #2B4724; margin: 0 0 16px 0; font-size: 15px; font-weight: 600;">What was deleted:</p>
                          <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                            <tr>
                              <td style="padding: 6px 0; color: #5C8A78; font-size: 14px;">
                                <span style="margin-right: 8px;">•</span> Profile information and pictures
                              </td>
                            </tr>
                            <tr>
                              <td style="padding: 6px 0; color: #5C8A78; font-size: 14px;">
                                <span style="margin-right: 8px;">•</span> All posts and media files
                              </td>
                            </tr>
                            <tr>
                              <td style="padding: 6px 0; color: #5C8A78; font-size: 14px;">
                                <span style="margin-right: 8px;">•</span> Activity logs and daily records
                              </td>
                            </tr>
                            <tr>
                              <td style="padding: 6px 0; color: #5C8A78; font-size: 14px;">
                                <span style="margin-right: 8px;">•</span> Gamification data and badges
                              </td>
                            </tr>
                            <tr>
                              <td style="padding: 6px 0; color: #5C8A78; font-size: 14px;">
                                <span style="margin-right: 8px;">•</span> Onboarding responses
                              </td>
                            </tr>
                          </table>
                        </div>

                        <div style="background: linear-gradient(135deg, #f0f7ec 0%, #e8f5e0 100%); border-radius: 12px; padding: 24px; text-align: center;">
                          <p style="color: #2B4724; margin: 0; font-size: 15px; line-height: 1.6;">
                            Thank you for being part of our eco-conscious community. We hope to see you again someday.
                          </p>
                        </div>
                      </td>
                    </tr>
                    <!-- Footer -->
                    <tr>
                      <td style="background-color: #f8faf8; padding: 24px 40px; border-top: 1px solid #e8f2ed;">
                        <p style="color: #9EBAAB; font-size: 12px; margin: 0;">
                          Questions? Reach out to our support team anytime.
                        </p>
                      </td>
                    </tr>
                    <!-- Copyright -->
                    <tr>
                      <td style="padding: 20px 40px; text-align: center;">
                        <p style="color: #9EBAAB; font-size: 11px; margin: 0;">© 2025 EcoCue. All rights reserved.</p>
                      </td>
                    </tr>
                  </table>
                </td>
              </tr>
            </table>
          </body>
          </html>
        `,
      };

      await transporter.sendMail(mailOptions);
      console.log(`📧 Account deletion confirmation email sent to: ${email}`);
    } catch (emailError) {
      console.warn(
        `⚠️ Error sending deletion confirmation email: ${emailError.message}`
      );
      // Don't fail the deletion if email fails
    }

    return sendSuccessResponse(res, 200, "Account deleted successfully! 👋", {
      message:
        "Your account and all associated data have been permanently deleted.",
      email,
      deletedAt: new Date().toISOString(),
    });
  } catch (error) {
    console.error("Delete account error:", error);
    return sendErrorResponse(
      res,
      500,
      "Failed to delete account. Please try again later."
    );
  }
};
