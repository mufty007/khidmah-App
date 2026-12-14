# Google Play release guide

Everything needed to publish the Khidmah volunteer app on Google Play: what is
already done in the code, what still has to happen outside it, and ready
answers for the Play Console forms.

## Done in the app

| Requirement | Where |
| --- | --- |
| Real app ID `com.khidmahapp.volunteer` (permanent after first upload) | `android/app/build.gradle.kts` |
| Release signed with an upload key, not the debug key | `android/key.properties`, `android/app/upload-keystore.jks` (both git-ignored) |
| Release build refuses to run without the Supabase config or the upload key | `android/app/build.gradle.kts` |
| Target API 36, minimum API 24, 16 KB page-size aligned native libraries | Flutter 3.44 defaults; checked in the built bundle |
| `INTERNET` permission in release builds (it was only in the debug manifest) | `android/app/src/main/AndroidManifest.xml` |
| Launcher name "Khidmah" | same |
| Minimal permissions: internet, notifications, network state, wake lock (push) — no camera, storage, location or advertising ID | merged release manifest |
| In-app account deletion (Settings → Delete account) | `lib/features/profile/settings_page.dart`, `supabase/functions/delete-account` |
| Store icon 512×512 and feature graphic 1024×500 | `store/icon-512.png`, `store/feature-graphic.png` |
| Screenshot framer (phone captures are too tall for Play as-is) | `store/frame_screenshots.py` |

Build the upload file with:

```powershell
./build_release.ps1
```

It writes `build\app\outputs\bundle\release\app-release.aab`.

## Before the first upload

1. **Test account deletion with a throwaway account.** The `delete-account`
   function was deployed on 2026-12-13 (JWT verification on). Sign up with a
   spare email, then Settings → Delete account, and check you land on the
   login screen and can't sign back in. After you change the function,
   redeploy with:

   ```powershell
   npx supabase functions deploy delete-account --remote=asyiroquvrvbixhnxwbx
   ```

2. **Back up the upload key.** Copy `android/key.properties` and
   `android/app/upload-keystore.jks` into a password manager. Every future
   update must be signed with this key. If it is lost, Play support can reset
   it (Play App Signing), but that takes days.

3. **Fix the website pages** (they live in the web app, not this repo):
   - `https://khidmahapp.com/privacy` is too thin for Play review: it doesn't
     mention phone, birthday, photos, messages, push tokens or how deletion
     works. Replace it with the draft below.
   - `https://khidmahapp.com/delete-account` returns "Page not found". Play
     Console requires a web page for deletion requests. Draft below.
   - The site footer shows placeholder contact details
     (`+1 (555) 123-4567`, `123 Community Way`). Replace or remove them.
   - The contact email shown is `hello@khidmah.app` while the site is
     `khidmahapp.com`. Make sure that inbox exists and is read.

4. **Create a demo account for Google's reviewers.** The app is unusable
   without signing in, so Play Console → App content → App access needs a
   working email and password. Make it a volunteer in a test organization with
   a few upcoming shifts, so reviewers can see real screens.

5. **Take screenshots.** You need at least 2, and 4 to 8 is better. Use the demo account
   so no real person's details appear. Put the phone captures in `store/raw/`,
   optionally add captions to `store/raw/captions.txt`
   (`file name | caption`, `*word*` turns amber), then run:

   ```powershell
   python store/frame_screenshots.py
   ```

   Upload the results from `store/screenshots/`. Good screens: Home,
   Discover, an opportunity's details, the check-in pass (QR), Growth,
   Messages.

6. **Check your Play Console account type.** Personal developer accounts
   created after 13 November 2023 must run a **closed test with at least 12
   testers for 14 days in a row** before they can publish to production.
   Organization accounts skip this. If it applies, upload to a closed testing
   track first and invite volunteers by email.

## Play Console answers

### Store listing

- **App name:** Khidmah
- **Short description** (80 characters max):
  > Find masjid volunteer shifts, check in with a tap, and see every hour count.
- **Full description:**

  > Khidmah helps you serve your masjid and community, and keeps track of every hour you give.
  >
  > FIND A SHIFT THAT FITS YOUR WEEK
  > Browse volunteer opportunities from masjids and organizations on Khidmah — kitchen, events, childcare, cleanup and more. See what each role needs, who it's for and how many spots are left, then sign up in a tap. Recurring roles let you choose exactly which dates you can make.
  >
  > YOUR SCHEDULE, ORGANIZED
  > See this week's shifts at a glance, check in and out with your personal QR pass, and get reminders about upcoming shifts. Set your weekly availability and the days you're away, and RSVP to community events.
  >
  > EVERY HOUR COUNTS
  > Your hours are logged automatically. Set goals, keep your streak going, earn points and badges, redeem rewards, and request a volunteer certificate when you need one.
  >
  > SERVE TOGETHER
  > Message coordinators and your team, receive and send kudos, and see how your community is doing on the leaderboard (or hide yourself from it — your choice).
  >
  > BUILT AROUND YOUR PRAYERS
  > Prayer-time alerts when a shift overlaps a prayer, Ramadan mode for evening suggestions, and the Hijri date on your home screen.
  >
  > Khidmah works with the organizations already using Khidmah on the web. Ask your masjid to join at khidmahapp.com.

- **App category:** Lifestyle (Social would also fit, but Play applies extra
  child-safety checks to Social apps; see Target audience below).
- **Contact email:** a monitored inbox (see step 3).
- **Privacy policy URL:** `https://khidmahapp.com/privacy`

### App content

- **App access:** Restricted — give the demo account from step 4.
- **Ads:** No ads.
- **Advertising ID:** Not used.
- **Government app / financial features / health:** No.
- **Account deletion:** Yes, in the app (Settings → Delete account) and at
  `https://khidmahapp.com/delete-account`.
- **Target audience:** The app collects birthdays and has teenage volunteers,
  so select **13–15, 16–17 and 18+** but **not** under 13 (that would bring in
  the Families policy). Because teens can message adults in the app, Play may
  ask for your child-safety approach. Have a short page stating that abuse is
  prohibited, how to report it (support email) and that reports are acted on.
- **Content rating** (IARC questionnaire): no violence, sexual content,
  profanity, drugs or gambling. Answer **Yes** to "users can interact or
  exchange content" (chat), and **No** to sharing location and to digital
  purchases. Expect a Teen-or-lower rating with a "Users Interact" notice.

### Data safety

Data is **encrypted in transit** (HTTPS to Supabase) and users **can request
deletion**. Nothing is sold or used for ads. Data shown to organizations a
volunteer chooses to join is a user-initiated transfer, so it is not "shared"
in Play's sense. Supabase and Firebase act as service providers.

| Play category | Data | Required? | Purposes |
| --- | --- | --- | --- |
| Personal info → Name | Full name | Required | App functionality, Account management |
| Personal info → Email address | Sign-in email | Required | Account management, App functionality, Developer communications |
| Personal info → User IDs | Account ID | Required | App functionality, Account management |
| Personal info → Phone number | Phone | Optional | App functionality |
| Personal info → Other info | Gender, date of birth, emergency contact, city, bio | Optional | App functionality |
| Photos and videos → Photos | Profile photo, photos sent in chats | Optional | App functionality |
| Messages → Other in-app messages | Chats with coordinators and teams | Optional | App functionality |
| App activity → Other user-generated content | Kudos, skills, goals | Optional | App functionality |
| App activity → Other actions | Shift sign-ups, check-ins, hours, RSVPs | Required | App functionality |
| Device or other IDs | Push notification token (only once Firebase is set up) | Optional | App functionality |

Not collected: location, contacts, calendar, files, audio, health, financial
info, web history, analytics or crash logs.

## Optional: push notifications

The app runs without push today (in-app notifications still work). To turn it
on:

1. In the Firebase console, add an Android app with package name
   `com.khidmahapp.volunteer`.
2. Download `google-services.json` into `android/app/`.
3. Set the `FCM_SERVICE_ACCOUNT` secret for the `send-fcm-push` function and
   apply `supabase/migrations/20261213010000_mobile_push.sql` if you haven't.
4. Rebuild. Add "Device or other IDs" to Data safety (already listed above).

## Every later update

1. Raise `version:` in `pubspec.yaml`, e.g. `1.0.0+1` → `1.0.1+2`. The number
   after `+` must go up for every upload.
2. Run `./build_release.ps1` and upload the new `.aab`.

---

## Draft: privacy policy (for khidmahapp.com/privacy)

Fill in the bracketed parts.

> **Khidmah Privacy Policy** — last updated [date]
>
> Khidmah ("we") is operated by [legal name of the person or organization], [country]. This policy covers the Khidmah website and the Khidmah mobile apps.
>
> **What we collect**
> - Account details: your name, email address and password (or Google sign-in).
> - Profile details you choose to add: phone number, gender, date of birth, city, bio, skills, spoken languages, emergency contact name and phone, and a profile photo.
> - Volunteer activity: organizations you join, shifts you sign up for, check-ins and check-outs, hours, points, badges, goals, rewards, certificates and event RSVPs.
> - Messages and photos you send in chats, and kudos you send or receive.
> - Settings: notification choices, language and leaderboard visibility.
> - If you allow notifications on a phone, a push-notification token for that device.
>
> We don't collect your location, contacts or device files, and we don't use advertising or analytics trackers in the apps.
>
> **How we use it**
> To run your account; to let organizations you volunteer with manage shifts, hours and communication; to send reminders and notifications you've turned on; to issue certificates; and to keep the service secure.
>
> **Who can see it**
> Organizations you join can see your profile and volunteer activity for that organization. Other volunteers can see your name, photo, kudos and leaderboard position (you can hide yourself from leaderboards in Settings). People in a conversation can see the messages and photos sent in it. We don't sell your data. We use service providers to host and deliver the service: Supabase (database, storage, sign-in) and Google Firebase (push notifications).
>
> **Keeping and deleting your data**
> We keep your data while your account is open. You can delete your account at any time in the app (Settings → Delete account) or as described at khidmahapp.com/delete-account. Deleting removes your login, your profile details and photo, your skills and preferences, and photos you sent in chats. Organizations may keep anonymous records of past shifts and hours for their own reporting. Backups are overwritten within [30] days.
>
> **Your rights**
> You can access and correct your details in the app, and ask us for a copy or for deletion at [support email].
>
> **Children**
> Khidmah is not intended for children under 13.
>
> **Contact**
> [support email]

## Draft: account deletion page (for khidmahapp.com/delete-account)

> **Delete your Khidmah account**
>
> **In the app:** open Khidmah, go to Profile → Settings → Delete account, type DELETE and confirm. Your account is deleted immediately.
>
> **Without the app:** email [support email] from the address you signed up with, with the subject "Delete my account". We'll delete it within [7] days and confirm by email.
>
> **What is deleted:** your login, name, email, phone, gender, date of birth, emergency contact, profile photo, bio, skills, preferences, push-notification registrations and photos you sent in chats.
>
> **What may be kept:** organizations you volunteered with may keep anonymous records of past shifts and hours for their reporting. Messages you sent to others may remain in those conversations without your name. Backups are overwritten within [30] days.
