import { db } from "../src/config/firebase.js";

async function deleteCollection(collectionRef) {
  const snapshot = await collectionRef.get();
  const batch = db.batch();
  snapshot.docs.forEach((doc) => {
    batch.delete(doc.ref);
  });
  if (snapshot.docs.length > 0) {
    await batch.commit();
  }
  return snapshot.docs.length;
}

async function cleanupPosts() {
  const KEEP_COUNT = 4;

  console.log("Fetching all posts...");

  // Get all posts ordered by createdAt descending (newest first)
  const postsSnapshot = await db
    .collection("posts")
    .orderBy("createdAt", "desc")
    .get();

  const totalPosts = postsSnapshot.docs.length;
  console.log(`Found ${totalPosts} posts total`);

  if (totalPosts <= KEEP_COUNT) {
    console.log(`Only ${totalPosts} posts exist, nothing to delete.`);
    return;
  }

  // Get posts to delete (skip first KEEP_COUNT)
  const postsToDelete = postsSnapshot.docs.slice(KEEP_COUNT);
  console.log(`Keeping ${KEEP_COUNT} latest posts, deleting ${postsToDelete.length} posts...`);

  let deletedPosts = 0;
  let deletedComments = 0;

  for (const postDoc of postsToDelete) {
    const postId = postDoc.id;
    const postData = postDoc.data();
    console.log(`Deleting post: "${postData.textContent?.substring(0, 50)}..." by ${postData.userName || 'Unknown'}`);

    // Delete all comments in the subcollection first
    const commentsRef = db.collection("posts").doc(postId).collection("comments");
    const commentsDeleted = await deleteCollection(commentsRef);
    deletedComments += commentsDeleted;

    // Delete the post
    await db.collection("posts").doc(postId).delete();
    deletedPosts++;
  }

  console.log("\n--- Cleanup Complete ---");
  console.log(`Deleted ${deletedPosts} posts`);
  console.log(`Deleted ${deletedComments} comments`);
  console.log(`Kept ${KEEP_COUNT} latest posts`);
}

cleanupPosts()
  .then(() => {
    console.log("\nDone!");
    process.exit(0);
  })
  .catch((error) => {
    console.error("Error:", error);
    process.exit(1);
  });
