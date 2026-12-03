const {HttpsError} = require("firebase-functions/v2/https");

/**
 * Validates that a link request joins one parent and one non-parent account.
 * Returns the non-parent account ID regardless of who sent the request.
 *
 * @param {string} senderId
 * @param {{isParent?: boolean}} sender
 * @param {string} recipientId
 * @param {{isParent?: boolean}} recipient
 * @return {{childId: string, parentId: string}}
 */
function resolveConnectionRoles(senderId, sender, recipientId, recipient) {
  if (senderId === recipientId ||
      typeof sender?.isParent !== "boolean" ||
      typeof recipient?.isParent !== "boolean" ||
      sender.isParent === recipient.isParent) {
    throw new HttpsError(
        "failed-precondition",
        "A connection requires one parent and one non-parent account.",
    );
  }

  return sender.isParent ?
    {parentId: senderId, childId: recipientId} :
    {parentId: recipientId, childId: senderId};
}

module.exports = {resolveConnectionRoles};
