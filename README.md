# STUDY RACE

Arabic-first Flutter study timer with local progress, rewards, and a points shop.

## Included in the current build
- Study timer with 25, 30, 50, and 90 minute focus presets.
- Custom focus duration (1–600 minutes).
- Local session history and today / week / month study summaries.
- Study time continues to be saved on the device through app restarts.
- One point earned for every 10 minutes of recorded study.
- Local points shop with unlockable color themes and a profile badge.
- Animated screen transitions, timer animation, system sound and haptic feedback.
- Arabic right-to-left interface and the profile name `YOUSEF 🔨`.

## Important current limitation
Google sign-in is now wired to Firebase Authentication. Study time, points, inventory, and session history are still stored locally on the device; globally unique username reservation, cross-device sync, a shared all-user leaderboard, and overtake notifications are not active. The leaderboard screen is clearly labelled as local stats and does not show fabricated users.

The Android build configures the Google Services Gradle plugin and uses the separate STUDY-RACE Firebase project. Firestore and secure database rules are still required for shared leaderboards and usernames. Keep TOKO on its separate Firebase project.

## Build APK
Push to the `main` branch or run **Build Android APK** under GitHub Actions. When the workflow succeeds, download the artifact named `STUDY-RACE-android` from that run.
