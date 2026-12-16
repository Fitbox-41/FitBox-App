# Data safety: what FitBox collects

Source for the Play Console Data safety form. Based on the code, `pubspec.yaml`
and `backend/` in this repository, checked 16 December 2026. The website backend
(sign-up, sign-in, password reset, the shop) lives in another repository and was
**not** inspected: confirm its rows with whoever maintains it.

## Short answers

| Question | Answer |
|---|---|
| Does the app collect or share user data? | Yes |
| Encrypted in transit? | Yes. Both backends and all SDKs use HTTPS |
| Can users request deletion? | Yes: in the app, and on the web (see "Deletion") |
| Ads or ad SDKs? | None |
| Analytics or crash-reporting SDK added by us? | None (no Analytics, no Crashlytics) |

## Data types

| Play category / type | What exactly | Where it goes | Purpose | Required? |
|---|---|---|---|---|
| Location: precise | GPS route recorded during a run; territory outlines derived from it | App backend | App functionality | Optional (a run records without it) |
| Location: approximate | Coarse location permission; IP address seen by Google Maps | App backend, Google | App functionality | Optional |
| Personal info: name | Account name; optional map display name and tag | Website backend, app backend | Account management, app functionality | Name required for an account; display name and tag optional |
| Personal info: email address | Sign-up, sign-in, password reset, Google sign-in | Website backend | Account management | Required for an account |
| Personal info: user IDs | Account ID on runs, territory, points and notifications | Both backends | Account management, app functionality | Required for an account |
| Personal info: phone number | Not asked for by the app. The app reads it back if the shared website account has one | Website backend | Account management | Confirm with the website |
| Health and fitness: fitness info | Steps (only during a recorded run), distance, duration, pace, calories estimate, run history | App backend, device storage | App functionality | Optional |
| App activity: other actions | Challenges joined and claimed, points ledger, notifications read | App backend | App functionality | Optional |
| App info and performance: crash logs, diagnostics | Collected by the Google Maps SDK | Google | Maintaining Google services | Required |
| Device or other IDs | FCM push token; Firebase installation ID; Maps SDK pseudonymous ID | App backend, Google | Notifications, app functionality | Token is sent only when signed in |

Passwords are sent to the website backend over HTTPS and are not a Data safety
data type. The session token is kept in Android's encrypted storage.

Not collected: contacts, photos, files, microphone, camera, SMS, call log,
browsing history, advertising ID, Health Connect data, background location.

## SDKs

| SDK | Collects automatically | Reference |
|---|---|---|
| Google Maps (`google_maps_flutter`) | Device and request metadata, crash traces, IP address, pseudonymous ID, map interactions | https://developers.google.com/maps/documentation/android-sdk/play-data-disclosure |
| Firebase Installations and Cloud Messaging (`firebase_core`, `firebase_messaging`) | Installation ID, app version, Firebase user agent | https://firebase.google.com/docs/android/play-data-disclosure |
| Google Sign-In (`google_sign_in`) | The app forwards only the name and email it returns | Check Google's current Sign-In disclosure page; it could not be loaded when this was written |
| `geolocator`, `pedometer`, `permission_handler`, `share_plus`, local notifications | Nothing sent off the device by the plugin itself | |

## What other players can see

Any signed-in user can see, for every player who holds ground:

- display name (the account name if no display name is set) and tag
- territory outlines on the map, which show where that person has run
- area held and rank
- total distance, total steps and number of runs
- profile photo, if the shared account has one

Email, phone number, raw run routes and points are not shown.

## "Shared" in the form

Google and Vercel hosting process data on our behalf; Play does not count that
as sharing. Showing a player's details to other players follows from using the
map game and is described before location is requested, so we recommend not
declaring it as sharing. That is a judgement call for the account owner.

The app also has a Share button that makes an image of a run. The user chooses
to send it, so it does not count as sharing.

## Deletion

In the app: Profile or Settings, "Delete account", type DELETE. This calls
`DELETE /api/account` (`backend/routes/account.js`), which removes runs,
territory, weekly season progress, points ledger, notifications, challenge
progress and then the account itself.

Kept: shop orders, as the shop's financial record. Declare this retention in the
privacy policy. Server logs record the deleted account's ID and item counts.

On the web: Play requires a URL where deletion can be requested without the app.
**The account owner must supply it.** `PROGRESS.md` records that the website's
own delete was fixed to remove the same data, but this repository does not give
the page's address, and the site could not be read automatically. Open it in a
browser, confirm it works, and confirm the page names FitBox.
