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
- [ ] **Android signing key:** see below.

### Links to uploaded files

With `UPLOADS_LINK_HOURS=6` a link to an uploaded file works for 6 to 12 hours. Without it, or with 0, a link
works for ever. Do this in order, because files can't be opened when the bucket is private too early:

1. Set `UPLOADS_LINK_HOURS` to 6 on Render and wait for the deploy.
2. Open a picture and a file in the app and in the portal. Their links now contain `X-Amz-Signature`.
3. Supabase › Storage › `uploads` › Edit bucket: switch off "Public bucket". Open both again.

To go back, make the bucket public first, and then set `UPLOADS_LINK_HOURS` to 0.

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
   - [ ] The Director signs in on the portal and the dashboard shows data
   - [ ] An invite to your own address arrives, and its link opens the portal
   - [ ] A new teacher signs in on a phone with the password you chose, opens a class and submits attendance
   - [ ] Signing in as that teacher on a second device signs out the first one
   - [ ] A student uploads a file for an assignment, and the teacher can open it

### Android app

1. In `Frontend/mobile_app/pubspec.yaml` raise the version. The number after `+` must always go up.
2. In `Frontend/mobile_app/.env` set `API_BASE_URL=https://classroom-management-mobile.onrender.com`. A signed
   build stops when it isn't an `https://` address.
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
- The app has no push notifications. It shows news when a tab is opened, and an open chat looks for new
  messages every 10 seconds.
