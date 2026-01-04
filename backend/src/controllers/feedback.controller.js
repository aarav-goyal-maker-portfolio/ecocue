import { db, bucket, admin } from "../config/firebase.js";
import { v4 as uuidv4 } from "uuid";
import sharp from "sharp";

// Utility to compress and upload feedback screenshot to Firebase Storage
const uploadFeedbackImage = async (fileBuffer, feedbackId) => {
  try {
    // Compress image using sharp
    const compressedBuffer = await sharp(fileBuffer)
      .resize(1920, 1080, {
        fit: "inside",
        withoutEnlargement: true,
      })
      .jpeg({
        quality: 85,
        progressive: true,
      })
      .toBuffer();

    const file = bucket.file(`feedback_screenshots/${feedbackId}.jpg`);
    await file.save(compressedBuffer, {
      metadata: { contentType: "image/jpeg" },
      public: true,
      validation: "md5",
    });

    return `https://storage.googleapis.com/${bucket.name}/feedback_screenshots/${feedbackId}.jpg`;
  } catch (error) {
    console.error("Feedback image compression/upload error:", error);
    throw error;
  }
};

// Submit feedback
export const submitFeedback = async (req, res) => {
  try {
    const { feedback } = req.body;
    const { uid, name, email } = req.user;

    if (!feedback || feedback.trim().length === 0) {
      return res.status(400).json({
        success: false,
        message: "Feedback content is required",
      });
    }

    if (feedback.length > 2000) {
      return res.status(400).json({
        success: false,
        message: "Feedback content exceeds 2000 character limit",
      });
    }

    const feedbackId = uuidv4();
    let screenshotUrl = null;

    // Handle screenshot upload if provided
    if (req.file) {
      try {
        // Check file size (max 10MB)
        if (req.file.buffer.length > 10 * 1024 * 1024) {
          return res.status(400).json({
            success: false,
            message: "Screenshot size exceeds 10MB limit",
          });
        }

        screenshotUrl = await uploadFeedbackImage(req.file.buffer, feedbackId);
      } catch (uploadError) {
        console.error("Screenshot upload error:", uploadError);
        // Continue without screenshot - don't fail the entire submission
      }
    }

    // Create feedback document
    const feedbackData = {
      feedbackId,
      userId: uid,
      userName: name || "Anonymous",
      userEmail: email || null,
      feedback: feedback.trim(),
      screenshotUrl,
      status: "new", // new, reviewed, resolved
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      platform: req.body.platform || "unknown",
      appVersion: req.body.appVersion || "unknown",
    };

    await db.collection("feedback").doc(feedbackId).set(feedbackData);

    console.log(`✅ Feedback submitted by user ${uid}: ${feedbackId}`);

    return res.status(201).json({
      success: true,
      message: "Thank you for your feedback! We appreciate your input.",
      data: {
        feedbackId,
        hasScreenshot: !!screenshotUrl,
      },
    });
  } catch (error) {
    console.error("submitFeedback error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to submit feedback. Please try again.",
    });
  }
};

// Get FAQs
export const getFAQs = async (req, res) => {
  try {
    // Static FAQs - can be moved to database later if needed
    const faqs = [
      {
        id: "1",
        question: "How is my carbon footprint calculated?",
        answer:
          "Your carbon footprint is calculated based on the daily activities you log, including transportation, food consumption, energy usage, and shopping habits. We use scientifically-backed emission factors to estimate the CO2 equivalent for each activity.",
      },
      {
        id: "2",
        question: "What are EcoPoints and how do I earn them?",
        answer:
          "EcoPoints are rewards you earn for sustainable actions. You can earn points by completing daily logs, participating in challenges, achieving streaks, and reducing your carbon footprint. Points can be tracked on your profile and leaderboard.",
      },
      {
        id: "3",
        question: "How do I track my progress over time?",
        answer:
          "Visit the Track section in the app to see your carbon footprint trends over days, weeks, and months. You can view detailed breakdowns by category and compare your progress to community averages.",
      },
      {
        id: "4",
        question: "Can I edit or delete my daily log entries?",
        answer:
          "Yes! You can edit today's log entries by going to the Daily Log section and tapping on the entry you want to modify. Past entries become read-only after 24 hours to maintain data integrity.",
      },
      {
        id: "5",
        question: "How do challenges work?",
        answer:
          "Challenges are community-wide or personal goals designed to help you reduce your environmental impact. Join active challenges from the Challenges section, complete the required actions, and earn bonus EcoPoints and badges.",
      },
      {
        id: "6",
        question: "Is my data private and secure?",
        answer:
          "Absolutely! Your personal data is encrypted and stored securely. We never share individual data with third parties. Only aggregated, anonymized statistics may be used to improve our services and for community comparisons.",
      },
      {
        id: "7",
        question: "How can I delete my account?",
        answer:
          "To delete your account, go to Settings > Account > Delete Account. This will permanently remove all your data from our servers. Please note this action cannot be undone.",
      },
      {
        id: "8",
        question: "Why are my daily tips not updating?",
        answer:
          "AI-powered tips are generated based on your recent activity patterns. Make sure you're logging your daily activities regularly. Tips refresh daily and are personalized to your habits and goals.",
      },
    ];

    return res.status(200).json({
      success: true,
      message: "FAQs retrieved successfully",
      data: {
        faqs,
        count: faqs.length,
      },
    });
  } catch (error) {
    console.error("getFAQs error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to retrieve FAQs",
    });
  }
};
