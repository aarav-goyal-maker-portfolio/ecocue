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
    const { email, password, name, age, gender, role, country, referredBy } =
      req.body;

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

      // Prevent self-referral
      if (referrerData.uid === email) {
        return sendErrorResponse(res, 400, "You cannot refer yourself.");
      }

      isNewReferral = true;
    }

    // Default role to "user" if not provided, only allow "admin" for specific emails
    const userRole = role === "admin" && isAdminEmail(email) ? "admin" : "user";
    console.log(
      `🔑 Role assignment: requested="${role}", email="${email}", isAdminEmail="${isAdminEmail(
        email
      )}", finalRole="${userRole}"`
    );

    // Generate unique referral code
    const referralCode = generateReferralCode(name, email);

    // Get timezone based on country
    const timezone = getTimezoneByCountry(country);

    const user = await createUser(
      email,
      password,
      name,
      age,
      gender,
      userRole,
      country || "India",
      timezone,
      referralCode,
      referredBy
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
  console.log(
    `🔍 Checking if ${email} is admin email:`,
    adminEmails.includes(email)
  );
  return adminEmails.includes(email);
};

export const login = async (req, res, next) => {
  try {
    const { email, password } = req.body;

    const userExists = await checkUserExists(email);
    if (!userExists) {
      return sendErrorResponse(
        res,
        404,
        "No account found with this email address. Please sign up first."
      );
    }

    // Check if email is verified
    const userRecord = await admin.auth().getUser(userExists.uid);
    if (!userRecord.emailVerified) {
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

    const profileComplete = !!(
      user.name &&
      user.age &&
      user.gender &&
      user.profilePictureUrl
    );

    return sendSuccessResponse(res, 200, "Login successful!", {
      accessToken: access_Token,
      refreshToken: refresh_Token,
      user: {
        uid: user.uid,
        email: user.email,
        name: user.name,
        age: user.age,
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
    const decoded = jwt.decode(idToken); // bina verify kiye decode karta hai
    if (decoded && decoded.email) {
      console.log("Decoded email from ID token:", decoded.email);
      return decoded.email;
    } else {
      return null; // email nahi mila token me
    }
  } catch (err) {
    console.error("Failed to decode token:", err);
    return null;
  }
};

export const socialLogin = async (req, res, next) => {
  try {
    const { idToken, photoUrl, displayName } = req.body;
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

    console.log("Is userQuery empty?", userQuery.empty);
    console.log("Google photoUrl:", photoUrl);
    console.log("Google displayName:", displayName);

    let userDoc;
    let isNewUser = false;

    if (userQuery.empty) {
      isNewUser = true;
      console.log("Creating new user with email:", email);

      // First, try to get existing Firebase Auth user (may exist from client-side sign-in)
      let firebaseUser;
      try {
        firebaseUser = await admin.auth().getUserByEmail(email);
        console.log("Found existing Firebase Auth user:", firebaseUser.uid);
      } catch (authError) {
        // User doesn't exist in Firebase Auth, create new one
        if (authError.code === 'auth/user-not-found') {
          console.log("Creating new Firebase Auth user");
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

      const newUser = {
        uid: firebaseUser.uid,
        email,
        name: displayName || firebaseUser.displayName || email.split("@")[0],
        role: "user",
        profilePictureUrl: photoUrl || firebaseUser.photoURL || null,
        profileComplete: false, // New users need to complete their profile
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        lastUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
      };

      console.log("Creating new user in Firestore:", newUser);
      await usersRef.doc(firebaseUser.uid).set(newUser);
      userDoc = newUser;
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
        console.log("Updated user profile picture from Google");
      }

      // Update name from Google if user doesn't have one
      if (displayName && (!userDoc.name || userDoc.name === email.split("@")[0])) {
        await userRef.update({
          name: displayName,
          lastUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        userDoc.name = displayName;
        console.log("Updated user name from Google");
      }
    }

    // Calculate profile complete status based on required fields
    const profileComplete = !!(
      userDoc.name &&
      userDoc.age &&
      userDoc.gender &&
      userDoc.country
    );

    console.log("Profile complete check:", {
      name: userDoc.name,
      age: userDoc.age,
      gender: userDoc.gender,
      country: userDoc.country,
      profileComplete,
    });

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
        age: userDoc.age,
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
      from: `" EcoCue Team" <${process.env.GMAIL_USER}>`,
      to: email,
      subject: "🔐 Password Reset Request -  EcoCue",
      html: `
        <div style="font-family: Arial, sans-serif; max-width: 600px; margin: auto; border: 1px solid #eee; padding: 20px; border-radius: 10px;">
          <h2 style="color: #28a745;">Reset Your Password -  EcoCue</h2>
          <p>Hello,</p>
          <p>We received a request to reset the password for your  EcoCue account. Please click the button below to reset your password:</p>
          
          <div style="text-align: center; margin: 20px 0;">
            <a href="${link}" style="padding: 12px 20px; background-color: #28a745; color: white; text-decoration: none; border-radius: 5px;">Reset Password</a>
          </div>

          <p>If the button doesn't work, copy and paste this link into your browser:</p>
          <p style="word-break: break-all;">${link}</p>

          <hr style="margin: 30px 0;" />

          <p><strong>Security Notice:</strong></p>
          <ul>
            <li>This link will expire in 1 hour for security purposes</li>
            <li>If you didn't request this password reset, please ignore this email</li>
            <li>Your password will remain unchanged unless you click the link above</li>
          </ul>

          <p>If you need help, contact the  EcoCue support team at <a href="mailto:${process.env.ADMIN_SUPPORT_EMAIL}">${process.env.ADMIN_SUPPORT_EMAIL}</a>.</p>

          <p>Best regards,<br/>The  EcoCue Team</p>
        </div>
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

    return sendSuccessResponse(
      res,
      200,
      "Token refreshed successfully!",
      tokens
    );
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
          user: process.env.EMAIL_USER,
          pass: process.env.EMAIL_PASSWORD,
        },
      });

      const mailOptions = {
        from: process.env.EMAIL_USER,
        to: email,
        subject: "Account Deletion Confirmation -  EcoCue",
        html: `
          <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
            <div style="background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); padding: 30px; text-align: center; border-radius: 10px 10px 0 0;">
              <h1 style="color: white; margin: 0;">Account Deleted</h1>
            </div>
            <div style="padding: 30px; background: #f5f5f5;">
              <p style="color: #333; font-size: 16px;">Hi ${
                userData.name || "User"
              },</p>
              <p style="color: #666; line-height: 1.6;">
                Your  EcoCue account has been successfully deleted. All your data, including profile information, posts, and activity logs have been permanently removed from our servers.
              </p>
              <div style="background: white; padding: 20px; border-radius: 5px; margin: 20px 0; border-left: 4px solid #667eea;">
                <p style="margin: 0; color: #333;"><strong>What was deleted:</strong></p>
                <ul style="color: #666; margin: 10px 0;">
                  <li>Profile information and pictures</li>
                  <li>All posts and media files</li>
                  <li>Activity logs and daily records</li>
                  <li>Gamification data</li>
                  <li>Onboarding responses</li>
                </ul>
              </div>
              <p style="color: #666; line-height: 1.6;">
                If you have any questions or concerns, please don't hesitate to reach out to our support team.
              </p>
              <p style="color: #999; font-size: 12px; margin-top: 30px;">
                Best regards,<br>
                The  EcoCue Team
              </p>
            </div>
          </div>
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
