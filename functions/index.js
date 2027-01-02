const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue, Timestamp } = require("firebase-admin/firestore");
const crypto = require("node:crypto");

initializeApp();
const db = getFirestore();
const REGION = "europe-west1";
const CODE_TTL_MS = 15 * 60 * 1000;
const MAX_SESSIONS_PER_RECOVERY = 450;

function hashCode(code) {
  return crypto.createHash("sha256").update(code, "utf8").digest("hex");
}

function requireSignedIn(request) {
  if (!request.auth) throw new HttpsError("unauthenticated", "سجّل الدخول أولاً.");
  return request.auth.uid;
}

// Callable only by a trusted operator whose Firebase Auth custom claims contain
// recoveryAdmin: true. Never grant this claim from the client application.
exports.issueAccountRecoveryCode = onCall({ region: REGION, enforceAppCheck: true }, async (request) => {
  requireSignedIn(request);
  if (request.auth.token.recoveryAdmin !== true) {
    throw new HttpsError("permission-denied", "غير مصرح بإصدار رمز استرداد.");
  }

  const oldUid = typeof request.data?.oldUid === "string" ? request.data.oldUid.trim() : "";
  if (!oldUid || oldUid.length > 128) {
    throw new HttpsError("invalid-argument", "معرّف الحساب القديم غير صالح.");
  }

  const oldProfile = await db.collection("profiles").doc(oldUid).get();
  if (!oldProfile.exists || String(oldProfile.get("username") || "").toLowerCase() !== "aml") {
    throw new HttpsError("not-found", "لم يتم العثور على ملف AML القديم.");
  }

  const code = crypto.randomBytes(24).toString("base64url");
  const codeHash = hashCode(code);
  const expiresAt = Timestamp.fromMillis(Date.now() + CODE_TTL_MS);
  await db.collection("account_recovery_codes").doc(codeHash).create({
    oldUid,
    username: "aml",
    createdBy: request.auth.uid,
    createdAt: FieldValue.serverTimestamp(),
    expiresAt,
    used: false
  });

  // Return the plaintext code only to the trusted operator that issued it.
  return { code, expiresAt: expiresAt.toDate().toISOString() };
});

exports.redeemAccountRecoveryCode = onCall({ region: REGION, enforceAppCheck: true }, async (request) => {
  const newUid = requireSignedIn(request);
  const code = typeof request.data?.code === "string" ? request.data.code.trim() : "";
  if (!/^[A-Za-z0-9_-]{30,40}$/.test(code)) {
    throw new HttpsError("invalid-argument", "رمز الاسترداد غير صالح.");
  }

  const codeRef = db.collection("account_recovery_codes").doc(hashCode(code));
  const result = await db.runTransaction(async (tx) => {
    const codeSnap = await tx.get(codeRef);
    if (!codeSnap.exists) throw new HttpsError("not-found", "رمز الاسترداد غير صحيح أو مستخدم.");
    const data = codeSnap.data();
    if (data.used === true || !(data.expiresAt instanceof Timestamp) || data.expiresAt.toMillis() <= Date.now()) {
      throw new HttpsError("failed-precondition", "انتهت صلاحية الرمز أو تم استخدامه.");
    }

    const oldUid = data.oldUid;
    if (typeof oldUid !== "string" || oldUid === newUid) {
      throw new HttpsError("failed-precondition", "لا يمكن استرداد هذا الحساب.");
    }

    const oldProfileRef = db.collection("profiles").doc(oldUid);
    const newProfileRef = db.collection("profiles").doc(newUid);
    const usernameRef = db.collection("usernames").doc("aml");
    const [oldProfileSnap, newProfileSnap, usernameSnap, sessionsSnap] = await Promise.all([
      tx.get(oldProfileRef),
      tx.get(newProfileRef),
      tx.get(usernameRef),
      tx.get(db.collection("study_sessions").where("uid", "==", oldUid).limit(MAX_SESSIONS_PER_RECOVERY + 1))
    ]);

    if (!oldProfileSnap.exists || String(oldProfileSnap.get("username") || "").toLowerCase() !== "aml") {
      throw new HttpsError("failed-precondition", "ملف AML القديم غير متاح.");
    }
    if (newProfileSnap.exists && String(newProfileSnap.get("username") || "").toLowerCase() !== "aml") {
      throw new HttpsError("already-exists", "الحساب الجديد يحتوي بالفعل على ملف مستخدم.");
    }
    if (!usernameSnap.exists || usernameSnap.get("uid") !== oldUid) {
      throw new HttpsError("failed-precondition", "ملكية اسم AML لا تطابق الحساب القديم.");
    }
    if (sessionsSnap.size > MAX_SESSIONS_PER_RECOVERY) {
      throw new HttpsError("resource-exhausted", "سجلات الحساب كثيرة؛ يلزم ترحيل إداري مجزأ.");
    }

    const oldProfile = oldProfileSnap.data();
    tx.set(newProfileRef, {
      ...oldProfile,
      uid: newUid,
      username: "aml",
      usernameLower: "aml",
      recoveredFromUid: oldUid,
      recoveredAt: FieldValue.serverTimestamp()
    }, { merge: true });
    tx.update(oldProfileRef, {
      migratedToUid: newUid,
      migratedAt: FieldValue.serverTimestamp()
    });
    tx.update(usernameRef, { uid: newUid });
    for (const sessionDoc of sessionsSnap.docs) {
      tx.update(sessionDoc.ref, { uid: newUid });
    }
    tx.update(codeRef, {
      used: true,
      usedBy: newUid,
      usedAt: FieldValue.serverTimestamp()
    });
    return { totalSeconds: Number(oldProfile.totalSeconds || 0), sessionCount: sessionsSnap.size };
  });

  return { ok: true, username: "aml", totalSeconds: result.totalSeconds, movedSessions: result.sessionCount };
});
