/**
 * One-time admin utility: attach a password to AML's existing Firebase Auth UID.
 * Run only by the trusted Firebase project owner after verifying AML's identity.
 * Never commit credentials or the password to the repository.
 */
const admin = require('firebase-admin');

const OLD_UID = 'pyiMqlrC8ybWRLYNA77koUzxfzU2';
const USERNAME = 'aml';
const EMAIL = 'aml@study-race.app';

async function main() {
  const password = process.env.AML_NEW_PASSWORD;
  if (!password || password.length < 6) {
    throw new Error('Set AML_NEW_PASSWORD to a new password of at least 6 characters.');
  }

  // Uses Application Default Credentials. Keep the service-account file outside the repo.
  admin.initializeApp({ credential: admin.credential.applicationDefault() });
  const auth = admin.auth();
  const db = admin.firestore();

  const [authUser, profileSnap, usernameSnap] = await Promise.all([
    auth.getUser(OLD_UID),
    db.collection('profiles').doc(OLD_UID).get(),
    db.collection('usernames').doc(USERNAME).get(),
  ]);

  if (!profileSnap.exists || String(profileSnap.get('username') || '').toLowerCase() !== USERNAME) {
    throw new Error('Safety check failed: the old UID does not have the expected AML profile.');
  }
  if (!usernameSnap.exists || usernameSnap.get('uid') !== OLD_UID) {
    throw new Error('Safety check failed: usernames/aml does not point to the old UID.');
  }
  if (profileSnap.get('migratedToUid')) {
    throw new Error('Safety check failed: this profile is already marked as migrated.');
  }

  const existing = await auth.getUserByEmail(EMAIL).catch((err) => {
    if (err.code === 'auth/user-not-found') return null;
    throw err;
  });
  if (existing && existing.uid !== OLD_UID) {
    throw new Error('Safety check failed: the AML login email is already assigned to another UID.');
  }

  // Update the existing user, preserving the UID and all Firestore records linked to it.
  await auth.updateUser(OLD_UID, { email: EMAIL, password });
  console.log('SUCCESS: password attached to the existing AML account.');
  console.log('UID preserved:', OLD_UID);
}

main().catch((err) => {
  console.error('AML account update was not completed:', err.message);
  process.exitCode = 1;
});
