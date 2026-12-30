# Release guide

## Once, before the first release

- [ ] **Supabase › Storage:** create a bucket named `uploads`, and S3 access keys. It can be private once links
      expire, see [Links to uploaded files](#links-to-uploaded-files).
- [ ] **Supabase › SQL Editor:** in a new project, run `create schema if not exists classmaster;`. The app keeps
      its tables there (`DB_SCHEMA`), apart from anything in `public`.
- [ ] **Brevo:** create a free account, confirm the address emails are sent from, and create an API key.
- [ ] **Render:** first merge into `main`, because Render reads `render.yaml` from there. Then create a
      Blueprint from it and fill in the values it asks for. For `APP_KEY`
      paste the one from the `Backend/.env` that already uses the live database, and keep a copy. With
      another key, everyone who uses two-step verification is locked out.
      The two services in use were made by hand instead: the API `classroom_management_mobile`
      (https://classroom-management-mobile.onrender.com) and the portal `classmaster-management-web`
      (https://classmaster-management-web.onrender.com). They don't read `render.yaml`, so make every change to
      it in Render's dashboard as well. Both need Auto-Deploy set to "After CI Checks Pass", and the portal needs
      the `headers` from `render.yaml`.
- [ ] **First account:** in `Backend`, with the live database in `.env`, run
      `php artisan school:create-director their@email`. Use an address they can open: password resets go there.
      The Director adds the branches, the academic year and everyone else in the portal.
- [ ] **Terms and privacy:** have the school read and correct the text in
      `Frontend/mobile_app/lib/screens/settings/terms_privacy_screen.dart`.
- [ ] **Two-step verification:** the Director turns it on in the portal under Settings › Security and keeps the
      backup codes. Managers have to set it up at their first sign-in, unless that is switched off there.
- [ ] **Notifications on phones:** see [Notifications](#notifications). The portal's need no set-up.
- [ ] **Android signing key:** see below.

### Links to uploaded files

With `UPLOADS_LINK_HOURS=6` a link to an uploaded file works for 6 to 12 hours. Without it, or with 0, a link
works for ever. Do this in order, because files can't be opened when the bucket is private too early:

1. Set `UPLOADS_LINK_HOURS` to 6 on Render and wait for the deploy.
2. Open a profile picture and a file of a class in the mobile app. The portal shows neither.
3. Supabase › Storage › `uploads` › Edit bucket: switch off "Public bucket". Open both again.

To go back, make the bucket public first, and then set `UPLOADS_LINK_HOURS` to 0.

### Notifications

A phone or browser leaves its address with the server once, when someone signs in. When there is something new
for that person, the server sends it to that address. Nobody has to keep asking. The address goes with the
session, so after signing out nothing arrives any more.

**Portal:** nothing to set up. Each person clicks the bell and then "Turn on", once per browser. The key that
signs these notifications is made from `APP_KEY`.

**Mobile app:** Android only takes notifications from Google's Firebase, which is free for this.

1. On https://console.firebase.google.com open the project ClassMaster (`classmaster-6cd238`).
2. On a computer that doesn't have the file yet: Project settings › General › Your apps, and download
   `google-services.json` of the Android app into `Frontend/mobile_app/android/app/`. Git ignores it.
3. Project settings › Service accounts › Generate new private key. This file is a password: whoever has it can
   send notifications to every phone. Don't put it in the project folder or in a message.
4. Turn the file into one line, and paste that on Render as `FIREBASE_CREDENTIALS` of the API:
   `[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\path\to\key.json")) | Set-Clipboard` in PowerShell.
   Then delete the file.
5. Build the app again and install it. After signing in it asks to send notifications.

Without these steps the app works as before: an open chat looks for new messages every 10 seconds.

### Signing in through Firebase

This adds "Sign in with Google", and emails for confirming an address or a forgotten password. These need no
domain of our own. Firebase checks who someone is, and the API then starts its usual session. One device per
account, two-step verification and the automatic sign-out work as before.

While `FIREBASE_SIGN_IN` is `false`, nothing changes for anyone. To turn it on, in this order:

1. In the Firebase console, Authentication › Sign-in method: turn on Email/Password and Google.
2. Authentication › Settings: add the portal's domain to the authorized domains, ask for passwords of at least
   8 characters, and check that email enumeration protection is on.
3. Back up the database.
4. Set `FIREBASE_SIGN_IN` to `true` on Render and wait for the deploy. From now on, new accounts are also made
   at Firebase.
5. Copy the accounts from before, on a computer whose `Backend/.env` has the live database, `FIREBASE_CREDENTIALS`
   and `FIREBASE_SIGN_IN=true`. First try one person, who should then sign in with their usual password:
   `php artisan school:connect-firebase their@email`. Then everyone: `php artisan school:connect-firebase`.
   Until someone is copied, they sign in as before.
6. Only now the mobile app. If it goes first, people can't sign in with their email address:
   1. Firebase console, Project settings › General › Your apps › the Android app: add the SHA-1 of the key that
      signs the app. `./gradlew signingReport` in `Frontend/mobile_app/android` shows it. An app from the Play
      Store is signed again by Google, so add the SHA-1 from the Play Console as well.
   2. Download `google-services.json` again into `Frontend/mobile_app/android/app/`. The old one doesn't know Google
      sign-in, and the build then stops with a message.
   3. Set `FIREBASE_SIGN_IN=true` in `Frontend/mobile_app/.env`, build the app and install it.
   4. Try "Continue with Google" on a phone. When you choose an account and nothing happens, the SHA-1 is wrong or
      missing: Android then says that the person cancelled.

The portal's "Continue with Google" is separate, and can be turned on at any time after step 5:

1. Firebase console, Authentication › Settings › Authorized domains: add `classmaster-management-web.onrender.com`.
2. Project settings › General › Your apps › ClassMaster portal: copy the values of `firebaseConfig`. On Render, set
   them as `FIREBASE_WEB_CONFIG` of the portal, as JSON on one line. They are public, not a password:
   `{"apiKey":"...","authDomain":"...","projectId":"...","messagingSenderId":"...","appId":"..."}`
3. Deploy the portal again, because it reads this while it is built. Then try the button.

To turn it off, remove `FIREBASE_WEB_CONFIG` and deploy again. Someone who has used Google by then and has no
password chooses one with "Forgot password".

Good to know:

- Once people have that app, leave `FIREBASE_SIGN_IN` on Render at `true`. With `false`, nobody can sign in with an
  email address in the app any more, only with a student number.
- On an iPhone the app signs in as before, without Google.
- Once an account is connected, only Firebase knows its password. Setting `FIREBASE_SIGN_IN` back to `false`
  stops Google sign-ins and new connections, but connected accounts keep using Firebase for their password.
- Students without an email keep signing in with their student number.
- Someone who uses Google before confirming their address loses their old password: Firebase can't know who chose
  it. They continue with Google, or choose a new one with "Forgot password".
- Someone new needs a confirmed address, and always starts as a student without a class.

### Android signing key

Every update must be signed with the same key. Keep the file and its password in two safe places.

```bash
keytool -genkey -v -keystore classmaster.jks -keyalg RSA -keysize 2048 -validity 10000 -alias classmaster
```

Put `classmaster.jks` in `Frontend/mobile_app/android/` and create `key.properties` next to it.
Git ignores both files.

```properties
storeFile=classmaster.jks
storePassword=...
keyAlias=classmaster
keyPassword=...
```

The app ID is `com.yourschool.classmaster`. It can't be changed once the app is in a store.

## Every release

### Server and portal

1. Open a pull request and wait for the checks.
2. Save the database. Supabase's free plan makes no backups you can restore:
   `pg_dump "<session pooler connection string>" -Fc -n classmaster -f before-release.dump`
3. Merge into `main`. Render deploys the API and the portal once the checks pass. The API updates the
   database tables when it starts (`RUN_MIGRATIONS`).
4. Check, in this order:
   - [ ] https://classroom-management-mobile.onrender.com/api/health answers `"status": "ok"`
   - [ ] The Director signs in on the portal and the dashboard shows data. "Could not reach the server" while the
         address above answers means that the API doesn't know the portal: check `FRONTEND_URL` on Render
   - [ ] Someone you add with your own address gets an email, its link confirms the address, and Google then works
   - [ ] A new teacher signs in on a phone with the password you chose, opens a class and submits attendance
   - [ ] Signing in as that teacher on a second device signs out the first one
   - [ ] A student uploads a file for an assignment, and the teacher can open it
   - [ ] With the app closed on the student's phone, a message from the teacher appears as a notification

### Android app

1. In `Frontend/mobile_app/pubspec.yaml` raise the version. The number after `+` must always go up.
2. In `Frontend/mobile_app/.env` set `API_BASE_URL=https://classroom-management-mobile.onrender.com`. A signed
   build stops when it isn't an `https://` address. Check that `android/app/google-services.json` is there, or the
   app gets no notifications.
3. `flutter build appbundle --release`, then upload `build/app/outputs/bundle/release/app-release.aab`.
   Start with internal testing.

Release the server first: an app that is already installed keeps working with a newer server, but a new
app may need the new server.

### iPhone app

Needs a Mac and an Apple developer account. The app ID, name, icon and permission texts are set. It has
not been built or tried on an iPhone yet.

## Undo a release

- **API or portal:** in Render open the service › Events › the last good deploy › Rollback. Migrations so
  far only add tables, columns and indexes, so the older version keeps working with the newer database. A version
  without `UPLOADS_LINK_HOURS` can't open files in a private bucket, so make `uploads` public first.
- **Database:** only when data is damaged. Stop the API first, because everything saved since the backup
  is lost: `pg_restore --clean --if-exists -n classmaster -d "<connection string>" before-release.dump`
- **Locked out by two-step verification:** the Director resets a manager on the manager's Staff page. For the
  Director, run `php artisan school:reset-two-step their@email` in `Backend`, with the live database in `.env`.
- **Android app:** a store can't go back to an older version. Stop the rollout, then release the older code
  with a higher number after `+`.

## Good to know

- Render's free server sleeps when nobody uses it. The first request then takes up to a minute, and
  announcements, reports and reminders that were due are sent when it wakes up.
- Anyone who has the link of an uploaded file can open it, until the link expires.
- A notification can come late or not at all when a phone saves its battery or has no connection. The app and the
  portal therefore also look for news when someone opens them.
- People sign in again every 7 days. A phone keeps getting notifications for a day after that, and then not until
  the person has signed in.
- On an iPhone the app gets no notifications yet. That needs the Apple developer account.
