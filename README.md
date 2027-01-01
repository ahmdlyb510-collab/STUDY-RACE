# STUDY RACE

Arabic-first Flutter study timer with rewards, accounts, and a shared study leaderboard.

## App features
- Study timer with 25, 30, 50, and 90 minute focus presets plus custom focus duration.
- Local session history and today / week / month summaries.
- Automatic local saving through app restarts.
- One point per 10 minutes of recorded study and a points shop for themes and profile badge.
- Arabic RTL interface, animations, sound and haptic feedback.
- Google sign-in with Firebase Authentication.
- Unique username reservation in Firestore.
- Shared leaderboard for today, the last 7 days, and the current month.
- Gold, silver, and bronze markers for the top three.
- In-app rank-up message when the signed-in user moves up the leaderboard.

## Required Firebase setup
The Android app uses the separate Firebase project **study-race-123**. Keep TOKO on its own Firebase project.

1. In Firebase Console, open the STUDY-RACE project.
2. Open **Build → Firestore Database → Create database**. Choose a region and create the database.
3. Open the Firestore **Rules** tab, copy the contents of `firestore.rules` from this repository, paste them into the rules editor, and publish.
4. In **Authentication → Sign-in method**, make sure Google is enabled.
5. In **Project settings → Your apps → Android app**, add the SHA-1 and SHA-256 fingerprints for the release signing certificate used by the build. Download the refreshed `google-services.json` and replace `android/app/google-services.json` in this repository if Firebase gives you a new file.
6. Sign in with Google in the app and choose a unique username. Study sessions are uploaded after pausing a session.

## Important limitations
- Shared leaderboard data is based on uploaded study sessions. The app currently keeps points, purchased items, and session history locally; those are not yet synchronized between devices.
- Rank-up messages are in-app messages while the leaderboard is open, not push notifications when the app is closed.
- The leaderboard currently reads the latest 500 sessions. A production-scale deployment should move aggregation and rank notifications to trusted backend functions.
- Google sign-in and Firestore must be tested in the installed APK after the Firebase setup above.

## Build APK
Push to `main` or run **Build Android APK** under GitHub Actions. When the workflow succeeds, download the artifact named `STUDY-RACE-android` from that run.
