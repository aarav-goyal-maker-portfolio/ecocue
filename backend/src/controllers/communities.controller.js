import { db, admin } from "../config/firebase.js";
import { v4 as uuidv4 } from "uuid";

// Valid community types
const COMMUNITY_TYPES = ["interest", "location"];
const COMMUNITY_STATUSES = ["pending", "approved", "rejected", "archived"];

/**
 * Get all approved communities with pagination, search, and filtering
 * @route GET /api/communities
 */
export const getAllCommunities = async (req, res) => {
  try {
    const { limit = 20, lastCommunityId, search, type } = req.query;
    const { uid } = req.user;
    const pageLimit = Math.min(parseInt(limit) || 20, 50);

    // Get all approved communities (using the approved boolean field)
    let query = db.collection("communities").where("approved", "==", true);

    // Filter by type if specified
    if (type && COMMUNITY_TYPES.includes(type)) {
      query = query.where("type", "==", type);
    }

    const snapshot = await query.get();

    if (snapshot.empty) {
      return res.status(200).json({
        success: true,
        message: "Communities retrieved successfully",
        data: {
          communities: [],
          hasMore: false,
          lastCommunityId: null,
          count: 0,
        },
      });
    }

    // Get user's memberships to check which communities they've joined
    const membershipsSnapshot = await db
      .collection("community_memberships")
      .where("userId", "==", uid)
      .get();

    const joinedCommunityIds = new Set();
    membershipsSnapshot.docs.forEach((doc) => {
      joinedCommunityIds.add(doc.data().communityId);
    });

    // Process communities
    let communities = [];
    snapshot.forEach((doc) => {
      const data = doc.data();
      const createdAt = data.createdAt?.toDate?.() || data.createdAt || new Date();

      communities.push({
        id: doc.id,
        ...data,
        createdAt: createdAt instanceof Date ? createdAt.toISOString() : createdAt,
        isJoined: joinedCommunityIds.has(doc.id),
      });
    });

    // Apply search filter (in-memory for flexibility)
    if (search) {
      const searchLower = search.toLowerCase();
      communities = communities.filter(
        (c) =>
          c.name?.toLowerCase().includes(searchLower) ||
          c.description?.toLowerCase().includes(searchLower) ||
          c.tags?.some((tag) => tag.toLowerCase().includes(searchLower)) ||
          c.location?.toLowerCase().includes(searchLower)
      );
    }

    // Sort by memberCount (popularity) descending
    communities.sort((a, b) => (b.memberCount || 0) - (a.memberCount || 0));

    // Handle pagination
    let startIndex = 0;
    if (lastCommunityId) {
      startIndex = communities.findIndex((c) => c.id === lastCommunityId) + 1;
    }

    const paginatedCommunities = communities.slice(startIndex, startIndex + pageLimit);
    const hasMore = startIndex + pageLimit < communities.length;
    const lastItem = paginatedCommunities[paginatedCommunities.length - 1];

    return res.status(200).json({
      success: true,
      message: "Communities retrieved successfully",
      data: {
        communities: paginatedCommunities,
        hasMore,
        lastCommunityId: lastItem ? lastItem.id : null,
        count: paginatedCommunities.length,
        totalCount: communities.length,
      },
    });
  } catch (error) {
    console.error("getAllCommunities error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to retrieve communities",
    });
  }
};

/**
 * Get community details by ID
 * @route GET /api/communities/:id
 */
export const getCommunityById = async (req, res) => {
  try {
    const { id } = req.params;
    const { uid } = req.user;

    const communityDoc = await db.collection("communities").doc(id).get();

    if (!communityDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Community not found",
      });
    }

    const data = communityDoc.data();

    // Check if user is a member
    const membershipSnapshot = await db
      .collection("community_memberships")
      .where("communityId", "==", id)
      .where("userId", "==", uid)
      .limit(1)
      .get();

    const membership = membershipSnapshot.empty ? null : membershipSnapshot.docs[0].data();
    const createdAt = data.createdAt?.toDate?.() || data.createdAt || new Date();

    return res.status(200).json({
      success: true,
      message: "Community retrieved successfully",
      data: {
        id: communityDoc.id,
        ...data,
        createdAt: createdAt instanceof Date ? createdAt.toISOString() : createdAt,
        isJoined: !membershipSnapshot.empty,
        joinedAt: membership?.joinedAt?.toDate?.()?.toISOString() || null,
        memberRole: membership?.role || null,
      },
    });
  } catch (error) {
    console.error("getCommunityById error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to retrieve community",
    });
  }
};

/**
 * Get user's joined communities
 * @route GET /api/communities/my-communities
 */
export const getMyCommunities = async (req, res) => {
  try {
    const { uid } = req.user;

    // Get user's memberships
    const membershipsSnapshot = await db
      .collection("community_memberships")
      .where("userId", "==", uid)
      .get();

    if (membershipsSnapshot.empty) {
      return res.status(200).json({
        success: true,
        message: "My communities retrieved successfully",
        data: {
          communities: [],
          count: 0,
        },
      });
    }

    // Get community details for each membership
    const communityIds = membershipsSnapshot.docs.map((doc) => doc.data().communityId);
    const membershipMap = new Map();
    membershipsSnapshot.docs.forEach((doc) => {
      const data = doc.data();
      membershipMap.set(data.communityId, data);
    });

    // Batch fetch communities (Firestore limit: 30 per 'in' query)
    const communities = [];
    const batchSize = 30;

    for (let i = 0; i < communityIds.length; i += batchSize) {
      const batch = communityIds.slice(i, i + batchSize);
      const communitiesSnapshot = await db
        .collection("communities")
        .where("__name__", "in", batch)
        .get();

      communitiesSnapshot.docs.forEach((doc) => {
        const data = doc.data();
        // Only include approved communities
        if (data.approved !== true) return;

        const membership = membershipMap.get(doc.id);
        const createdAt = data.createdAt?.toDate?.() || data.createdAt || new Date();
        const joinedAt = membership?.joinedAt?.toDate?.() || new Date();

        communities.push({
          id: doc.id,
          ...data,
          createdAt: createdAt instanceof Date ? createdAt.toISOString() : createdAt,
          isJoined: true,
          joinedAt: joinedAt instanceof Date ? joinedAt.toISOString() : joinedAt,
          memberRole: membership?.role || "member",
        });
      });
    }

    // Sort by joinedAt (most recent first)
    communities.sort((a, b) => new Date(b.joinedAt) - new Date(a.joinedAt));

    return res.status(200).json({
      success: true,
      message: "My communities retrieved successfully",
      data: {
        communities,
        count: communities.length,
      },
    });
  } catch (error) {
    console.error("getMyCommunities error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to retrieve my communities",
    });
  }
};

/**
 * Get suggested communities for onboarding/discovery
 * @route GET /api/communities/suggested
 */
export const getSuggestedCommunities = async (req, res) => {
  try {
    const { uid } = req.user;
    const { limit = 6 } = req.query;
    const pageLimit = Math.min(parseInt(limit) || 6, 20);

    // Get user's existing memberships
    const membershipsSnapshot = await db
      .collection("community_memberships")
      .where("userId", "==", uid)
      .get();

    const joinedCommunityIds = new Set();
    membershipsSnapshot.docs.forEach((doc) => {
      joinedCommunityIds.add(doc.data().communityId);
    });

    // Get approved communities sorted by popularity
    const snapshot = await db
      .collection("communities")
      .where("approved", "==", true)
      .get();

    if (snapshot.empty) {
      return res.status(200).json({
        success: true,
        message: "Suggested communities retrieved successfully",
        data: {
          communities: [],
          count: 0,
        },
      });
    }

    // Filter out already joined and sort by member count
    let communities = [];
    snapshot.forEach((doc) => {
      if (!joinedCommunityIds.has(doc.id)) {
        const data = doc.data();
        const createdAt = data.createdAt?.toDate?.() || data.createdAt || new Date();

        communities.push({
          id: doc.id,
          ...data,
          createdAt: createdAt instanceof Date ? createdAt.toISOString() : createdAt,
          isJoined: false,
        });
      }
    });

    // Sort by memberCount descending (most popular first)
    communities.sort((a, b) => (b.memberCount || 0) - (a.memberCount || 0));

    // Limit results
    communities = communities.slice(0, pageLimit);

    return res.status(200).json({
      success: true,
      message: "Suggested communities retrieved successfully",
      data: {
        communities,
        count: communities.length,
      },
    });
  } catch (error) {
    console.error("getSuggestedCommunities error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to retrieve suggested communities",
    });
  }
};

/**
 * Join a community
 * @route POST /api/communities/:id/join
 */
export const joinCommunity = async (req, res) => {
  try {
    const { id } = req.params;
    const { uid } = req.user;

    // Check if community exists and is approved
    const communityDoc = await db.collection("communities").doc(id).get();

    if (!communityDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Community not found",
      });
    }

    const communityData = communityDoc.data();

    // Check if community is approved (using the approved boolean field)
    if (communityData.approved !== true) {
      return res.status(400).json({
        success: false,
        message: "This community is not available to join",
      });
    }

    // Check if already a member
    const existingMembership = await db
      .collection("community_memberships")
      .where("communityId", "==", id)
      .where("userId", "==", uid)
      .limit(1)
      .get();

    if (!existingMembership.empty) {
      return res.status(409).json({
        success: false,
        message: "You are already a member of this community",
      });
    }

    // Create membership
    const membershipId = uuidv4();
    const membershipData = {
      membershipId,
      communityId: id,
      userId: uid,
      joinedAt: admin.firestore.FieldValue.serverTimestamp(),
      role: "member",
      notificationsEnabled: true,
    };

    await db.collection("community_memberships").doc(membershipId).set(membershipData);

    // Increment member count
    await db
      .collection("communities")
      .doc(id)
      .update({
        memberCount: admin.firestore.FieldValue.increment(1),
      });

    return res.status(201).json({
      success: true,
      message: "Successfully joined community",
      data: {
        membershipId,
        communityId: id,
        communityName: communityData.name,
      },
    });
  } catch (error) {
    console.error("joinCommunity error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to join community",
    });
  }
};

/**
 * Leave a community
 * @route DELETE /api/communities/:id/leave
 */
export const leaveCommunity = async (req, res) => {
  try {
    const { id } = req.params;
    const { uid } = req.user;

    // Find membership
    const membershipSnapshot = await db
      .collection("community_memberships")
      .where("communityId", "==", id)
      .where("userId", "==", uid)
      .limit(1)
      .get();

    if (membershipSnapshot.empty) {
      return res.status(404).json({
        success: false,
        message: "You are not a member of this community",
      });
    }

    const membershipDoc = membershipSnapshot.docs[0];

    // Delete membership
    await membershipDoc.ref.delete();

    // Decrement member count
    await db
      .collection("communities")
      .doc(id)
      .update({
        memberCount: admin.firestore.FieldValue.increment(-1),
      });

    return res.status(200).json({
      success: true,
      message: "Successfully left community",
      data: {
        communityId: id,
      },
    });
  } catch (error) {
    console.error("leaveCommunity error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to leave community",
    });
  }
};

/**
 * Request a new community (pending admin approval)
 * @route POST /api/communities/request
 */
export const requestCommunity = async (req, res) => {
  try {
    const { name, description, type, location, tags } = req.body;
    const { uid, name: userName } = req.user;

    // Validate required fields
    if (!name || !description || !type) {
      return res.status(400).json({
        success: false,
        message: "Name, description, and type are required",
      });
    }

    // Validate type
    if (!COMMUNITY_TYPES.includes(type)) {
      return res.status(400).json({
        success: false,
        message: `Invalid type. Must be one of: ${COMMUNITY_TYPES.join(", ")}`,
      });
    }

    // Validate location for location-based communities
    if (type === "location" && !location) {
      return res.status(400).json({
        success: false,
        message: "Location is required for location-based communities",
      });
    }

    // Check for duplicate name
    const existingCommunity = await db
      .collection("communities")
      .where("name", "==", name)
      .limit(1)
      .get();

    if (!existingCommunity.empty) {
      return res.status(409).json({
        success: false,
        message: "A community with this name already exists",
      });
    }

    // Create community with pending status (approved: false until admin approves)
    const communityId = uuidv4();
    const communityData = {
      communityId,
      name: name.trim(),
      description: description.trim(),
      type,
      status: "pending",
      approved: false, // Admin must set this to true in Firebase for the community to be visible
      location: type === "location" ? location.trim() : null,
      tags: Array.isArray(tags) ? tags.map((t) => t.trim().toLowerCase()) : [],
      coverImageUrl: null,
      iconUrl: null,
      memberCount: 0,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      createdByUserId: uid,
      createdByUserName: userName || "Unknown",
      approvedAt: null,
      approvedByAdminId: null,
    };

    await db.collection("communities").doc(communityId).set(communityData);

    return res.status(201).json({
      success: true,
      message: "Community request submitted successfully. It will be reviewed by an admin.",
      data: {
        communityId,
        name: communityData.name,
        status: "pending",
      },
    });
  } catch (error) {
    console.error("requestCommunity error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to submit community request",
    });
  }
};

/**
 * Get posts for a specific community
 * @route GET /api/communities/:id/feed
 */
export const getCommunityFeed = async (req, res) => {
  try {
    const { id } = req.params;
    const { limit = 10, lastPostId } = req.query;
    const { uid } = req.user;
    const pageLimit = Math.min(parseInt(limit) || 10, 50);

    // Verify community exists
    const communityDoc = await db.collection("communities").doc(id).get();

    if (!communityDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Community not found",
      });
    }

    // Query posts for this community
    let query = db
      .collection("posts")
      .where("communityId", "==", id)
      .orderBy("createdAt", "desc")
      .limit(pageLimit);

    if (lastPostId) {
      const lastPostDoc = await db.collection("posts").doc(lastPostId).get();
      if (lastPostDoc.exists) {
        query = query.startAfter(lastPostDoc);
      }
    }

    const snapshot = await query.get();

    // Process posts (similar to getAllPosts in socialFeed)
    const posts = snapshot.docs.map((doc) => {
      const postData = doc.data();
      const createdAt = postData.createdAt?.toDate?.() || postData.createdAt || new Date();
      const isLikedByUser = postData.likedBy && postData.likedBy.includes(uid);

      return {
        ...postData,
        createdAt: createdAt instanceof Date ? createdAt.toISOString() : createdAt,
        isLikedByUser,
      };
    });

    return res.status(200).json({
      success: true,
      message: "Community feed retrieved successfully",
      data: {
        posts,
        hasMore: snapshot.docs.length === pageLimit,
        lastPostId: snapshot.docs.length > 0 ? snapshot.docs[snapshot.docs.length - 1].id : null,
        count: posts.length,
        communityId: id,
        communityName: communityDoc.data().name,
      },
    });
  } catch (error) {
    console.error("getCommunityFeed error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to retrieve community feed",
    });
  }
};

/**
 * Admin: Approve a community request
 * @route POST /api/communities/:id/approve
 */
export const approveCommunity = async (req, res) => {
  try {
    const { id } = req.params;
    const adminUid = req.admin.uid;

    const communityDoc = await db.collection("communities").doc(id).get();

    if (!communityDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Community not found",
      });
    }

    const communityData = communityDoc.data();

    if (communityData.status !== "pending") {
      return res.status(400).json({
        success: false,
        message: `Community is already ${communityData.status}`,
      });
    }

    await db.collection("communities").doc(id).update({
      status: "approved",
      approved: true, // Set the approved boolean to true
      approvedAt: admin.firestore.FieldValue.serverTimestamp(),
      approvedByAdminId: adminUid,
    });

    // Auto-add creator as first member
    const membershipId = uuidv4();
    await db.collection("community_memberships").doc(membershipId).set({
      membershipId,
      communityId: id,
      userId: communityData.createdByUserId,
      joinedAt: admin.firestore.FieldValue.serverTimestamp(),
      role: "admin",
      notificationsEnabled: true,
    });

    // Update member count
    await db.collection("communities").doc(id).update({
      memberCount: 1,
    });

    return res.status(200).json({
      success: true,
      message: "Community approved successfully",
      data: {
        communityId: id,
        name: communityData.name,
      },
    });
  } catch (error) {
    console.error("approveCommunity error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to approve community",
    });
  }
};

/**
 * Admin: Reject a community request
 * @route POST /api/communities/:id/reject
 */
export const rejectCommunity = async (req, res) => {
  try {
    const { id } = req.params;
    const { reason } = req.body;
    const adminUid = req.admin.uid;

    const communityDoc = await db.collection("communities").doc(id).get();

    if (!communityDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Community not found",
      });
    }

    const communityData = communityDoc.data();

    if (communityData.status !== "pending") {
      return res.status(400).json({
        success: false,
        message: `Community is already ${communityData.status}`,
      });
    }

    await db.collection("communities").doc(id).update({
      status: "rejected",
      approved: false, // Explicitly set to false
      rejectedAt: admin.firestore.FieldValue.serverTimestamp(),
      rejectedByAdminId: adminUid,
      rejectionReason: reason || null,
    });

    return res.status(200).json({
      success: true,
      message: "Community rejected",
      data: {
        communityId: id,
        name: communityData.name,
      },
    });
  } catch (error) {
    console.error("rejectCommunity error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to reject community",
    });
  }
};

/**
 * Admin: Get all pending community requests
 * @route GET /api/communities/pending
 */
export const getPendingCommunities = async (req, res) => {
  try {
    const snapshot = await db
      .collection("communities")
      .where("status", "==", "pending")
      .get();

    const communities = snapshot.docs.map((doc) => {
      const data = doc.data();
      const createdAt = data.createdAt?.toDate?.() || data.createdAt || new Date();

      return {
        id: doc.id,
        ...data,
        createdAt: createdAt instanceof Date ? createdAt.toISOString() : createdAt,
      };
    });

    return res.status(200).json({
      success: true,
      message: "Pending communities retrieved successfully",
      data: {
        communities,
        count: communities.length,
      },
    });
  } catch (error) {
    console.error("getPendingCommunities error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to retrieve pending communities",
    });
  }
};
