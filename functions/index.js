const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

exports.sendSessionNotification = functions.https.onCall(async (data, context) => {
  const groupId = data.groupId;

  if (!groupId) {
    throw new functions.https.HttpsError("invalid-argument", "Group ID is required.");
  }

  // جلب أعضاء المجموعة من Firestore
  const groupDoc = await admin.firestore().collection("groups").doc(groupId).get();

  if (!groupDoc.exists) {
    throw new functions.https.HttpsError("not-found", "Group not found.");
  }

  const members = groupDoc.data().members || [];

  const tokens = [];

  for (const uid of members) {
    const userDoc = await admin.firestore().collection("users").doc(uid).get();
    const token = userDoc.data()?.fcmToken;
    if (token) {
      tokens.push(token);
    }
  }

  if (tokens.length === 0) {
    return { message: "No tokens found for group members." };
  }

  const message = {
    notification: {
      title: "New Session Started",
      body: "Join the session now!",
    },
    tokens: tokens,
    data: {
      type: "group_session",
      groupId: groupId,
    },
  };

  const response = await admin.messaging().sendMulticast(message);

  return { successCount: response.successCount, failureCount: response.failureCount };
});
