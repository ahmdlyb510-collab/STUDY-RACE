# STUDY RACE chat push setup

The Flutter app registers its FCM token in `profiles/{uid}.fcmToken` and calls the Worker after writing a chat message.

## One-time Cloudflare setup
1. Create a Cloudflare Worker named `study-race-chat-push`.
2. Paste `cloudflare/worker.js` as its code and deploy.
3. In Worker Settings → Variables and Secrets, add a **secret** named `FIREBASE_SERVICE_ACCOUNT_JSON`. Paste the JSON for a Firebase service account with only the required Firebase Cloud Messaging and Cloud Datastore permissions. Never put this JSON in the app or GitHub.
4. Copy the deployed Worker URL.

## Firebase service account
In Google Cloud Console for project `study-race-123`, create a dedicated service account. Grant only the permissions needed to read Firestore documents and send FCM messages (Cloud Datastore User plus Firebase Cloud Messaging API Admin, or equivalent least-privilege custom roles). Download its JSON key and add it only as the Cloudflare Worker secret above. Do not share it in chat.

## App endpoint
Replace `SET_CLOUDFLARE_WORKER_URL_HERE` in `lib/main.dart` with the Worker URL, commit, and rebuild the APK.

## Firebase
- Enable Firebase Cloud Messaging / Cloud Messaging API for the project.
- Ensure Android app config is current.
- Publish Firestore rules from `firestore.rules`. The existing profiles rule allows a signed-in user to update their own profile, including the token fields.
- Android 13+ asks for notification permission at runtime. On Android 8.1, enable notifications for STUDY RACE in Android system settings if they are disabled.

The Worker verifies Firebase ID tokens, checks that the sender belongs to the conversation, resolves the other member's token from Firestore, and sends through FCM HTTP v1. No Firebase Blaze plan or Cloud Functions is used. Do not expose the service-account secret.
