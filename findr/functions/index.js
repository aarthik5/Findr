/**
 * Findr — Cloud Functions
 *
 * Server-side functions for secure OTP generation, handover confirmation,
 * and real-time push notifications via FCM.
 */

const functions = require("firebase-functions");
const admin = require("firebase-admin");
const crypto = require("crypto");

admin.initializeApp();
const db = admin.firestore();

// ─── HELPER ──────────────────────────────────────────────────────────────────

/**
 * Sends a push notification to a specific user by fetching their FCM token.
 */
async function sendNotification(userId, title, body, data = {}) {
  const userDoc = await db.collection("users").doc(userId).get();
  if (!userDoc.exists) return;

  const token = userDoc.data().fcmToken;
  if (!token) return;

  try {
    await admin.messaging().send({
      notification: { title, body },
      data,
      token,
      apns: {
        payload: {
          aps: {
            sound: "default",
            badge: 1,
          },
        },
      },
      android: {
        priority: "high",
        notification: {
          sound: "default",
        },
      },
    });
  } catch (err) {
    console.error(`Failed to send notification to ${userId}:`, err.message);
  }
}

// ─── OTP GENERATION ──────────────────────────────────────────────────────────

exports.generateOTP = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "Must be authenticated to generate OTP."
    );
  }

  const { claimId } = data;
  if (!claimId) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "claimId is required."
    );
  }

  const claimDoc = await db.collection("claims").doc(claimId).get();
  if (!claimDoc.exists) {
    throw new functions.https.HttpsError("not-found", "Claim not found.");
  }

  const claim = claimDoc.data();

  const itemDoc = await db.collection("items").doc(claim.itemId).get();
  if (!itemDoc.exists || itemDoc.data().finderId !== context.auth.uid) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "Only the finder can generate OTP."
    );
  }

  const otp = crypto.randomInt(100000, 999999).toString();
  const otpHash = crypto.createHash("sha256").update(otp).digest("hex");

  const expiresAt = admin.firestore.Timestamp.fromDate(
    new Date(Date.now() + 15 * 60 * 1000)
  );

  await db.collection("claims").doc(claimId).update({
    otp: otp,
    otpHash: otpHash,
    status: "approved",
    expiresAt: expiresAt,
    otpAttempts: 0,
  });

  // Notify the claimant that their claim was approved
  const item = itemDoc.data();
  await sendNotification(
    claim.claimantId,
    "🎉 Claim Approved!",
    `Your claim for "${item.description}" has been approved. Check your app for the OTP.`,
    { type: "claim_approved", claimId }
  );

  return { otp, expiresAt: expiresAt.toDate().toISOString() };
});

// ─── CONFIRM HANDOVER ────────────────────────────────────────────────────────

exports.confirmHandover = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Must be authenticated.");
  }

  const { claimId, otpVerified, idCardVerified, nameVerified, faceVerified } = data;

  if (!claimId) {
    throw new functions.https.HttpsError("invalid-argument", "claimId is required.");
  }

  const claimDoc = await db.collection("claims").doc(claimId).get();
  if (!claimDoc.exists) {
    throw new functions.https.HttpsError("not-found", "Claim not found.");
  }

  const claim = claimDoc.data();

  const itemDoc = await db.collection("items").doc(claim.itemId).get();
  if (!itemDoc.exists || itemDoc.data().finderId !== context.auth.uid) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "Only the finder can confirm handover."
    );
  }

  if (claim.expiresAt && claim.expiresAt.toDate() < new Date()) {
    throw new functions.https.HttpsError(
      "deadline-exceeded",
      "OTP has expired. Please generate a new one."
    );
  }

  if (!otpVerified || !idCardVerified || !nameVerified || !faceVerified) {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "All 4 verification checks must pass before confirming handover."
    );
  }

  await db.collection("claims").doc(claimId).update({
    otpVerified: true,
    idCardVerified: true,
    nameVerified: true,
    faceVerified: true,
    allChecksPassed: true,
    status: "completed",
  });

  await db.collection("items").doc(claim.itemId).update({ status: "returned" });

  return { success: true, message: "Handover confirmed successfully." };
});

// ─── VERIFY OTP ──────────────────────────────────────────────────────────────

exports.verifyOTP = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Must be authenticated.");
  }

  const { claimId, otpCode } = data;

  const claimDoc = await db.collection("claims").doc(claimId).get();
  if (!claimDoc.exists) {
    throw new functions.https.HttpsError("not-found", "Claim not found.");
  }

  const claim = claimDoc.data();

  if ((claim.otpAttempts || 0) >= 3) {
    throw new functions.https.HttpsError(
      "resource-exhausted",
      "Maximum OTP attempts exceeded. Claim has been locked."
    );
  }

  if (claim.expiresAt && claim.expiresAt.toDate() < new Date()) {
    throw new functions.https.HttpsError("deadline-exceeded", "OTP has expired.");
  }

  const inputHash = crypto.createHash("sha256").update(otpCode).digest("hex");
  if (inputHash !== claim.otpHash) {
    await db.collection("claims").doc(claimId).update({
      otpAttempts: (claim.otpAttempts || 0) + 1,
    });
    throw new functions.https.HttpsError("invalid-argument", "Invalid OTP code.");
  }

  return { verified: true };
});

// ─── FCM TRIGGER: NEW ITEM POSTED ────────────────────────────────────────────

exports.onNewItem = functions.firestore
  .document("items/{itemId}")
  .onCreate(async (snapshot) => {
    const item = snapshot.data();
    const category = item.category || "item";
    const description = item.description || "something";

    // Send to all users subscribed to the 'new_items' topic
    try {
      await admin.messaging().send({
        notification: {
          title: "📦 New Item Found!",
          body: `Someone just posted a found ${category}: "${description.substring(0, 60)}"`,
        },
        topic: "new_items",
        apns: { payload: { aps: { sound: "default" } } },
        android: { priority: "high" },
      });
    } catch (err) {
      console.error("Failed to send new item notification:", err.message);
    }
  });

// ─── FCM TRIGGER: NEW CHAT MESSAGE ───────────────────────────────────────────

exports.onNewMessage = functions.firestore
  .document("chats/{chatId}/messages/{messageId}")
  .onCreate(async (snapshot, context) => {
    const message = snapshot.data();
    const senderId = message.senderId;
    const text = message.text || "New message";

    // Get chat to find the recipient
    const chatDoc = await db.collection("chats").doc(context.params.chatId).get();
    if (!chatDoc.exists) return;

    const participants = chatDoc.data().participants || [];
    const recipientId = participants.find((id) => id !== senderId);
    if (!recipientId) return;

    // Get name of sender for the notification
    const senderDoc = await db.collection("users").doc(senderId).get();
    const senderName = senderDoc.exists ? senderDoc.data().name || "Someone" : "Someone";

    await sendNotification(
      recipientId,
      `💬 ${senderName}`,
      text.length > 80 ? text.substring(0, 77) + "..." : text,
      { type: "new_message", chatId: context.params.chatId }
    );
  });
