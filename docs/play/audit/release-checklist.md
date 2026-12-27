# Release checklist (19 December 2026)

Stack: Flutter 3.44.1 (Dart ^3.12), Android. applicationId `com.fitboxsports.app`,
versionName 1.3.1, versionCode 6, minSdk 26, targetSdk 36 (pinned), compileSdk 36.
Bundle: `build/app/outputs/bundle/release/app-release.aab` (73.8 MB).
Details and policy links: [audit.md](audit.md).

## Backend and services
- App API `https://fit-box-app.vercel.app` (`APP_API_BASE` override), website API
  `https://fit-box-sports-website-efns.vercel.app` (login, profile, OTP).
- Third parties: Google Maps SDK, Firebase Core and Cloud Messaging, Google Sign-In.
  No analytics or crash SDK. The Firebase and Google OAuth client IDs are public identifiers.
- Both backends reachable on 19 Dec: `/health` 200, `/api/config/points` 200, protected
  routes return 401 without a token. Login, sign-up and workout upload were **not** called
  (they would create or change production data).

| Item | Result |
|---|---|
| Release points at production, no localhost / 10.0.2.2 / tunnel | PASS |
| HTTPS only (`usesCleartextTraffic="false"`, all URLs https) | PASS |
| No secrets hardcoded in the app | PASS |
| Production backends reachable | PASS |
| Core flows traced to backend (sign-up, login, run record and sync, profile, logout, delete) | PASS, with notes below |
| Signing config reads `android/key.properties` | PASS |
| Upload keystore exists | **FAIL, you must create it** |
| Keystore and passwords not in git | PASS |
| targetSdk 36 or higher | PASS (pinned) |
| Unused permissions removed | PASS |
| `allowBackup` off | PASS (fixed) |
| Icon, adaptive and monochrome icon, launch screen | PASS |
| Debug logging and dev flags off | PASS |
| Account creation has in-app deletion | PASS |
| 16 KB page alignment | PASS |
| R8, mapping and native symbols | PASS |
| .aab builds | PASS |

Flow notes: Apple sign-in on iOS is "coming soon"; the run summary shows sample data when it
has no run; the daily reminder never fires on Android; sync failures are silent.

## Blocking, but not fixable in this repo or without a new feature
1. **Website `/api/auth/google` accepts a name and email with no Google token**: anyone can
   sign in as anyone. Website repo fix.
2. **Server trusts run distance and route**: invented runs earn points and prize territory.
   Backend fix (the backend was out of scope).
3. **User-visible names have no terms acceptance, report, block, filter or takedown.** New features.
4. **Terms and privacy policy need updating** (they cover the website, not the app).
5. **No age screen**, while policy and listing disagree on the minimum age.

## You must prepare in Play Console
- Upload key: `keytool -genkey -v -keystore fitbox-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`, then `android/key.properties`; enable Play App Signing; add its SHA-1 to Firebase and the Maps key.
- Privacy policy URL `https://www.fitboxsports.in/privacy` (update it first).
- Data safety answers: [../data-safety.md](../data-safety.md).
- Account deletion web URL: `https://www.fitboxsports.in/account` (needs sign-in; also offer the email route).
- Reviewer test account (email and password, a few saved runs) in App access.
- Screenshots (at least 2 phone shots; 4 or more recommended), icon 512 and feature graphic 1024x500 are in `store/`.
- Health apps, foreground service (location), content rating and target audience declarations: [../console-checklist.md](../console-checklist.md).
- Register as an organisation, or run a 12-tester, 14-day closed test.
