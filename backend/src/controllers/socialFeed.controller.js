import { db, bucket, admin } from "../config/firebase.js";
import { v4 as uuidv4 } from "uuid";
import sharp from "sharp";
import ffmpeg from "fluent-ffmpeg";
import ffmpegStatic from "ffmpeg-static";
import { promisify } from "util";
import { writeFile, unlink } from "fs";
import path from "path";
import os from "os";
import { moderateContent, validateReport } from "../services/moderation.service.js";
import { updateGamificationAfterPost } from "./gamification.controller.js";

// Set ffmpeg path
ffmpeg.setFfmpegPath(ffmpegStatic);

const writeFileAsync = promisify(writeFile);
const unlinkAsync = promisify(unlink);

// Utility to compress and upload image to Firebase Storage
const uploadImage = async (fileBuffer, postId, mimeType) => {
  try {
    // Compress image using sharp
    const compressedBuffer = await sharp(fileBuffer)
      .resize(1080, 1080, {
        fit: "inside",
        withoutEnlargement: true,
      })
      .jpeg({
        quality: 80,
        progressive: true,
      })
      .toBuffer();

    const file = bucket.file(`posts_images/${postId}.jpg`);
    await file.save(compressedBuffer, {
      metadata: { contentType: "image/jpeg" },
      public: true,
      validation: "md5",
    });

    return `https://storage.googleapis.com/${bucket.name}/posts_images/${postId}.jpg`;
  } catch (error) {
    console.error("Image compression/upload error:", error);
    throw error;
  }
};

// Utility to compress and upload comment image to Firebase Storage
const uploadCommentImage = async (fileBuffer, commentId, mimeType) => {
  try {
    // Check file size (max 10MB for comments)
    if (fileBuffer.length > 10 * 1024 * 1024) {
      throw new Error("Image size exceeds 10MB limit for comments");
    }

    // Compress image using sharp
    const compressedBuffer = await sharp(fileBuffer)
      .resize(800, 800, {
        fit: "inside",
        withoutEnlargement: true,
      })
      .jpeg({
        quality: 75,
        progressive: true,
      })
      .toBuffer();

    const file = bucket.file(`comment_images/${commentId}.jpg`);
    await file.save(compressedBuffer, {
      metadata: { contentType: "image/jpeg" },
      public: true,
      validation: "md5",
    });

    return `https://storage.googleapis.com/${bucket.name}/comment_images/${commentId}.jpg`;
  } catch (error) {
    console.error("Comment image compression/upload error:", error);
    throw error;
  }
};

// Utility to compress and upload video to Firebase Storage
const uploadVideo = async (fileBuffer, postId, originalMimeType) => {
  const tempDir = os.tmpdir();
  const inputPath = path.join(tempDir, `${postId}_input.mp4`);
  const outputPath = path.join(tempDir, `${postId}_compressed.mp4`);

  try {
    // Write buffer to temporary file
    await writeFileAsync(inputPath, fileBuffer);

    // Compress video using ffmpeg
    await new Promise((resolve, reject) => {
      ffmpeg(inputPath)
        .videoCodec("libx264")
        .audioCodec("aac")
        .size("720x?") // Max width 720px, maintain aspect ratio
        .videoBitrate("1000k") // 1 Mbps
        .audioBitrate("128k")
        .duration(30) // Limit to 30 seconds
        .format("mp4")
        .on("end", resolve)
        .on("error", reject)
        .save(outputPath);
    });

    // Read compressed video file
    const { readFile } = await import("fs/promises");
    const compressedBuffer = await readFile(outputPath);

    // Upload to Firebase Storage
    const file = bucket.file(`posts_videos/${postId}.mp4`);
    await file.save(compressedBuffer, {
      metadata: { contentType: "video/mp4" },
      public: true,
      validation: "md5",
    });

    // Clean up temporary files
    await Promise.all([
      unlinkAsync(inputPath).catch(console.warn),
      unlinkAsync(outputPath).catch(console.warn),
    ]);

    return `https://storage.googleapis.com/${bucket.name}/posts_videos/${postId}.mp4`;
  } catch (error) {
    // Clean up temporary files on error
    await Promise.all([
      unlinkAsync(inputPath).catch(() => {}),
      unlinkAsync(outputPath).catch(() => {}),
    ]);
    console.error("Video compression/upload error:", error);
    throw error;
  }
};

// Utility to handle media upload (image or video)
const uploadMedia = async (file, postId) => {
  const { buffer, mimetype } = file;

  // Check file size (max 50MB)
  if (buffer.length > 50 * 1024 * 1024) {
    throw new Error("File size exceeds 50MB limit");
  }

  if (mimetype.startsWith("image/")) {
    return {
      url: await uploadImage(buffer, postId, mimetype),
      type: "image",
    };
  } else if (mimetype.startsWith("video/")) {
    return {
      url: await uploadVideo(buffer, postId, mimetype),
      type: "video",
    };
  } else {
    throw new Error(
      "Unsupported file type. Only images and videos are allowed."
    );
  }
};

// Create a new post
export const createPost = async (req, res) => {
  try {
    const { textContent, communityId } = req.body;
    const { uid, name, profilePictureUrl } = req.user;

    if (!textContent || textContent.length > 500) {
      return res
        .status(400)
        .json({ message: "Text content required (max 500 chars)" });
    }

    // Moderate content before creating post
    const moderationResult = moderateContent(textContent, 'post');
    if (!moderationResult.isAllowed) {
      return res.status(400).json({
        message: moderationResult.reason,
        categories: moderationResult.flaggedCategories,
        moderated: true,
      });
    }

    const postId = uuidv4();
    let mediaUrl = null;
    let mediaType = null;

    if (req.file) {
      try {
        const mediaResult = await uploadMedia(req.file, postId);
        mediaUrl = mediaResult.url;
        mediaType = mediaResult.type;
      } catch (uploadError) {
        console.error("Media upload error:", uploadError);
        return res.status(400).json({
          message: uploadError.message || "Failed to upload media",
        });
      }
    }

    // Create post data, filtering out undefined values
    const postData = {
      postId,
      userId: uid,
      textContent,
      createdAt: new Date(),
      likesCount: 0,
      commentsCount: 0,
      sharesCount: 0,
      likedBy: [],
      communityId: communityId || null, // null = global feed
    };

    // Only add fields that are not undefined
    if (name !== undefined) postData.userName = name;
    if (profilePictureUrl !== undefined)
      postData.userProfilePictureUrl = profilePictureUrl;
    if (mediaUrl !== null) {
      if (mediaType === "image") {
        postData.imageUrl = mediaUrl;
      } else if (mediaType === "video") {
        postData.videoUrl = mediaUrl;
      }
      postData.mediaType = mediaType;
    }

    await db.collection("posts").doc(postId).set(postData);

    // Update gamification for post creation
    let gamificationResult = null;
    try {
      gamificationResult = await updateGamificationAfterPost(uid);
    } catch (gamificationError) {
      console.error("Gamification update error:", gamificationError);
      // Don't fail post creation if gamification fails
    }

    const response = {
      message: "Post created successfully",
      post: postData,
    };

    // Include gamification block if available
    if (gamificationResult) {
      response.gamification = gamificationResult;
    }

    return res.status(201).json(response);
  } catch (error) {
    console.error("createPost error:", error);
    res.status(500).json({ message: "Failed to create post" });
  }
};

export const SplashPost = async (req, res) => {
  try {
    // Splash posts are public - user info is optional
    const { uid, name, profilePictureUrl } = req.user || {};

    const postId = uuidv4();
    let mediaUrl = null;
    let mediaType = null;

    if (req.file) {
      try {
        const mediaResult = await uploadMedia(req.file, postId);
        mediaUrl = mediaResult.url;
        mediaType = mediaResult.type;
      } catch (uploadError) {
        console.error("Media upload error:", uploadError);
        return res.status(400).json({
          message: uploadError.message || "Failed to upload media",
        });
      }
    }

    // Create post data, filtering out undefined values
    const postData = {
      postId,
      createdAt: new Date(),
      likedBy: [],
    };

    // Only add fields that are not undefined
    if (name !== undefined) postData.userName = name;
    if (profilePictureUrl !== undefined)
      postData.userProfilePictureUrl = profilePictureUrl;
    if (mediaUrl !== null) {
      if (mediaType === "image") {
        postData.imageUrl = mediaUrl;
      } else if (mediaType === "video") {
        postData.videoUrl = mediaUrl;
      }
      postData.mediaType = mediaType;
    }

    // Delete all previous splash posts before creating new one
    try {
      const previousPosts = await db.collection("splash").get();
      const deletePromises = [];

      previousPosts.forEach((doc) => {
        const prevPostData = doc.data();
        // Delete media from Firebase Storage if it exists
        if (prevPostData.imageUrl) {
          const imagePath = `posts_images/${prevPostData.postId}.jpg`;
          deletePromises.push(
            bucket
              .file(imagePath)
              .delete()
              .catch((err) => {
                console.warn(
                  `Could not delete image ${imagePath}:`,
                  err.message
                );
              })
          );
        }
        if (prevPostData.videoUrl) {
          const videoPath = `posts_videos/${prevPostData.postId}.mp4`;
          deletePromises.push(
            bucket
              .file(videoPath)
              .delete()
              .catch((err) => {
                console.warn(
                  `Could not delete video ${videoPath}:`,
                  err.message
                );
              })
          );
        }
        // Delete document from Firestore
        deletePromises.push(db.collection("splash").doc(doc.id).delete());
      });

      await Promise.all(deletePromises);
    } catch (deleteError) {
      console.warn("Error deleting previous splash posts:", deleteError);
      // Continue with creating new post even if deletion fails
    }

    // Create the new splash post
    await db.collection("splash").doc(postId).set(postData);
    return res.status(201).json({
      message: "Post created successfully",
      post: postData,
    });
  } catch (error) {
    console.error("createPost error:", error);
    res.status(500).json({ message: "Failed to create post" });
  }
};

export const OnboardingPost = async (req, res) => {
  try {
    // Splash posts are public - user info is optional
    const { uid, name, profilePictureUrl } = req.user || {};

    const postId = uuidv4();
    let mediaUrl = null;
    let mediaType = null;

    if (req.file) {
      try {
        const mediaResult = await uploadMedia(req.file, postId);
        mediaUrl = mediaResult.url;
        mediaType = mediaResult.type;
      } catch (uploadError) {
        console.error("Media upload error:", uploadError);
        return res.status(400).json({
          message: uploadError.message || "Failed to upload media",
        });
      }
    }

    // Create post data, filtering out undefined values
    const postData = {
      postId,
      createdAt: new Date(),
      likedBy: [],
    };

    // Only add fields that are not undefined
    if (name !== undefined) postData.userName = name;
    if (profilePictureUrl !== undefined)
      postData.userProfilePictureUrl = profilePictureUrl;
    if (mediaUrl !== null) {
      if (mediaType === "image") {
        postData.imageUrl = mediaUrl;
      } else if (mediaType === "video") {
        postData.videoUrl = mediaUrl;
      }
      postData.mediaType = mediaType;
    }

    // Delete all previous onboarding posts before creating new one
    try {
      const previousPosts = await db.collection("onboarding").get();
      const deletePromises = [];

      previousPosts.forEach((doc) => {
        const prevPostData = doc.data();
        // Delete media from Firebase Storage if it exists
        if (prevPostData.imageUrl) {
          const imagePath = `posts_images/${prevPostData.postId}.jpg`;
          deletePromises.push(
            bucket
              .file(imagePath)
              .delete()
              .catch((err) => {
                console.warn(
                  `Could not delete image ${imagePath}:`,
                  err.message
                );
              })
          );
        }
        if (prevPostData.videoUrl) {
          const videoPath = `posts_videos/${prevPostData.postId}.mp4`;
          deletePromises.push(
            bucket
              .file(videoPath)
              .delete()
              .catch((err) => {
                console.warn(
                  `Could not delete video ${videoPath}:`,
                  err.message
                );
              })
          );
        }
        // Delete document from Firestore
        deletePromises.push(db.collection("onboarding").doc(doc.id).delete());
      });

      await Promise.all(deletePromises);
    } catch (deleteError) {
      console.warn("Error deleting previous onboarding posts:", deleteError);
      // Continue with creating new post even if deletion fails
    }

    // Create the new onboarding post
    await db.collection("onboarding").doc(postId).set(postData);
    return res.status(201).json({
      message: "Post created successfully",
      post: postData,
    });
  } catch (error) {
    console.error("createPost error:", error);
    res.status(500).json({ message: "Failed to create post" });
  }
};

/**
 * Get splash posts with pagination
 * @route GET /api/feed/splash
 */
export const getSplashPosts = async (req, res) => {
  try {
    const { limit = 10, lastPostId } = req.query;
    const pageLimit = Math.min(parseInt(limit) || 10, 50); // Cap at 50

    // Query all splash posts (simple approach that works without indexes)
    let query = db.collection("splash");

    const snapshot = await query.get();

    if (snapshot.empty) {
      return res.status(200).json({
        success: true,
        message: "Splash posts retrieved successfully",
        data: {
          posts: [],
          hasMore: false,
          lastPostId: null,
          count: 0,
        },
      });
    }

    const allPosts = [];

    // Convert all posts and sort by createdAt in descending order
    snapshot.forEach((doc) => {
      const data = doc.data();
      // Convert Firestore timestamp to ISO string if it exists
      const createdAt =
        data.createdAt?.toDate?.() || data.createdAt || new Date();

      allPosts.push({
        postId: doc.id,
        ...data,
        createdAt:
          createdAt instanceof Date ? createdAt.toISOString() : createdAt,
      });
    });

    // Sort by createdAt in descending order (newest first)
    allPosts.sort((a, b) => {
      const timeA = new Date(a.createdAt).getTime();
      const timeB = new Date(b.createdAt).getTime();
      return timeB - timeA; // Descending order
    });

    // Handle pagination
    let startIndex = 0;
    if (lastPostId) {
      startIndex = allPosts.findIndex((post) => post.postId === lastPostId) + 1;
    }

    const posts = allPosts.slice(startIndex, startIndex + pageLimit);
    const hasMore = startIndex + pageLimit < allPosts.length;
    const lastPost = posts[posts.length - 1];

    return res.status(200).json({
      success: true,
      message: "Splash posts retrieved successfully",
      data: {
        posts,
        hasMore,
        lastPostId: lastPost ? lastPost.postId : null,
        count: posts.length,
      },
    });
  } catch (error) {
    console.error("getSplashPosts error:", error);
    res.status(500).json({
      success: false,
      message: "Failed to retrieve splash posts",
      error: error.message,
    });
  }
};

export const getOnboardingPosts = async (req, res) => {
  try {
    const { limit = 10, lastPostId } = req.query;
    const pageLimit = Math.min(parseInt(limit) || 10, 50); // Cap at 50

    // Query all onboarding posts (simple approach that works without indexes)
    let query = db.collection("onboarding");

    const snapshot = await query.get();

    if (snapshot.empty) {
      return res.status(200).json({
        success: true,
        message: "Onboarding posts retrieved successfully",
        data: {
          posts: [],
          hasMore: false,
          lastPostId: null,
          count: 0,
        },
      });
    }

    const allPosts = [];

    // Convert all posts and sort by createdAt in descending order
    snapshot.forEach((doc) => {
      const data = doc.data();
      // Convert Firestore timestamp to ISO string if it exists
      const createdAt =
        data.createdAt?.toDate?.() || data.createdAt || new Date();

      allPosts.push({
        postId: doc.id,
        ...data,
        createdAt:
          createdAt instanceof Date ? createdAt.toISOString() : createdAt,
      });
    });

    // Sort by createdAt in descending order (newest first)
    allPosts.sort((a, b) => {
      const timeA = new Date(a.createdAt).getTime();
      const timeB = new Date(b.createdAt).getTime();
      return timeB - timeA; // Descending order
    });

    // Handle pagination
    let startIndex = 0;
    if (lastPostId) {
      startIndex = allPosts.findIndex((post) => post.postId === lastPostId) + 1;
    }

    const posts = allPosts.slice(startIndex, startIndex + pageLimit);
    const hasMore = startIndex + pageLimit < allPosts.length;
    const lastPost = posts[posts.length - 1];

    return res.status(200).json({
      success: true,
      message: "Onboarding posts retrieved successfully",
      data: {
        posts,
        hasMore,
        lastPostId: lastPost ? lastPost.postId : null,
        count: posts.length,
      },
    });
  } catch (error) {
    console.error("getSplashPosts error:", error);
    res.status(500).json({
      success: false,
      message: "Failed to retrieve splash posts",
      error: error.message,
    });
  }
};

// Like or Unlike a post
export const toggleLike = async (req, res) => {
  try {
    const { postId } = req.params;
    const { uid } = req.user;

    const postRef = db.collection("posts").doc(postId);
    const postSnap = await postRef.get();

    if (!postSnap.exists)
      return res.status(404).json({ message: "Post not found" });

    const postData = postSnap.data();
    const likedBy = postData.likedBy || [];

    let update = {};
    if (likedBy.includes(uid)) {
      update = {
        likesCount: postData.likesCount - 1,
        likedBy: likedBy.filter((id) => id !== uid),
      };
    } else {
      update = {
        likesCount: postData.likesCount + 1,
        likedBy: [...likedBy, uid],
      };
    }

    await postRef.update(update);
    return res.status(200).json({ message: "Post like toggled" });
  } catch (error) {
    console.error("toggleLike error:", error);
    res.status(500).json({ message: "Failed to toggle like" });
  }
};

// Track share on a post
export const trackShare = async (req, res) => {
  try {
    const { postId } = req.params;

    const postRef = db.collection("posts").doc(postId);
    const postDoc = await postRef.get();

    if (!postDoc.exists) {
      return res.status(404).json({ message: "Post not found" });
    }

    // Increment share count
    await postRef.update({
      sharesCount: admin.firestore.FieldValue.increment(1),
    });

    const updatedDoc = await postRef.get();
    const newSharesCount = updatedDoc.data().sharesCount || 1;

    return res.status(200).json({
      message: "Share tracked successfully",
      sharesCount: newSharesCount
    });
  } catch (error) {
    console.error("trackShare error:", error);
    res.status(500).json({ message: "Failed to track share" });
  }
};

// Comment on a post
export const addComment = async (req, res) => {
  try {
    const { postId } = req.params;
    const { textContent } = req.body;
    const { uid, name, profilePictureUrl } = req.user;

    if (!textContent)
      return res.status(400).json({ message: "Comment content required" });

    // Moderate content before creating comment
    const moderationResult = moderateContent(textContent, 'comment');
    if (!moderationResult.isAllowed) {
      return res.status(400).json({
        message: moderationResult.reason,
        categories: moderationResult.flaggedCategories,
        moderated: true,
      });
    }

    const commentId = uuidv4();

    // Create comment data, filtering out undefined values
    const commentData = {
      commentId,
      userId: uid,
      textContent,
      createdAt: new Date(),
    };

    // Only add fields that are not undefined
    if (name !== undefined) commentData.userName = name;
    if (profilePictureUrl !== undefined)
      commentData.userProfilePictureUrl = profilePictureUrl;

    const commentRef = db
      .collection("posts")
      .doc(postId)
      .collection("comments")
      .doc(commentId);
    await commentRef.set(commentData);

    const postRef = db.collection("posts").doc(postId);
    await postRef.update({
      commentsCount: admin.firestore.FieldValue.increment(1),
    });

    return res
      .status(201)
      .json({ message: "Comment added", comment: commentData });
  } catch (error) {
    console.error("addComment error:", error);
    res.status(500).json({ message: "Failed to add comment" });
  }
};

// Get all posts with pagination - OPTIMIZED
/**
 * Uids the requester has blocked (App Store 1.2). Returns an empty set on
 * any error — a failed lookup must never take the feed down.
 */
const getBlockedSet = async (uid) => {
  try {
    const doc = await db.collection("users").doc(uid).get();
    return new Set(doc.data()?.blockedUsers || []);
  } catch (error) {
    console.error("getBlockedSet error:", error);
    return new Set();
  }
};

export const getAllPosts = async (req, res) => {
  try {
    const { limit = 10, lastPostId, communityId, sort = "newest", search } = req.query;
    const { uid } = req.user;
    const pageLimit = parseInt(limit);

    // Prepare search term (lowercase for case-insensitive matching)
    const searchTerm = search ? search.toLowerCase().trim() : null;

    // When searching, fetch more posts to filter through
    const fetchLimit = searchTerm ? Math.max(pageLimit * 5, 50) : pageLimit;

    // Determine sort field and direction
    let sortField = "createdAt";
    let sortDirection = "desc";
    if (sort === "oldest") {
      sortField = "createdAt";
      sortDirection = "asc";
    } else if (sort === "trending") {
      sortField = "likesCount";
      sortDirection = "desc";
    }

    let query = db.collection("posts");
    let snapshot;

    // Filter by communityId: specific id = community feed, otherwise = global feed
    if (communityId) {
      // Community-specific feed - use where clause (requires index)
      query = query.where("communityId", "==", communityId);
      query = query.orderBy(sortField, sortDirection).limit(fetchLimit);

      if (lastPostId) {
        const lastPostDoc = await db.collection("posts").doc(lastPostId).get();
        if (lastPostDoc.exists) {
          query = query.startAfter(lastPostDoc);
        }
      }

      snapshot = await query.get();
    } else {
      // Global feed: posts without communityId (null or field doesn't exist)
      // Fetch more than needed, then filter in memory to handle old posts without the field
      const globalFetchLimit = searchTerm ? Math.max(fetchLimit * 3, 150) : fetchLimit * 3;
      query = query.orderBy(sortField, sortDirection);

      if (lastPostId) {
        const lastPostDoc = await db.collection("posts").doc(lastPostId).get();
        if (lastPostDoc.exists) {
          query = query.startAfter(lastPostDoc);
        }
      }

      query = query.limit(globalFetchLimit);
      const rawSnapshot = await query.get();

      // Filter to only include global posts (no communityId or communityId is null)
      const globalDocs = rawSnapshot.docs.filter((doc) => {
        const data = doc.data();
        return !data.communityId; // includes null, undefined, or missing field
      });

      // Limit to requested page size (unless searching, then return more)
      const sliceLimit = searchTerm ? globalFetchLimit : pageLimit;
      snapshot = {
        docs: globalDocs.slice(0, sliceLimit),
        empty: globalDocs.length === 0,
      };
    }

    // Hide posts from users the requester has blocked, keeping the
    // pagination cursor anchored to the raw query results so a page of
    // blocked posts doesn't terminate the feed.
    const cursorDocs = snapshot.docs;
    const blocked = await getBlockedSet(uid);
    if (blocked.size > 0) {
      snapshot = {
        docs: cursorDocs.filter((doc) => !blocked.has(doc.data().userId)),
        empty: cursorDocs.length === 0,
      };
    }

    // Collect userIds that need fetching (posts without stored userName)
    const postAuthorUserIds = new Set();
    snapshot.docs.forEach((doc) => {
      const postData = doc.data();
      if (postData.userId && !postData.userName) {
        postAuthorUserIds.add(postData.userId);
      }
    });

    // Fetch the 3 most recent comments for each post (will be reversed for chronological display)
    const commentsPromises = snapshot.docs.map((doc) =>
      db
        .collection("posts")
        .doc(doc.id)
        .collection("comments")
        .orderBy("createdAt", "desc")
        .limit(3)
        .get()
    );

    const allCommentsSnapshots = await Promise.all(commentsPromises);

    // Collect all unique commenter userIds that need fetching
    const commenterUserIds = new Set();
    allCommentsSnapshots.forEach((commentsSnapshot) => {
      commentsSnapshot.docs.forEach((commentDoc) => {
        const commentData = commentDoc.data();
        if (commentData.userId && !commentData.userName) {
          commenterUserIds.add(commentData.userId);
        }
      });
    });

    // Combine all userIds that need fetching (post authors + commenters)
    const allUserIds = new Set([...postAuthorUserIds, ...commenterUserIds]);

    // Batch fetch all user data in one set of queries
    const userDataMap = new Map();
    if (allUserIds.size > 0) {
      const userIds = Array.from(allUserIds);
      const batchSize = 30;
      for (let i = 0; i < userIds.length; i += batchSize) {
        const batch = userIds.slice(i, i + batchSize);
        const usersSnapshot = await db
          .collection("users")
          .where("__name__", "in", batch)
          .get();
        usersSnapshot.docs.forEach((userDoc) => {
          const userData = userDoc.data();
          userDataMap.set(userDoc.id, {
            name: userData.name || userData.displayName || "Anonymous User",
            profilePictureUrl: userData.profilePictureUrl || userData.photoURL || null,
          });
        });
      }
    }

    // Build posts array with all data
    const posts = snapshot.docs.map((doc, index) => {
      const postData = doc.data();
      const commentsSnapshot = allCommentsSnapshots[index];

      // Use stored user data, or fallback to fetched data for older posts
      let userName = postData.userName || "Unknown User";
      let userProfilePicture = postData.userProfilePictureUrl || null;

      // Fallback to fetched user data for posts without stored userName
      if (!postData.userName && postData.userId && userDataMap.has(postData.userId)) {
        const cachedUser = userDataMap.get(postData.userId);
        userName = cachedUser.name;
        userProfilePicture = cachedUser.profilePictureUrl;
      }

      // Check if current user liked this post
      const isLikedByUser = postData.likedBy && postData.likedBy.includes(uid);

      // Process comments with cached user data (minus blocked commenters)
      const comments = commentsSnapshot.docs
          .filter((commentDoc) => !blocked.has(commentDoc.data().userId))
          .map((commentDoc) => {
        const commentData = commentDoc.data();
        let commenterName = commentData.userName || "Unknown User";
        if (!commentData.userName && commentData.userId && userDataMap.has(commentData.userId)) {
          commenterName = userDataMap.get(commentData.userId).name;
        }
        return {
          ...commentData,
          userName: commenterName,
        };
      });

      return {
        ...postData,
        userName,
        userProfilePicture,
        isLikedByUser,
        recentComments: comments.reverse(), // Reverse for chronological order (oldest first)
        hasMoreComments: postData.commentsCount > 3,
      };
    });

    // Apply search filter if search term provided
    let filteredPosts = posts;
    if (searchTerm) {
      filteredPosts = posts.filter((post) => {
        // Search in text content
        const textMatch = post.textContent &&
          post.textContent.toLowerCase().includes(searchTerm);
        // Search in username
        const userMatch = post.userName &&
          post.userName.toLowerCase().includes(searchTerm);
        return textMatch || userMatch;
      });
    }

    return res.status(200).json({
      posts: filteredPosts,
      // hasMore/lastPostId come from the raw cursor docs, not the
      // block-filtered ones (see above).
      hasMore: searchTerm ? false : cursorDocs.length === pageLimit, // Disable pagination for search results
      lastPostId:
        cursorDocs.length > 0
          ? cursorDocs[cursorDocs.length - 1].id
          : null,
    });
  } catch (error) {
    console.error("getAllPosts error:", error);
    res.status(500).json({ message: "Failed to fetch posts" });
  }
};

// Get comments for a specific post - OPTIMIZED
export const getPostComments = async (req, res) => {
  try {
    const { postId } = req.params;
    const { limit = 10, lastCommentId } = req.query;
    const blocked = await getBlockedSet(req.user.uid);

    let query = db
      .collection("posts")
      .doc(postId)
      .collection("comments")
      .orderBy("createdAt", "asc")
      .limit(parseInt(limit));

    if (lastCommentId) {
      const lastCommentDoc = await db
        .collection("posts")
        .doc(postId)
        .collection("comments")
        .doc(lastCommentId)
        .get();
      if (lastCommentDoc.exists) {
        query = query.startAfter(lastCommentDoc);
      }
    }

    const rawSnapshot = await query.get();
    // Hide comments from users the requester has blocked; the pagination
    // cursor (client passes the last comment it received) still walks the
    // raw ordering, so filtered pages don't stall.
    const snapshot = {
      docs: rawSnapshot.docs.filter(
        (doc) => !blocked.has(doc.data().userId)
      ),
    };

    // Collect all unique userIds that need fetching (only if userName not stored)
    const userIdsToFetch = new Set();
    snapshot.docs.forEach((doc) => {
      const commentData = doc.data();
      if (commentData.userId && !commentData.userName) {
        userIdsToFetch.add(commentData.userId);
      }
    });

    // Batch fetch all user data in one query
    const userDataMap = new Map();
    if (userIdsToFetch.size > 0) {
      const userIds = Array.from(userIdsToFetch);
      const batchSize = 30;
      for (let i = 0; i < userIds.length; i += batchSize) {
        const batch = userIds.slice(i, i + batchSize);
        const usersSnapshot = await db
          .collection("users")
          .where("__name__", "in", batch)
          .get();
        usersSnapshot.docs.forEach((userDoc) => {
          const userData = userDoc.data();
          userDataMap.set(userDoc.id, {
            name: userData.name || userData.displayName || "Anonymous User",
            profilePictureUrl: userData.profilePictureUrl || userData.photoURL || null,
          });
        });
      }
    }

    // Build comments array with user data
    const comments = snapshot.docs.map((doc) => {
      const commentData = doc.data();

      // Use stored userName if available, otherwise lookup from cache
      let userName = commentData.userName || "Unknown User";
      let userProfilePicture = commentData.userProfilePicture || null;

      if (!commentData.userName && commentData.userId && userDataMap.has(commentData.userId)) {
        const cachedUser = userDataMap.get(commentData.userId);
        userName = cachedUser.name;
        userProfilePicture = cachedUser.profilePictureUrl;
      }

      return {
        ...commentData,
        userName,
        userProfilePicture,
        commentId: doc.id,
      };
    });

    return res.status(200).json({
      comments,
      // Cursor from the raw page so a blocked-heavy page doesn't end the list.
      hasMore: rawSnapshot.docs.length === parseInt(limit),
      lastCommentId:
        rawSnapshot.docs.length > 0
          ? rawSnapshot.docs[rawSnapshot.docs.length - 1].id
          : null,
    });
  } catch (error) {
    console.error("getPostComments error:", error);
    res.status(500).json({ message: "Failed to fetch comments" });
  }
};

// Delete post (Admin only)
export const deletePost = async (req, res) => {
  try {
    const { postId } = req.params;
    const adminUid = req.admin.uid;

    // Check if post exists
    const postDoc = await db.collection("posts").doc(postId).get();

    if (!postDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Post not found",
      });
    }

    const postData = postDoc.data();

    // Delete media from storage if it exists
    if (postData.imageUrl) {
      try {
        const imagePath = `posts_images/${postId}.jpg`;
        await bucket.file(imagePath).delete();
      } catch (imageError) {
        // Image may not exist
      }
    }

    if (postData.videoUrl) {
      try {
        const videoPath = `posts_videos/${postId}.mp4`;
        await bucket.file(videoPath).delete();
      } catch (videoError) {
        // Video may not exist
      }
    }

    // Delete all comments for this post
    const commentsSnapshot = await db
      .collection("posts")
      .doc(postId)
      .collection("comments")
      .get();

    const batch = db.batch();

    // Add all comment deletions to batch
    commentsSnapshot.docs.forEach((commentDoc) => {
      batch.delete(commentDoc.ref);
    });

    // Delete the main post document
    batch.delete(db.collection("posts").doc(postId));

    // Execute batch delete
    await batch.commit();

    // Log the deletion for audit purposes
    await db.collection("admin_logs").add({
      action: "DELETE_POST",
      adminUid,
      adminEmail: req.admin.email,
      postId,
      postOwnerId: postData.userId,
      postOwnerName: postData.userName,
      postContent: postData.textContent?.substring(0, 100) + "...", // First 100 chars
      deletedAt: admin.firestore.FieldValue.serverTimestamp(),
      commentsDeleted: commentsSnapshot.size,
      mediaType: postData.mediaType || (postData.imageUrl ? "image" : null),
    });

    return res.status(200).json({
      success: true,
      message: "Post deleted successfully",
      data: {
        postId,
        postOwnerId: postData.userId,
        commentsDeleted: commentsSnapshot.size,
        hadImage: !!postData.imageUrl,
        hadVideo: !!postData.videoUrl,
        mediaType: postData.mediaType,
      },
    });
  } catch (error) {
    console.error("deletePost error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to delete post",
    });
  }
};

// Delete user's own post
export const deleteUserPost = async (req, res) => {
  try {
    const { postId } = req.params;
    const { uid } = req.user;

    // Check if post exists
    const postDoc = await db.collection("posts").doc(postId).get();

    if (!postDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Post not found",
      });
    }

    const postData = postDoc.data();

    // Check if user owns this post
    if (postData.userId !== uid) {
      return res.status(403).json({
        success: false,
        message: "You can only delete your own posts",
      });
    }

    // Delete media from storage if it exists
    if (postData.imageUrl) {
      try {
        const imagePath = `posts_images/${postId}.jpg`;
        await bucket.file(imagePath).delete();
      } catch (imageError) {
        // Image may not exist
      }
    }

    if (postData.videoUrl) {
      try {
        const videoPath = `posts_videos/${postId}.mp4`;
        await bucket.file(videoPath).delete();
      } catch (videoError) {
        // Video may not exist
      }
    }

    // Delete all comments for this post
    const commentsSnapshot = await db
      .collection("posts")
      .doc(postId)
      .collection("comments")
      .get();

    const batch = db.batch();

    // Add all comment deletions to batch
    commentsSnapshot.docs.forEach((commentDoc) => {
      batch.delete(commentDoc.ref);
    });

    // Delete the main post document
    batch.delete(db.collection("posts").doc(postId));

    // Execute batch delete
    await batch.commit();

    return res.status(200).json({
      success: true,
      message: "Your post has been deleted successfully",
      data: {
        postId,
        commentsDeleted: commentsSnapshot.size,
        hadImage: !!postData.imageUrl,
        hadVideo: !!postData.videoUrl,
        mediaType: postData.mediaType,
      },
    });
  } catch (error) {
    console.error("deleteUserPost error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to delete post",
    });
  }
};

// Delete user's own comment
export const deleteUserComment = async (req, res) => {
  try {
    const { postId, commentId } = req.params;
    const { uid } = req.user;

    // Check if comment exists
    const commentDoc = await db
      .collection("posts")
      .doc(postId)
      .collection("comments")
      .doc(commentId)
      .get();

    if (!commentDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Comment not found",
      });
    }

    const commentData = commentDoc.data();

    // Check if user owns this comment
    if (commentData.userId !== uid) {
      return res.status(403).json({
        success: false,
        message: "You can only delete your own comments",
      });
    }

    // Delete the comment
    await commentDoc.ref.delete();

    // Update post's comment count
    const postRef = db.collection("posts").doc(postId);
    await postRef.update({
      commentsCount: admin.firestore.FieldValue.increment(-1),
    });

    console.log(
      `✅ User ${uid} deleted their comment ${commentId} on post ${postId}`
    );

    return res.status(200).json({
      success: true,
      message: "Your comment has been deleted successfully",
      data: {
        postId,
        commentId,
      },
    });
  } catch (error) {
    console.error("deleteUserComment error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to delete comment",
    });
  }
};

export const getComments = async (req, res) => {
  try {
    // Static doc ID for comments
    const docId = "default";

    // Example: user ID could be static or dynamic (e.g., from token or params)
    const { uid } = req.user;
    const userId = uid;

    if (!docId || typeof docId !== "string" || docId.trim() === "") {
      return res.status(400).json({ error: "Invalid document ID" });
    }

    // 1️⃣ Fetch comments from "community_comments/default"
    const commentsRef = db.collection("community_comments").doc(docId);
    const commentsSnap = await commentsRef.get();

    if (!commentsSnap.exists) {
      return res.status(404).json({ error: "No comments found" });
    }

    const commentsData = commentsSnap.data();

    // 2️⃣ Fetch carbon footprint from "users/{userId}/carbonProfile/baseline"
    const carbonRef = db
      .collection("users")
      .doc(userId)
      .collection("carbonProfile")
      .doc("baseline");

    const carbonSnap = await carbonRef.get();

    if (!carbonSnap.exists) {
      return res.status(404).json({ error: "No carbon profile found" });
    }

    const carbonData = carbonSnap.data();
    const totalCarbonFootprint = carbonData?.totalCarbonFootprint;
    const unit = carbonData?.unit || "kg CO2e per day";
    const updatedComments = {
      ...commentsData,
      c9: `My reduced carbon footprint is ${totalCarbonFootprint} ${unit}`,
    };

    // 3️⃣ Combine into one response
    const footprintMessage = totalCarbonFootprint
      ? `C9 says: My reduced carbon footprint is ${totalCarbonFootprint} ${unit}`
      : "C9 says: Carbon footprint data not available.";

    return res.status(200).json({
      message: "Comments and carbon footprint fetched successfully",
      data: {
        comments: updatedComments,
        footprintMessage,
        totalCarbonFootprint,
        unit,
      },
    });
  } catch (error) {
    console.error("getComments error:", error);
    return res.status(500).json({ error: "Internal Server Error" });
  }
};

export const getPosts = async (req, res) => {
  try {
    // Static doc ID for posts
    const docId = "default";

    // Example: user ID could be static or dynamic (e.g., from token or params)
    const { uid } = req.user;
    const userId = uid;

    if (!docId || typeof docId !== "string" || docId.trim() === "") {
      return res.status(400).json({ error: "Invalid document ID" });
    }

    // 1️⃣ Fetch comments from "community_comments/default"
    const commentsRef = db.collection("community_posts").doc(docId);
    const commentsSnap = await commentsRef.get();

    if (!commentsSnap.exists) {
      return res.status(404).json({ error: "No comments found" });
    }

    const commentsData = commentsSnap.data();

    // 2️⃣ Fetch carbon footprint from "users/{userId}/carbonProfile/baseline"
    const carbonRef = db
      .collection("users")
      .doc(userId)
      .collection("carbonProfile")
      .doc("baseline");

    const carbonSnap = await carbonRef.get();

    if (!carbonSnap.exists) {
      return res.status(404).json({ error: "No carbon profile found" });
    }

    const carbonData = carbonSnap.data();
    const totalCarbonFootprint = carbonData?.totalCarbonFootprint;
    const unit = carbonData?.unit || "kg CO2e per day";
    const updatedComments = {
      ...commentsData,
      c9: `My reduced carbon footprint is ${totalCarbonFootprint} ${unit}`,
    };

    // 3️⃣ Combine into one response
    const footprintMessage = totalCarbonFootprint
      ? `C9 says: My reduced carbon footprint is ${totalCarbonFootprint} ${unit}`
      : "C9 says: Carbon footprint data not available.";

    return res.status(200).json({
      message: "Comments and carbon footprint fetched successfully",
      data: {
        comments: updatedComments,
        footprintMessage,
        totalCarbonFootprint,
        unit,
      },
    });
  } catch (error) {
    console.error("getComments error:", error);
    return res.status(500).json({ error: "Internal Server Error" });
  }
};

// Report threshold - post will be auto-deleted after this many unique reports
const REPORT_THRESHOLD = 5;

// Report a post
export const reportPost = async (req, res) => {
  try {
    const { postId } = req.params;
    const { reason, reasonDisplay, details } = req.body;
    const { uid } = req.user;

    // Validate report
    const validation = validateReport({ reason });
    if (!validation.valid) {
      return res.status(400).json({ message: validation.error });
    }

    // Check if post exists
    const postDoc = await db.collection("posts").doc(postId).get();
    if (!postDoc.exists) {
      return res.status(404).json({ message: "Post not found" });
    }

    // Check if user already reported this post
    const existingReport = await db
      .collection("reports")
      .where("postId", "==", postId)
      .where("reporterId", "==", uid)
      .where("type", "==", "post")
      .limit(1)
      .get();

    if (!existingReport.empty) {
      return res.status(409).json({ message: "You have already reported this post" });
    }

    const postData = postDoc.data();
    const reportId = uuidv4();

    // Fetch post owner's name from users collection
    let postOwnerName = "Unknown User";
    if (postData.userId) {
      try {
        const userDoc = await db.collection("users").doc(postData.userId).get();
        if (userDoc.exists) {
          const userData = userDoc.data();
          postOwnerName = userData.name || userData.displayName || "Unknown User";
        }
      } catch (userErr) {
        console.log("Could not fetch post owner name:", userErr.message);
      }
    }

    // Create report document
    const reportData = {
      reportId,
      type: "post",
      postId,
      postOwnerId: postData.userId || "unknown",
      postOwnerName,
      postContent: postData.textContent?.substring(0, 200) || "",
      reporterId: uid,
      reason,
      reasonDisplay: reasonDisplay || reason,
      details: details || null,
      status: "pending", // pending, reviewed, dismissed, actioned
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    await db.collection("reports").doc(reportId).set(reportData);

    // Count total reports for this post
    const allReportsSnapshot = await db
      .collection("reports")
      .where("postId", "==", postId)
      .where("type", "==", "post")
      .get();

    const reportCount = allReportsSnapshot.size;
    let postRemoved = false;

    // Check if report threshold is reached
    if (reportCount >= REPORT_THRESHOLD) {
      try {
        // Delete media from storage if exists
        const bucket = admin.storage().bucket();

        if (postData.imageUrl) {
          const imagePath = `posts_images/${postId}.jpg`;
          try {
            await bucket.file(imagePath).delete();
          } catch (imgErr) {
            // Image may not exist
          }
        }

        if (postData.videoUrl) {
          const videoPath = `posts_videos/${postId}.mp4`;
          try {
            await bucket.file(videoPath).delete();
          } catch (vidErr) {
            // Video may not exist
          }
        }

        // Delete all comments for this post
        const commentsSnapshot = await db
          .collection("posts")
          .doc(postId)
          .collection("comments")
          .get();

        const batch = db.batch();
        commentsSnapshot.docs.forEach((doc) => {
          batch.delete(doc.ref);
        });

        // Delete the post itself
        batch.delete(db.collection("posts").doc(postId));
        await batch.commit();

        // Update all reports for this post to 'actioned' status
        const reportBatch = db.batch();
        allReportsSnapshot.docs.forEach((doc) => {
          reportBatch.update(doc.ref, {
            status: "actioned",
            actionTaken: "auto_deleted",
            actionedAt: admin.firestore.FieldValue.serverTimestamp(),
          });
        });
        await reportBatch.commit();

        postRemoved = true;

        // Create a notification for the post owner (only if we have a userId)
        if (postData.userId) {
          const notificationId = uuidv4();
          await db.collection("notifications").doc(notificationId).set({
            notificationId,
            userId: postData.userId,
            type: "post_removed",
            title: "Post Removed",
            message: "Your post was removed due to multiple community reports. Please review our community guidelines.",
            postContent: postData.textContent?.substring(0, 100) || "",
            reportCount,
            read: false,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
          });
        }

      } catch (deleteError) {
        console.error(`Failed to auto-delete post ${postId}:`, deleteError);
        // Continue - report was still logged successfully
      }
    }

    return res.status(201).json({
      message: postRemoved
        ? "Report submitted. This post has been removed due to multiple community reports."
        : "Report submitted successfully",
      reportId,
      reportCount,
      postRemoved,
    });
  } catch (error) {
    console.error("reportPost error:", error);
    return res.status(500).json({ message: "Failed to submit report" });
  }
};

// Report a comment
export const reportComment = async (req, res) => {
  try {
    const { postId, commentId } = req.params;
    const { reason, reasonDisplay, details } = req.body;
    const { uid } = req.user;

    // Validate report
    const validation = validateReport({ reason });
    if (!validation.valid) {
      return res.status(400).json({ message: validation.error });
    }

    // Check if comment exists
    const commentDoc = await db
      .collection("posts")
      .doc(postId)
      .collection("comments")
      .doc(commentId)
      .get();

    if (!commentDoc.exists) {
      return res.status(404).json({ message: "Comment not found" });
    }

    // Check if user already reported this comment
    const existingReport = await db
      .collection("reports")
      .where("commentId", "==", commentId)
      .where("reporterId", "==", uid)
      .where("type", "==", "comment")
      .limit(1)
      .get();

    if (!existingReport.empty) {
      return res.status(409).json({ message: "You have already reported this comment" });
    }

    const commentData = commentDoc.data();
    const reportId = uuidv4();

    // Create report document
    const reportData = {
      reportId,
      type: "comment",
      postId,
      commentId,
      commentOwnerId: commentData.userId,
      commentOwnerName: commentData.userName,
      commentContent: commentData.textContent?.substring(0, 200),
      reporterId: uid,
      reason,
      reasonDisplay: reasonDisplay || reason,
      details: details || null,
      status: "pending",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    await db.collection("reports").doc(reportId).set(reportData);


    return res.status(201).json({
      message: "Report submitted successfully",
      reportId,
    });
  } catch (error) {
    console.error("reportComment error:", error);
    return res.status(500).json({ message: "Failed to submit report" });
  }
};

// Moderation check endpoint (for client-side pre-check)
export const checkModeration = async (req, res) => {
  try {
    const { content, type } = req.body;

    if (!content) {
      return res.status(400).json({
        isAllowed: false,
        isFlagged: true,
        reason: "Content is required",
      });
    }

    const result = moderateContent(content, type || "post");

    if (result.isAllowed) {
      return res.status(200).json({
        isAllowed: true,
        isFlagged: false,
      });
    } else {
      return res.status(400).json({
        isAllowed: false,
        isFlagged: true,
        reason: result.reason,
        categories: result.flaggedCategories,
      });
    }
  } catch (error) {
    console.error("checkModeration error:", error);
    return res.status(500).json({ message: "Moderation check failed" });
  }
};