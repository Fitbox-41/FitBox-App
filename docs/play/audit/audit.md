# FitBox: Google Play readiness and compliance audit

Date: 17 to 19 December 2026. Read-only: no app code was changed for this audit.
Evidence: this repo (`main` plus `redesign/os-ui`), the public website and admin
repos (`Fitbox-41/FitBox-Sports-Website`, `Fitbox-41/Admin`, both read at
24 Sep 2026 commits), the live website bundle, and `GET /health` on the app
backend (reports commit `22e8848`, matching `main`).

Ratings: PASS, FAIL, RISK, UNKNOWN. Effort: S (hours), M (days), L (weeks).
Policy pages were read on 16 to 17 December 2026 unless noted. No page shows its
own effective date except where stated. Not tested live: nothing was sent to
production; every backend claim below is from source.

**Not legal advice.** Items marked LAWYER need an Indian lawyer.

## Must fix before submitting (ranked)

| # | Finding | Area |
|---|---|---|
| 1 | Website `POST /api/auth/google` signs in anyone from a name and email alone | A/C |
| 2 | No terms acceptance, report, block, filter or takedown for user-visible names | D |
| 3 | Points and the weekly prize can be earned with invented runs | E |
| 4 | Privacy policy understates what other players see; Terms do not cover the app | C/E |
| 5 | No upload key; no age screen although the policy says under-18 need permission | A/F |
| 6 | Reminder never fires on Android; two controls promise things that do not work | A |

## A. Build and technical

| Check | Result | Evidence | Fix |
|---|---|---|---|
| target/compile SDK 36 | PASS | Merged manifest `targetSdkVersion="36"`; `android/app/build.gradle.kts:36` `compileSdk = maxOf(..., 36)`. Rule: 31 Aug 2026 for new apps and updates, https://support.google.com/googleplay/android-developer/answer/11926878 | none |
| `targetSdk` pinned | RISK | `build.gradle.kts` uses `flutter.targetSdkVersion`, so a Flutter upgrade can change it | Pin `targetSdk = 36` (S) |
| AAB release build | PASS | `flutter build appbundle --release` built 73.8 MB on 19 Dec | none |
| R8 and shrink | PASS | `isMinifyEnabled`, `isShrinkResources` true; `mapping.txt` produced; native debug symbols in `BUNDLE-METADATA` | Keep `mapping.txt` per release (S) |
| Upload-key signing | FAIL | Bundle signed `CN=Android Debug`. No `key.properties` exists. File is gitignored (`android/.gitignore`) and no key was ever committed | Create key per `android/RELEASE.md`; enable Play App Signing (S). Rules: https://support.google.com/googleplay/android-developer/answer/9842756 |
| versionCode / name | PASS | `1.3.1+6`, manifest `versionCode=6` | Increment each upload |
| applicationId | PASS | `com.fitboxsports.app`. Kotlin namespace is `com.fitboxsports.fitbox`, which is harmless | Final once published; cannot change |
| 16 KB pages | PASS | `llvm-readelf -lW` LOAD alignment: arm64-v8a and x86_64 `libapp.so` and `libflutter.so` `0x10000`, `libdartjni.so` `0x4000`. Rule: https://developer.android.com/guide/practices/page-sizes (enforced for updates from 1 Feb 2027). Not run on a 16 KB device | Run on a 16 KB emulator image when one is available (S) |
| Cleartext | PASS | No `usesCleartextTraffic` or network config; apps targeting 28 or higher block cleartext by default (https://developer.android.com/privacy-and-security/security-config). All app URLs are `https://` (`lib/src/core/config/app_config.dart`) | none |
| Exported components | PASS | Exported: `MainActivity`, the home-screen widget receiver, and library components that require system permissions (FCM, WorkManager, Sign-In, profile install). Only the widget receiver is ours | none |
| Debug flags and logs | PASS | No `debuggable`; no `print` in `lib/`; backend logs only the deleted account's ID and counts | none |
| `allowBackup` | RISK | Not set, so it defaults to true. The secure-storage token could be restored from a backup to another device | Set `android:allowBackup="false"` or add data-extraction rules (S) |
| Secrets in repo | PASS | Keystore, `google-services.json`, `key.properties`, `local.properties` all gitignored. Backend `.env.example` has placeholders only | none |
| Secrets in git history | PASS | Regex scan of all history: private-key and `mongodb+srv` hits are only in a since-removed committed `backend/node_modules` (library docs) and `.env.example`. No `AIza` key, no real URI | History still contains an old `backend/node_modules`; harmless |
| Maps key restriction | UNKNOWN | Restriction is set in Google Cloud, not in the repo. The debug-signed build's SHA-1 (`42ff4b21…`) is not among the two registered in `google-services.json` (`f942fb0e…`, `a83d92459…`) | Restrict key to package plus Play signing SHA-1; add upload and Play-signing SHA-1 to Firebase and re-download the JSON (S) |
| Server secrets exposed outside repo | FAIL (resolved) | The Mongo credentials, `JWT_SECRET` and Resend key were pasted into a chat on 18 Dec. You report rotating them | Confirm website and app backend both run the new `JWT_SECRET` |
| Reminder never fires | FAIL | Merged manifest has no `ScheduledNotificationReceiver`; the toggle in Settings is a dead control. Rule: https://support.google.com/googleplay/android-developer/answer/9898783 | Declare receivers, or hide the control (S) |
| Stale `.firebaserc`, `firebase.json` | PASS | web hosting only | none |

## B. Permissions and location

Rules: https://support.google.com/googleplay/android-developer/answer/9888170,
https://support.google.com/googleplay/android-developer/answer/9799150,
https://support.google.com/googleplay/android-developer/answer/13392821.

| Check | Result | Evidence | Fix |
|---|---|---|---|
| Merged manifest vs features | PASS (with notes) | ACTIVITY_RECOGNITION (steps), FINE and COARSE location, POST_NOTIFICATIONS, FOREGROUND_SERVICE and `_LOCATION` (runs), WAKE_LOCK (run wake lock and FCM), INTERNET, ACCESS_NETWORK_STATE (Maps, FCM), VIBRATE (notifications), FCM receive permission. `RECEIVE_BOOT_COMPLETED`, `USE_BIOMETRIC`, `USE_FINGERPRINT` removed with `tools:node="remove"` | none |
| No background location | PASS | No `ACCESS_BACKGROUND_LOCATION` in manifest | none |
| Foreground service | PASS | Single service `GeolocatorLocationService` with `foregroundServiceType="location"`, started by `getPositionStream` when a run starts (`lib/src/data/run_session.dart`), stopped by `_teardown`, ongoing notification set | Declare in Play Console with a video (S). Location type use cases are "user-initiated location sharing" and "navigation" per the declaration page; the exercise-tracker example in the docs is the `health` type, which would also need an active-workout video. Pick per Console wording, and consider `health` type later |
| Denied and blocked states | PASS | `lib/src/presentation/run/location_gate.dart`: not asked, blocked (opens settings), service off, "Record without a map" | none |
| Prominent disclosure before prompt | PASS | The gate and onboarding page 3 say precise location, route recording, screen off or app in background, and that other players see captured ground. Required text per User Data policy: in-app, before the prompt, not only in the privacy policy | The gate does not state the route is stored on our servers beyond "saved to your account"; fine |
| Prompt only after explanation | PASS | `LiveRunMap` and `RunSessionController` no longer request; onboarding and the gate request. But `PushService.register()` asks for notification permission at sign-in with no explanation (`lib/src/services/push_service.dart`) | Defer or explain (S) |
| Jan 2027 rule | RISK | Targeting Android 17 (API 37) will require the location button for one-time use and a justification for FINE | Not needed at API 36; revisit when targeting 37 |
| Device not tried | UNKNOWN | No device or emulator was available | Test on Android 14, 15, 16 |

## C. Data, privacy and deletion

| Check | Result | Evidence | Fix |
|---|---|---|---|
| Privacy URL works in-app | PASS | `Settings` and auth landing open `https://www.fitboxsports.in/privacy`; page loads (client-rendered; source `Frontend/src/pages/Privacy.jsx`). Must be non-geofenced and not a PDF: rule https://support.google.com/googleplay/android-developer/answer/10144311 | none |
| Policy matches behaviour | FAIL | Policy section 2 says others see "your display name and the size of the area". The API (`backend/routes/territories.js`) also returns tag, profile photo URL, rank, total distance, total steps, run count, and the territory outline. Policy omits Maps and Firebase installation data collected automatically. Says tokens removed "when you disable notifications"; code removes only on sign-out. Says "past seasons retained", but deletion removes `season_progress` | Update policy text (S). Rule: policy must cover all data accessed, collected, shared |
| Data inventory and Data safety draft | PASS | `docs/play/data-safety.md` | Update after the points above |
| In-app deletion | PASS | Settings, "Delete account", types DELETE, `DELETE /api/account` (`backend/routes/account.js`) | none |
| Deletion removes the data | PASS | Deletes `runs`, `territories`, `seasonProgress`, `walletTransactions`, `notifications`, `challengeProgress`, then the `users` document (profile, FCM tokens, display name, tag, balance, addresses, phone). Verified in source for both doors (`backend/routes/account.js`, website `Controllers/authController.js:416`) | none |
| Retained data | RISK | Shop orders kept as financial records; stated in privacy only vaguely ("where required for tax"). Other players' notifications that name the deleted user (for example "X took over your territory") are not scrubbed. OTP records expire after 5 minutes | State the order retention and reason in the policy (S) |
| Web deletion URL | RISK | Website has `/account` with "Delete My Account" (`Frontend/src/pages/Account.jsx:286`), reachable only after sign-in. Privacy policy also offers email "Delete my account". Play wants a web resource that can start deletion without the app. Not tested live | Give `https://www.fitboxsports.in/account` plus a public page or the email in the policy (S). Rule: https://support.google.com/googleplay/android-developer/answer/13327111 |
| Admin delete orphans data | RISK | `Admin/Backend/routes/users.js:83` deletes only the `users` document | Call the cascade (M) |
| Guest mode | PASS | Guests browse without an account; creating an account goes through sign-up, so deletion applies and exists | none |
| Passwords and tokens | PASS | bcrypt hashes; 30-day JWT in secure storage; HTTPS everywhere | Shorten token life or add refresh (M) |
| Sign-in integrity | **FAIL (critical)** | Website `Controllers/authController.js:281` `googleLogin` reads `{name, email}` from the body, creates the account if new, and returns a 30-day JWT. The app sends exactly those two fields (`lib/src/data/auth_repository.dart:47`), and the website client does the same. No ID token is checked. The same JWT works on the app backend (shared secret). Anyone who knows an email can sign in as that person, read their data and delete the account. Not tested live | Verify the Google ID token on the server (`google-auth-library`) with the web client ID; send `idToken` from the app (M) |
| OTP strength | RISK | 6 digits from `Math.random` (`authController.js:9`), no per-code attempt limit; only 20 requests per 15 minutes per IP (`server.js`). Also `forgot-password-otp` and `pre-register` reveal whether an email exists | Use `crypto.randomInt`, lock after 5 tries, generic responses (S) |

## D. User-generated content

Rule: https://support.google.com/googleplay/android-developer/answer/9876937.
A display name or tag that other users see plausibly counts as UGC; Google's page
does not say. Treat it as UGC.

| Required piece | Result | Evidence | Fix |
|---|---|---|---|
| Terms accepted before creating content | FAIL | Sign-up screen has no terms line or checkbox. Landing page shows "Terms · Privacy" links only. Website Terms say "by accessing this website" and contain no acceptable-use or user-content section | Add acceptance at sign-up and before first map name, plus a user-content section (M) |
| In-app report | FAIL | No report action anywhere (`grep -ri report lib` finds nothing) | Report on a player in the owner sheet (M) |
| In-app block | FAIL | None | Block hides a player's territory and name (M) |
| Profanity or abuse filter | FAIL | Server only restricts characters (`backend/routes/account.js` `TAG_ALLOWED`). `Territory.userName` also falls back to the account name, which has no filter | Word filter on name and tag (S) |
| Admin takedown | RISK | Admin can see map name and tag (`Admin/Backend/routes/app.js:296`), but has no action to clear a name, tag or territory or to suspend an account | Add clear-name and suspend actions (M) |
| Contact method | PASS | `fitboxsports01@gmail.com` in About and the policy | none |

## E. Prizes, points and contests

Rule: https://support.google.com/googleplay/android-developer/answer/9877032.

| Check | Result | Evidence | Note |
|---|---|---|---|
| Free to take part | PASS | No fee, no in-app purchase, no billing library. Entry needs an account only. In-app terms now state it (commit "State in the points terms that taking part needs no payment") | The website Terms do not say it (S) |
| Nothing bought to gain advantage | PASS | Purchases do not credit points: `grep` of website and admin backends finds no credit on order; points sources are `run_reward`, `season_reward`, `challenge_reward` and admin credit | Admin manual credit has no audit trail in code seen |
| Winners by activity, not chance | PASS | Rank by area gained that week (`seasonRewards.js`); top 20 | none |
| Points earned with invented runs | **FAIL** | `backend/routes/runs.js` takes `distance`, `duration` and `route` from the client. Only a pace under 2.5 min/km is refused. No maximum distance or speed, no check that the route matches the distance, no device-integrity check, no mock-location check. 10 points per km at ₹0.10 is ₹1 per km, and territory (hence the ₹200 weekly top prize at default settings) is computed from the uploaded route. `POST /api/territories/capture` claims land from any route with no run at all | Server checks: plausible max speed per segment, route length vs distance, daily cap, minimum point density, reject mock locations in the app, rate limit (M to L). Real money value makes this the main fraud exposure |
| Eligibility, region, age rules in Terms | FAIL | Website Terms section 5 has none | LAWYER, then (S) |
| Official rules for the weekly prize | RISK | Terms describe top 20 and scaling, but give no start/end time zone beyond "Monday to Monday (UTC)", no tie-break, no dispute process, no organiser identity (they say "FitBox Sports"), and "our determination is final" | LAWYER |
| Terms cover the app | FAIL | Terms are written for the website; no app, location, user content or safety clauses; "Last Updated: May 2026" | (M) |
| Misleading claims | RISK | Store listing says the weekly prize is "shared" by the top twenty and points are "spent on real equipment". True per code, but amounts are configurable and not stated | Keep consistent with Terms |
| Mapping to Play policy | LAWYER | Points are earned by activity and redeemed as a 10 percent discount at a shop. This is not a wager, and no entry fee is taken. But Google separates "game apps" (points must have a fixed ratio and must not be awarded by game performance) from non-game apps (official rules in the app). The app describes itself as a territory game and awards points by game performance (rank). Which side FitBox falls on is for a lawyer, and Indian online-gaming and promotion law needs its own review | Official in-app rules page; decide the category |

## F. Health and safety

Rules: https://support.google.com/googleplay/android-developer/answer/12261419,
https://support.google.com/googleplay/android-developer/answer/14738291.

| Check | Result | Evidence | Fix |
|---|---|---|---|
| Health apps declaration | PASS (to file) | Activity and Fitness; no medical features; no Health Connect | File it (S) |
| Medical claims | PASS | None found in app or listing. Calories are a steps-based estimate | none |
| Medical disclaimer | RISK | Listing has none. Policy requires one in the description for non-device health apps ("not a medical device...") and a reminder to consult a professional | Add to listing (S) |
| Road-safety disclaimer | FAIL | No safety text in app or listing; the app invites running loops through streets | Add a line on the run screen and in the listing (S) |
| GPS spoofing and cheating | FAIL | See E: no mock-location check in the app (`grep isMocked` finds nothing) and no server checks beyond pace | (M to L) |
| Age gate and audience | FAIL | No date-of-birth or age screen in the app. Store listing note says target audience 18+. Privacy policy says under 13 are not intended and "under 18 should have a parent or guardian's permission". These three disagree | Choose 18+ and add a neutral age screen at sign-up, or define 13+ with parental wording. Rule: https://support.google.com/googleplay/android-developer/answer/9867159 (M) |
| Content rating | UNKNOWN | Not filled in | See `console-checklist.md` |

## G. Store listing and brand

Rules: https://support.google.com/googleplay/android-developer/answer/9898842,
https://support.google.com/googleplay/android-developer/answer/9888374,
https://support.google.com/googleplay/android-developer/answer/9888072.

| Check | Result | Evidence | Fix |
|---|---|---|---|
| Description matches app | RISK | `store/LISTING.md` says "claim real territory", "points to spend at FitBox Sports" (true), and lists "a daily step goal you set yourself" (set in Goals; fine) and an "Optional daily reminder" (does not fire, see A) | Fix reminder or remove the line (S) |
| Screenshots | UNKNOWN | `store/screenshots/` does not exist | Capture from the real build once maps work |
| Icon and feature graphic | PASS | `store/play-icon-512.png` 512x512 RGBA; `play-feature-graphic-1024x500.png` 1024x500 RGB (no alpha) | Update icon art if the new red look is adopted |
| Name length | PASS | "FitBox" | none |
| Third-party trademarks | PASS | Google "G" button uses Google's mark per its brand rules; the Apple button is hidden on Android; no other brands found in the UI | none |
| Copying another app | UNKNOWN | Name, icon and logo are FitBox Sports' own (`assets/images/logo_*.png`). Territory-capture is a known genre; no copied names or art found | none |
| Fonts | PASS | Inter Tight and JetBrains Mono, SIL OFL; licence texts bundled and registered (`assets/fonts/OFL-*.txt`, `lib/main.dart`) | none |
| Photos | RISK | `assets/hero/onboard1.png` and the other hero images have no licence or source recorded in the repo | Record source and licence, or replace (S) |
| Logo files | UNKNOWN | `logo-supplied.webp` and `logo_mark.png` appear to be the company's own mark; no ownership record | Confirm ownership |
| Listing mentions "Official" or rankings | PASS | none | none |

## H. Stability and reviewer access

Rule: https://support.google.com/googleplay/android-developer/answer/9898783.

| Check | Result | Evidence | Fix |
|---|---|---|---|
| Crashes and hangs | UNKNOWN | The app has not been run on a device or emulator in any session (no KVM, no phone attached) | Test on Android 14, 15, 16 and a real device before submission |
| Static checks | PASS | `flutter analyze` clean; `flutter test` passes (1 test) | Add more tests (M) |
| Silent failures | RISK | `catch (_) {}` appears widely, for example in run sync and push registration, so failures are invisible | Surface sync failure (M) |
| Reviewer access | FAIL | No demo account exists. Login is required. Sign-in needs a code sent by email for sign-up only; password login has no code | Create the account and add it in Play Console, App access (S). Instructions are in `console-checklist.md` |
| New personal account testing | RISK | Personal accounts created after 13 Nov 2023 need 12 testers for 14 days: https://support.google.com/googleplay/android-developer/answer/14151465. `store/LISTING.md` already advises an organisation account | Register as organisation |
| Maps, push and Google sign-in | UNKNOWN | Placeholder config until 19 Dec; now real keys are in place, none tried. The debug-signed build's SHA-1 is not registered, so Google sign-in and a restricted Maps key will fail | Register SHA-1, re-download JSON, test |

## Questions for a lawyer

1. Is the weekly top-20 prize with points redeemable at a shop a "contest" or a loyalty program under Play policy, and is FitBox a "game app" for that policy?
2. Does Indian law on online games, promotional contests or consumer promotions apply, and what official rules and eligibility (age, state) are required?
3. Is redeeming points for up to 10 percent off an order a taxable benefit or consideration issue?
4. Minimum age and parental consent given the data collected (precise location, routes shown to others).
5. Controller and grievance officer details required in the privacy policy.

## Fix order

1. Google sign-in token verification (M), then OTP hardening (S).
2. Server-side run validation and `capture` endpoint restriction (M to L).
3. Terms for the app, age screen, privacy policy updates (M).
4. Report, block, name filter, admin takedown (M).
5. Upload key, SHA-1 registration, App signing (S).
6. Reminder receivers or remove the control; allowBackup; notification prompt timing (S).
7. Device testing, screenshots, reviewer account, Play declarations (S to M).
