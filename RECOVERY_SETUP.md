# AML account recovery deployment

This recovery path must be deployed before the app exposes a recovery screen.

## Security model
- A trusted operator verifies AML outside the app and issues a 15-minute, one-use recovery code.
- The operator callable requires the Firebase Auth custom claim `recoveryAdmin: true`.
- The plaintext code is returned only to that trusted operator. Firestore stores only its SHA-256 hash in `account_recovery_codes`.
- The user signs in to a newly created account and redeems the code. The callable uses the Admin SDK to transfer the old profile, username ownership, and study-session ownership in one transaction.
- Do not grant `recoveryAdmin` from a client. Set it only with a trusted Admin SDK environment.

## Deploy
1. Ensure Firebase project `study-race-123` has the Blaze plan and Cloud Functions prerequisites enabled.
2. From a trusted environment with Firebase CLI authenticated to the project, run:
   `npm --prefix functions install`
   `firebase deploy --only functions --project study-race-123`
3. Enable Firebase App Check for the Android app and configure its production provider before invoking either callable.
4. Using a trusted Admin SDK environment, set the operator account's custom claim to `{ recoveryAdmin: true }`. Never ship service-account credentials in this repository or the app.
5. Verify the deployed functions and operator access before giving AML a code.

## Operator issuance
Call `issueAccountRecoveryCode` as the trusted operator with:
`{ oldUid: "<verified old AML Firebase UID>" }`
Deliver the returned code privately to AML after verifying her identity.

## User redemption
After AML signs into her new account, call `redeemAccountRecoveryCode` while authenticated with:
`{ code: "<one-time code>" }`

The function rejects expired/reused codes, validates that the old profile and username mapping both belong to AML's old UID, and refuses a conflicting destination profile. It preserves the original profile fields and session documents.

## Important
- The functions are source code only until deployed. Do not tell users recovery is live before deployment and verification.
- Never use username/name alone as proof of ownership.
- Keep `account_recovery_codes` inaccessible to clients. The current Firestore rules deny unspecified collections by default.


## One-time password setup for the existing AML UID (no Cloud Functions deploy)

If the original AML Auth user still exists, a trusted project owner can attach a password directly to that same Firebase Auth UID. This preserves the UID, profile, and study-session ownership and does not require deploying Cloud Functions or upgrading to Blaze.

1. Verify AML's identity with her through a trusted channel before setting credentials.
2. In a trusted admin environment, install dependencies with `npm --prefix functions install`.
3. Provide Firebase Admin Application Default Credentials locally (keep the service-account file outside this repository), and set `AML_NEW_PASSWORD` in that environment only.
4. Run `node functions/set_aml_password.cjs` from the repository root.
5. The script checks that `profiles/<old UID>` identifies as AML and `usernames/aml` points to the exact old UID before updating Firebase Authentication. It refuses mismatched or already-migrated records.

The script uses the existing login email convention `aml@study-race.app` and updates the existing Auth user; it does not create a replacement account. Never put the password, service-account JSON, or credentials in GitHub source, chat, or screenshots.

This utility is not self-executing: the password change is complete only after a trusted operator runs it successfully and confirms the success output.
