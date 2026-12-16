# Play Console checklist

Checked against Google's pages on 16 December 2026. Re-read them before
submitting.

## App content

- [ ] **Privacy policy**: `https://www.fitboxsports.in/privacy`. Must be public,
  without login, and cover location, fitness data, what other players see and
  deletion. Its text could not be read automatically: check it by hand.
- [ ] **Ads**: No.
- [ ] **App access**: "All or some functionality is restricted". Add the
  instructions below.
- [ ] **Data safety**: fill in from [data-safety.md](data-safety.md), including
  the account-deletion web URL.
- [ ] **Health apps declaration**: Health and fitness, "Activity and fitness".
  No medical features, no Health Connect.
- [ ] **Foreground service**: type **location**. See below.
- [ ] **Target audience**: not for children. We recommend 18 and over, because
  the app runs a weekly competition with prizes and shows where people run.
  Do not tick any under-13 band. Do not join Designed for Families.
- [ ] **Content rating** (IARC): answers below.
- [ ] **Government app / financial features / news**: No. Points are a shop
  discount, not money.

## Foreground service declaration

- Permission: `FOREGROUND_SERVICE_LOCATION`.
- Use case: ride/route tracking started by the user (listed under Navigation).
- Description: "When the user presses Start, FitBox records their route and
  distance until they press Stop. A notification is shown the whole time so the
  recording continues with the screen off."
- Impact if deferred or interrupted: "The route has gaps, the distance is wrong
  and the ground the user ran is not captured."
- Video: record Start a run, the location explanation and prompt, the countdown,
  the notification with the app in the background, then Stop.

The app does not request `ACCESS_BACKGROUND_LOCATION`, so the background
location declaration is not needed.

## Content rating answers

| Question area | Answer |
|---|---|
| Violence, fear, sexual content, language, drugs | None |
| Gambling or simulated gambling | No. The competition has no stake or entry fee and is ranked on distance covered |
| Users interact or exchange content | Yes: players see each other's display name, tag and territory. No chat |
| Shares the user's location with others | Yes: territory outlines show where a player has run |
| Digital purchases | No in-app purchases. A link opens the FitBox Sports shop for physical goods |
| Rewards with real-world value | Yes: points give a discount on shop orders |

## App access instructions for reviewers

Create a dedicated test account first and give it a few saved runs. Enter the
password in Play Console only; never commit it.

1. Open the app and tap through the three introduction screens (or Skip).
2. Tap **Sign in**, then enter the email and password above. No one-time code is
   needed to sign in.
3. **Home** shows today's activity. Tap **Start a run**, allow location, wait for
   the countdown, then tap the square button to finish.
4. **Territory** shows captured ground; **You** then **Earned** shows points.
5. Account deletion: **You**, **Settings**, **Delete account**.

## Store listing assets

- [ ] App icon, 512 x 512 PNG, up to 1 MB
- [ ] Feature graphic, 1024 x 500 PNG or JPEG, no transparency
- [ ] Phone screenshots, 2 to 8 (at least 4 at 1080 px or more to be eligible
  for promotion). Suggested: Home, Territory, Recording, Run summary,
  Leaderboard, Earned
- [ ] Short description (80 characters) and full description (4000)
- [ ] Support email and website

## Upload

- [ ] Upload key created and `android/key.properties` filled in
  (`android/RELEASE.md`). Without it the build is signed with the debug key and
  Play rejects it.
- [ ] Play App Signing on. Add its SHA-1 to Firebase and to the Maps key
  restriction, or Google sign-in and maps fail for store installs.
- [ ] Keep `build/app/outputs/mapping/release/mapping.txt` and the native debug
  symbols for every release.
- [ ] A personal developer account created after November 2023 needs a closed
  test (12 testers for 14 days) before production access.
