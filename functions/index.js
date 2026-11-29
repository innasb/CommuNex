const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();

/**
 * Sends an FCM push notification whenever a new message is created
 * in conversations/{conversationId}/messages/{messageId}.
 */
exports.onMessageCreated = onDocumentCreated(
  "conversations/{conversationId}/messages/{messageId}",
  async (event) => {
    const message = event.data?.data();
    if (!message) return;

    const { conversationId } = event.params;
    const senderEmail = message.senderEmail;

    const convDoc = await admin
      .firestore()
      .collection("conversations")
      .doc(conversationId)
      .get();

    if (!convDoc.exists) return;

    const participants = convDoc.data().participants || [];
    const recipientEmail = participants.find((email) => email !== senderEmail);
    if (!recipientEmail) return;

    // Look up recipient's FCM token
    const recipientQuery = await admin
      .firestore()
      .collection("users")
      .where("email", "==", recipientEmail)
      .limit(1)
      .get();

    if (recipientQuery.empty) return;
    const recipient = recipientQuery.docs[0].data();
    const fcmToken = recipient.fcmToken;
    if (!fcmToken) return;

    // Look up sender display name
    const senderQuery = await admin
      .firestore()
      .collection("users")
      .where("email", "==", senderEmail)
      .limit(1)
      .get();

    const senderName = !senderQuery.empty
      ? senderQuery.docs[0].data().displayName || senderEmail
      : senderEmail;

    const body =
      message.type === "image" ? "📷 Sent a photo" : message.content || "";

    await admin.messaging().send({
      token: fcmToken,
      notification: {
        title: senderName,
        body,
      },
      data: {
        conversationId,
        senderEmail,
        recipientEmail,
      },
    });
  }
);
