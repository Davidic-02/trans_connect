const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

/**
 * Cloud Function to completely delete a user from both Auth and Firestore
 */
exports.deleteUserCompletely = functions.https.onCall(async (data, context) => {
  try {
    // Verify the caller is an admin (add your admin verification logic)
    if (!context.auth || !await isUserAdmin(context.auth.uid)) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "Only admins can delete users",
      );
    }

    const {userId, email} = data;

    if (!userId || !email) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "userId and email are required",
      );
    }

    console.log(`Starting complete deletion for user: ${userId} (${email})`);

    // Step 1: Delete from Firebase Authentication
    try {
      const userRecord = await admin.auth().getUserByEmail(email);
      await admin.auth().deleteUser(userRecord.uid);
      console.log(`✅ Deleted user from Authentication: ${email}`);
    } catch (authError) {
      console.log(
        `⚠️ User not found in Authentication (might be already deleted): ${email}`,
      );
      // Continue with Firestore deletion even if auth user doesn't exist
    }

    // Step 2: Delete from Firestore (complete cascade deletion)
    const firestore = admin.firestore();
    const batch = firestore.batch();

    // Delete user document
    const userRef = firestore.collection("users").doc(userId);
    batch.delete(userRef);

    // Delete user's recent chats subcollection
    const recentChatsQuery = await firestore
      .collection("users")
      .doc(userId)
      .collection("recentChats")
      .get();

    recentChatsQuery.docs.forEach((doc) => {
      batch.delete(doc.ref);
    });

    await batch.commit();
    console.log("✅ Deleted user profile and recent chats");

    // Step 3: Delete chats containing this user
    const allChatsQuery = await firestore.collection("chats").get();
    const userChats = allChatsQuery.docs.filter((doc) => doc.id.includes(userId));

    let totalChatsDeleted = 0;
    let totalMessagesDeleted = 0;

    for (const chatDoc of userChats) {
      const chatId = chatDoc.id;

      // Delete all messages in this chat
      const messagesDeleted = await deleteAllMessagesInChat(firestore, chatId);
      totalMessagesDeleted += messagesDeleted;

      // Delete the chat document
      await chatDoc.ref.delete();
      totalChatsDeleted++;
    }

    console.log(
      `✅ Complete deletion finished: ${totalChatsDeleted} chats, ${totalMessagesDeleted} messages`,
    );

    return {
      success: true,
      message: "User completely deleted",
      stats: {
        chatsDeleted: totalChatsDeleted,
        messagesDeleted: totalMessagesDeleted,
      },
    };
  } catch (error) {
    console.error("Error in deleteUserCompletely:", error);
    throw new functions.https.HttpsError(
      "internal",
      `Deletion failed: ${error.message}`,
    );
  }
});

/**
 * Helper function to delete all messages in a chat
 * @param {Firestore} firestore - Firestore instance
 * @param {string} chatId - ID of the chat to delete messages from
 * @return {Promise<number>} - Number of messages deleted
 */
async function deleteAllMessagesInChat(firestore, chatId) {
  const batchSize = 100;
  let totalDeleted = 0;

  // eslint-disable-next-line no-constant-condition
  while (true) {
    const messagesQuery = await firestore
      .collection("chats")
      .doc(chatId)
      .collection("messages")
      .limit(batchSize)
      .get();

    if (messagesQuery.empty) break;

    const batch = firestore.batch();
    messagesQuery.docs.forEach((doc) => {
      batch.delete(doc.ref);
    });

    await batch.commit();
    totalDeleted += messagesQuery.docs.length;
  }

  return totalDeleted;
}

/**
 * Helper function to check if user is admin
 * @param {string} uid - User ID to check
 * @return {Promise<boolean>} - Whether the user is an admin
 */
async function isUserAdmin(uid) {
  try {
    const userDoc = await admin.firestore().collection("users").doc(uid).get();
    const userData = userDoc.data();
    return userData && userData.role === "admin";
  } catch (error) {
    console.error("Error checking admin status:", error);
    return false;
  }
}

/**
 * Simpler version that just deletes from Authentication
 */
exports.deleteUser = functions.https.onCall(async (data, context) => {
  try {
    // Verify admin permissions
    if (!context.auth || !await isUserAdmin(context.auth.uid)) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "Only admins can delete users",
      );
    }

    const {email} = data;
    if (!email) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Email is required",
      );
    }

    const userRecord = await admin.auth().getUserByEmail(email);
    await admin.auth().deleteUser(userRecord.uid);

    return {success: true, message: `User ${email} deleted from authentication`};
  } catch (error) {
    console.error("Error in deleteUser:", error);
    throw new functions.https.HttpsError(
      "internal",
      `Failed to delete user: ${error.message}`,
    );
  }
});
