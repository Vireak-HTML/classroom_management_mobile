# ClassMaster

School management in three parts:

| Folder | What it is | Who uses it |
| --- | --- | --- |
| `Backend/` | The API (Laravel 13, Postgres on Supabase) | Both apps |
| `Frontend/management_web/` | Web portal (Flutter) | School Directors and Branch Managers |
| `Frontend/mobile_app/` | Mobile app (Flutter) | Teachers and students |

The apps only talk to the API, never to the database. Everything people see or enter is stored in the database.
There is no sample data: the migrations only add what the app needs to start, which is the help articles and
the defaults for permissions, grade levels, the grading scale and security.

## How people get in

1. The School Director adds Branch Managers, teachers and students in the portal, and managers add teachers
   and students of their own branch. Whoever adds someone chooses their first password and gives it to them.
   Firebase also emails them a link to confirm their address, after which "Continue with Google" works next to
   the password. A student without an email signs in with their student number.
2. A Branch Manager entered while adding a branch only gets that email. They then use Google, or choose a password
   with "Forgot password?". Without Firebase, the email has a link to choose a password.
3. Students can also make their own account in the mobile app. They join a class with its code, or a
   teacher adds or invites them.

Everyone can change their password in their settings. Easy ones such as "password123" or the person's own name are
refused. Changing the email that someone signs in with asks for their password, and the old address gets a message.
For someone who forgot their password, the school sets a new one on their page in the portal. Only the Director can do
that for a Branch Manager.

Directors and managers sign in on the portal; teachers and students in the mobile app. The portal has two-step
verification with an authenticator app, which managers must use unless the Director switches that off.

An account works on one device at a time. Signing in on another device signs out the one before it, which then
says why. Several tabs of the same browser count as one device.

## Run it on your computer

You need PHP 8.3 or newer, Composer, Flutter 3.50.1 and a Postgres database.
**Don't use the live database for development or tests.**

```bash
cd Backend
composer install
cp .env.example .env            # fill in the DB_ values
php artisan key:generate
php artisan migrate
php artisan school:create-director you@example.com   # asks for a name and a password
php artisan storage:link
php artisan serve
```

Emails are written to `Backend/storage/logs/laravel.log`, so invite links can be copied from there.
Scheduled announcements, reports and reminders run while `php artisan schedule:work` is running.

```bash
cd Frontend/management_web
cp .env.example .env
flutter run -d chrome --web-port 3000   # the API only accepts the ports in CORS_ALLOWED_ORIGINS
```

```bash
cd Frontend/mobile_app
cp .env.example .env            # the file explains which address to use
flutter run
```

## Checks

GitHub runs these on every pull request and on `main`, and Render only deploys when they pass:

```bash
cd Backend && vendor/bin/pint --test && php artisan test
cd Frontend/management_web && flutter analyze --no-fatal-infos && flutter test
cd Frontend/mobile_app && flutter analyze --no-fatal-infos && flutter test
```

The backend tests use an in-memory SQLite database, and on GitHub also Postgres.

Going live, updating and undoing a release: see [RELEASE.md](RELEASE.md).
