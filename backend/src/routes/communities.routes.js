import express from "express";
import { verifyToken } from "../middlewares/auth.middleware.js";
import { verifyAdmin } from "../middlewares/admin.middleware.js";
import {
  getAllCommunities,
  getCommunityById,
  getMyCommunities,
  getSuggestedCommunities,
  joinCommunity,
  leaveCommunity,
  requestCommunity,
  getCommunityFeed,
  approveCommunity,
  rejectCommunity,
  getPendingCommunities,
} from "../controllers/communities.controller.js";

const router = express.Router();

/**
 * @swagger
 * tags:
 *   name: Communities
 *   description: Community management endpoints
 */

/**
 * @swagger
 * /api/communities:
 *   get:
 *     summary: Get all approved communities
 *     tags: [Communities]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: query
 *         name: limit
 *         schema:
 *           type: integer
 *           default: 20
 *         description: Number of communities to retrieve (max 50)
 *       - in: query
 *         name: lastCommunityId
 *         schema:
 *           type: string
 *         description: ID of last community from previous page for pagination
 *       - in: query
 *         name: search
 *         schema:
 *           type: string
 *         description: Search by name, description, or tags
 *       - in: query
 *         name: type
 *         schema:
 *           type: string
 *           enum: [interest, location]
 *         description: Filter by community type
 *     responses:
 *       200:
 *         description: Communities retrieved successfully
 *       500:
 *         description: Internal server error
 */
router.get("/", verifyToken, getAllCommunities);

/**
 * @swagger
 * /api/communities/my-communities:
 *   get:
 *     summary: Get user's joined communities
 *     tags: [Communities]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: My communities retrieved successfully
 *       500:
 *         description: Internal server error
 */
router.get("/my-communities", verifyToken, getMyCommunities);

/**
 * @swagger
 * /api/communities/suggested:
 *   get:
 *     summary: Get suggested communities for onboarding/discovery
 *     tags: [Communities]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: query
 *         name: limit
 *         schema:
 *           type: integer
 *           default: 6
 *         description: Number of suggestions (max 20)
 *     responses:
 *       200:
 *         description: Suggested communities retrieved successfully
 *       500:
 *         description: Internal server error
 */
router.get("/suggested", verifyToken, getSuggestedCommunities);

/**
 * @swagger
 * /api/communities/pending:
 *   get:
 *     summary: Get all pending community requests (Admin only)
 *     tags: [Communities]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Pending communities retrieved successfully
 *       403:
 *         description: Admin access required
 *       500:
 *         description: Internal server error
 */
router.get("/pending", verifyToken, verifyAdmin, getPendingCommunities);

/**
 * @swagger
 * /api/communities/request:
 *   post:
 *     summary: Request a new community (pending admin approval)
 *     tags: [Communities]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - name
 *               - description
 *               - type
 *             properties:
 *               name:
 *                 type: string
 *                 example: "Zero Waste Warriors"
 *               description:
 *                 type: string
 *                 example: "A community for people committed to reducing waste"
 *               type:
 *                 type: string
 *                 enum: [interest, location]
 *                 example: "interest"
 *               location:
 *                 type: string
 *                 description: Required for location-based communities
 *                 example: "New York City"
 *               tags:
 *                 type: array
 *                 items:
 *                   type: string
 *                 example: ["sustainability", "zero-waste", "eco-friendly"]
 *     responses:
 *       201:
 *         description: Community request submitted successfully
 *       400:
 *         description: Validation error
 *       409:
 *         description: Community with this name already exists
 *       500:
 *         description: Internal server error
 */
router.post("/request", verifyToken, requestCommunity);

/**
 * @swagger
 * /api/communities/{id}:
 *   get:
 *     summary: Get community details by ID
 *     tags: [Communities]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *         description: The community ID
 *     responses:
 *       200:
 *         description: Community retrieved successfully
 *       404:
 *         description: Community not found
 *       500:
 *         description: Internal server error
 */
router.get("/:id", verifyToken, getCommunityById);

/**
 * @swagger
 * /api/communities/{id}/feed:
 *   get:
 *     summary: Get posts for a specific community
 *     tags: [Communities]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *         description: The community ID
 *       - in: query
 *         name: limit
 *         schema:
 *           type: integer
 *           default: 10
 *         description: Number of posts to retrieve
 *       - in: query
 *         name: lastPostId
 *         schema:
 *           type: string
 *         description: ID of last post for pagination
 *     responses:
 *       200:
 *         description: Community feed retrieved successfully
 *       404:
 *         description: Community not found
 *       500:
 *         description: Internal server error
 */
router.get("/:id/feed", verifyToken, getCommunityFeed);

/**
 * @swagger
 * /api/communities/{id}/join:
 *   post:
 *     summary: Join a community
 *     tags: [Communities]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *         description: The community ID to join
 *     responses:
 *       201:
 *         description: Successfully joined community
 *       400:
 *         description: Community not available to join
 *       404:
 *         description: Community not found
 *       409:
 *         description: Already a member
 *       500:
 *         description: Internal server error
 */
router.post("/:id/join", verifyToken, joinCommunity);

/**
 * @swagger
 * /api/communities/{id}/leave:
 *   delete:
 *     summary: Leave a community
 *     tags: [Communities]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *         description: The community ID to leave
 *     responses:
 *       200:
 *         description: Successfully left community
 *       404:
 *         description: Not a member of this community
 *       500:
 *         description: Internal server error
 */
router.delete("/:id/leave", verifyToken, leaveCommunity);

/**
 * @swagger
 * /api/communities/{id}/approve:
 *   post:
 *     summary: Approve a community request (Admin only)
 *     tags: [Communities]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *         description: The community ID to approve
 *     responses:
 *       200:
 *         description: Community approved successfully
 *       400:
 *         description: Community is not pending
 *       403:
 *         description: Admin access required
 *       404:
 *         description: Community not found
 *       500:
 *         description: Internal server error
 */
router.post("/:id/approve", verifyToken, verifyAdmin, approveCommunity);

/**
 * @swagger
 * /api/communities/{id}/reject:
 *   post:
 *     summary: Reject a community request (Admin only)
 *     tags: [Communities]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *         description: The community ID to reject
 *     requestBody:
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               reason:
 *                 type: string
 *                 description: Reason for rejection
 *     responses:
 *       200:
 *         description: Community rejected
 *       400:
 *         description: Community is not pending
 *       403:
 *         description: Admin access required
 *       404:
 *         description: Community not found
 *       500:
 *         description: Internal server error
 */
router.post("/:id/reject", verifyToken, verifyAdmin, rejectCommunity);

export default router;
