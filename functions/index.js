const {initializeApp} = require("firebase-admin/app");
const {getFirestore} = require("firebase-admin/firestore");
const {FieldValue} = require("firebase-admin/firestore");
const {getStorage} = require("firebase-admin/storage");
const {createHash} = require("node:crypto");
const {setGlobalOptions} = require("firebase-functions/v2");
const {HttpsError, onCall} = require("firebase-functions/v2/https");
const {defineSecret} = require("firebase-functions/params");
const logger = require("firebase-functions/logger");

const {
  createPersonalizedStoryForUser,
  ensureSharedThemeStories,
} = require("./story");
const {resolveConnectionRoles} = require("./connection");

initializeApp();
setGlobalOptions({maxInstances: 10});
const openaiApiKey = defineSecret("OPENAI_API_KEY");

function requireUser(request) {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "You must be signed in.");
  }
  return request.auth.uid;
}

function requestIdFor(firstId, secondId) {
  return createHash("sha256")
      .update([firstId, secondId].sort().join(":"))
      .digest("hex");
}

exports.sendLinkRequest = onCall(async (request) => {
  const senderId = requireUser(request);
  const email = typeof request.data?.email === "string" ?
    request.data.email.trim().toLowerCase() : "";
  if (!email) {
    throw new HttpsError("invalid-argument", "Enter an account email.");
  }

  const firestore = getFirestore();
  const [senderSnapshot, recipientQuery] = await Promise.all([
    firestore.collection("accounts").doc(senderId).get(),
    firestore.collection("accounts")
        .where("emailLower", "==", email)
        .limit(1)
        .get(),
  ]);
  if (!senderSnapshot.exists || recipientQuery.empty) {
    throw new HttpsError(
        "not-found",
        "No compatible account was found for that email.",
    );
  }

  const recipientSnapshot = recipientQuery.docs[0];
  const sender = senderSnapshot.data();
  const recipient = recipientSnapshot.data();
  const {childId} = resolveConnectionRoles(
      senderId,
      sender,
      recipientSnapshot.id,
      recipient,
  );
  const existingLink = await firestore
      .collection("accountLinks")
      .doc(childId)
      .get();
  if (existingLink.exists) {
    throw new HttpsError(
        "already-exists",
        "The non-parent account is already linked.",
    );
  }

  const requestRef = firestore
      .collection("linkRequests")
      .doc(requestIdFor(senderId, recipientSnapshot.id));
  await firestore.runTransaction(async (transaction) => {
    const existing = await transaction.get(requestRef);
    if (existing.data()?.status === "pending") {
      throw new HttpsError(
          "already-exists",
          "A request between these accounts is already pending.",
      );
    }
    transaction.set(requestRef, {
      senderId,
      recipientId: recipientSnapshot.id,
      senderName: sender?.name || "Account",
      recipientName: recipient?.name || "Account",
      senderIsParent: sender?.isParent === true,
      status: "pending",
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
  });
  return {requestId: requestRef.id};
});

exports.respondToLinkRequest = onCall(async (request) => {
  const userId = requireUser(request);
  const requestId = typeof request.data?.requestId === "string" ?
    request.data.requestId.trim() : "";
  const action = request.data?.action;
  if (!requestId || !["accept", "decline", "cancel"].includes(action)) {
    throw new HttpsError("invalid-argument", "Invalid request response.");
  }

  const firestore = getFirestore();
  const requestRef = firestore.collection("linkRequests").doc(requestId);
  await firestore.runTransaction(async (transaction) => {
    const linkRequestSnapshot = await transaction.get(requestRef);
    const linkRequest = linkRequestSnapshot.data();
    if (!linkRequestSnapshot.exists || linkRequest?.status !== "pending") {
      throw new HttpsError("not-found", "This request is no longer pending.");
    }
    if (action === "cancel" && linkRequest.senderId !== userId) {
      throw new HttpsError("permission-denied", "Only the sender can cancel.");
    }
    if (["accept", "decline"].includes(action) &&
        linkRequest.recipientId !== userId) {
      throw new HttpsError(
          "permission-denied",
          "Only the recipient can respond.",
      );
    }
    if (action !== "accept") {
      transaction.update(requestRef, {
        status: action === "cancel" ? "cancelled" : "declined",
        updatedAt: FieldValue.serverTimestamp(),
      });
      return;
    }

    const senderRef = firestore.collection("accounts").doc(linkRequest.senderId);
    const recipientRef = firestore
        .collection("accounts")
        .doc(linkRequest.recipientId);
    const [senderSnapshot, recipientSnapshot] = await Promise.all([
      transaction.get(senderRef),
      transaction.get(recipientRef),
    ]);
    const sender = senderSnapshot.data();
    const recipient = recipientSnapshot.data();
    if (!senderSnapshot.exists || !recipientSnapshot.exists ||
        sender?.isParent === recipient?.isParent) {
      throw new HttpsError(
          "failed-precondition",
          "These accounts can no longer be linked.",
      );
    }
    const parentId = sender?.isParent ? linkRequest.senderId :
      linkRequest.recipientId;
    const childId = sender?.isParent ? linkRequest.recipientId :
      linkRequest.senderId;
    const parent = sender?.isParent ? sender : recipient;
    const child = sender?.isParent ? recipient : sender;
    const linkRef = firestore.collection("accountLinks").doc(childId);
    const existingLink = await transaction.get(linkRef);
    if (existingLink.exists) {
      throw new HttpsError(
          "already-exists",
          "The non-parent account is already linked.",
      );
    }
    transaction.set(linkRef, {
      parentId,
      childId,
      parentName: parent?.name || "Parent",
      childName: child?.name || "Reader",
      linkedAt: FieldValue.serverTimestamp(),
    });
    transaction.update(requestRef, {
      status: "accepted",
      updatedAt: FieldValue.serverTimestamp(),
    });
  });
  return {status: action};
});

exports.unlinkAccount = onCall(async (request) => {
  const userId = requireUser(request);
  const requestedChildId = typeof request.data?.childId === "string" ?
    request.data.childId.trim() : "";
  const firestore = getFirestore();
  const actorSnapshot = await firestore.collection("accounts").doc(userId).get();
  const actor = actorSnapshot.data();
  if (!actorSnapshot.exists) {
    throw new HttpsError("not-found", "Account not found.");
  }
  const childId = actor?.isParent ? requestedChildId : userId;
  if (!childId) {
    throw new HttpsError("invalid-argument", "Choose a linked account.");
  }
  const linkRef = firestore.collection("accountLinks").doc(childId);
  const linkSnapshot = await linkRef.get();
  const link = linkSnapshot.data();
  if (!linkSnapshot.exists ||
      (link?.parentId !== userId && link?.childId !== userId)) {
    throw new HttpsError("permission-denied", "This account is not linked.");
  }
  if (!actor?.isParent) {
    const profile = await firestore.collection("userProfiles").doc(userId).get();
    if ((profile.data()?.age ?? 0) < 14) {
      throw new HttpsError(
          "failed-precondition",
          "Children under 14 cannot unlink the parent account.",
      );
    }
  }
  await linkRef.delete();
  return {unlinked: true};
});

exports.createPersonalizedStory = onCall({
  secrets: [openaiApiKey],
  timeoutSeconds: 300,
}, async (request) => {
  logger.info("Story generation request received", {
    authenticated: Boolean(request.auth),
    appCheckPresent: Boolean(request.app),
  });

  if (!request.auth) {
    logger.warn("Story generation rejected: unauthenticated");
    throw new HttpsError(
        "unauthenticated",
        "You must be signed in to create a story.",
    );
  }

  try {
    const profileId = typeof request.data?.profileId === "string" ?
      request.data.profileId.trim() : "";
    if (!profileId) {
      throw new HttpsError("invalid-argument", "A reader profile is required.");
    }
    const firestore = getFirestore();
    const profileSnapshot = await firestore
        .collection("userProfiles")
        .doc(profileId)
        .get();
    if (!profileSnapshot.exists ||
        profileSnapshot.data()?.ownerId !== request.auth.uid) {
      throw new HttpsError(
          "permission-denied",
          "You do not have access to this reader profile.",
      );
    }
    const storyId = await createPersonalizedStoryForUser({
      firestore,
      storageBucket: getStorage().bucket(),
      userId: profileId,
    });
    logger.info("Story generation request completed", {storyId});
    return {storyId};
  } catch (error) {
    logger.error("Story generation request failed", {
      name: error?.name,
      code: error?.code,
      status: error?.status,
      type: error?.type,
      message: error?.message,
      requestId: error?.request_id,
      stack: error?.stack,
      causeName: error?.cause?.name,
      causeCode: error?.cause?.code,
      causeStatus: error?.cause?.status,
      causeType: error?.cause?.type,
      causeMessage: error?.cause?.message,
      causeRequestId: error?.cause?.request_id,
    });
    if (error?.code === "profile-not-ready") {
      throw new HttpsError(
          "failed-precondition",
          "Complete onboarding before creating a story.",
      );
    }
    if (error?.code === "generation-failed") {
      throw new HttpsError(
          "internal",
          "The story could not be generated. Please try again.",
      );
    }
    throw error;
  }
});

exports.ensureSharedThemeStories = onCall({
  secrets: [openaiApiKey],
  timeoutSeconds: 540,
}, async (request) => {
  if (!request.auth && process.env.FUNCTIONS_EMULATOR !== "true") {
    throw new HttpsError(
        "unauthenticated",
        "You must be signed in to load shared stories.",
    );
  }

  try {
    const results = await ensureSharedThemeStories({
      firestore: getFirestore(),
      storageBucket: getStorage().bucket(),
    });
    logger.info("Shared theme stories are ready", {results});
    return {results};
  } catch (error) {
    logger.error("Shared theme story generation failed", {
      code: error?.code,
      message: error?.message,
      stack: error?.stack,
    });
    throw new HttpsError(
        "internal",
        "The shared stories could not be prepared. Please try again.",
    );
  }
});
