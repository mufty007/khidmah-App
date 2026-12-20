# Khidmah — Volunteer Flutter App

Mobile volunteer app for [Khidmah](https://khidmahapp.com/volunteer), backed by the same Supabase project as the web app.

## Setup

1. Copy env template and add your Supabase credentials:

```bash
cp lib/core/config/env.json.example lib/core/config/env.json
```

2. Install dependencies:

```bash
flutter pub get
```

3. Run the app:

```bash
flutter run
```

In Cursor/VS Code, `.vscode/settings.json` passes `--dart-define-from-file=lib/core/config/env.json` automatically. From a plain terminal, use `./run.ps1` or:

```bash
flutter run --dart-define-from-file=lib/core/config/env.json
```

### Building inside OneDrive

OneDrive locks files in `build/` while Gradle replaces them ("Unable to delete directory ... packageDebugResources"). Here `build` is a link to a folder outside OneDrive. If it disappears (e.g. after `flutter clean`), recreate it in PowerShell from the project folder:

```powershell
Remove-Item -Recurse -Force build -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\khidmah-build" | Out-Null; New-Item -ItemType Junction -Path build -Target "$env:LOCALAPPDATA\khidmah-build"
```

## Release (Google Play)

Run `./build_release.ps1` to build `build/app/outputs/bundle/release/app-release.aab`.
It needs `lib/core/config/env.json` and the upload key in `android/key.properties`.
See [PLAY_STORE.md](PLAY_STORE.md) for the full checklist, Play Console answers and listing assets.

## Google OAuth

1. Add `khidmah://login-callback` to Supabase Auth → URL Configuration → Redirect URLs.
2. Configure Google provider in Supabase with the same redirect.

## Push notifications (optional)

The app registers an FCM token into `profiles.notification_preferences` (`fcm_token`) when Firebase is configured.

1. Create a Firebase project and add Android/iOS apps.
2. Place `google-services.json` (Android) and `GoogleService-Info.plist` (iOS) per [FlutterFire](https://firebase.flutter.dev/docs/overview) docs.
3. Run `flutterfire configure` or add `firebase_options.dart` if you use generated options.

Without Firebase config, in-app realtime notifications still work; background push is skipped gracefully.

## Features

### Onboarding
- **Welcome** (`/welcome`) — first-launch carousel before login
- **Intro** (`/intro`) — post-login volunteer orientation

### Authentication
- Email/password sign in and sign up
- Google sign-in (deep link)
- Forgot / reset password

### Home
- Dashboard with Hijri date, stats, upcoming shifts
- **QR code** — `/share/qr` full-screen share + sheet from schedule
- Realtime refresh on signups and hours

### Discover
- Browse published opportunities with search and filters
- Tap card → **`/discover/:opportunityId`** detail page (HTML description, eligibility, sign up / cancel)
- Recurring opportunities → multi-select occurrence dates before signup
- Capacity via `get_opportunity_signup_counts` RPC

### Schedule
- **Shifts:** This week (day-grouped timeline), upcoming, past; shift detail with check-in / check-out / cancel
- **Hours:** Filter (all / month / week), certificate request CTA
- **Availability:** Weekly slots (`monday`–`sunday`) + blackout dates
- **Calendar:** Month view → opportunity detail
- **Events:** Org events with RSVP

### Inbox
- **Messages:** Direct + **group** conversations
- **Notifications:** Full list; **bell** opens quick panel from any tab (mark read, tap → route)
- Combined unread badge on bottom nav

### More
- Bottom nav is Home · Discover · Schedule · Inbox · More
- **More** slides a menu in from the left with Profile, onboarding, training, orgs, growth and settings
- Profile stays on the Home header avatar

### Onboarding & training
- **Onboarding** (`/profile/onboarding`) — org steps, waivers to sign, credentials
- **Waivers** — review the agreement and sign with a typed legal name
- **Training** (`/profile/training`) — assigned modules; mark complete for coordinator verification
- Home shows a banner when something still needs the volunteer
- Shift signup is blocked when an incomplete step has `blocks_signup`

### Growth
- Editable goals and streaks
- Kudos, rewards catalog + **redemption history**, points
- Certificate request + list
- Leaderboard (`get_leaderboard` RPC)

### Profile
- Opened from the Home header or the More menu
- Personal info (DOB, language), security, skills, notification prefs
- Organization membership cards (logo, city, joined date)
- Sign out

## API reference

See the web repo docs: `docs/volunteer-app-api-endpoints.md` and `docs/volunteer-user-endpoints.md`.

## Project structure

```
lib/
  core/           # theme, router, providers, utils, services
  data/           # models, repositories
  features/
    auth/
    home/
    discover/
    schedule/
    inbox/
    growth/
    profile/
    onboarding/
    shared/widgets/
    shell/
```
