# ClassMaster API

Laravel 13. Start with the [README of the project](../README.md) and the [release guide](../RELEASE.md).

- **Routes:** `routes/api.php`, all under `/api/v1`. `php artisan route:list --path=api` shows them.
- **Who may do what:** `role_permissions`, edited by the Director in the portal and checked on every request.
- **Numbers on dashboards and reports:** `app/Services/SchoolMetrics.php`, so every page shows the same ones.
- **Time:** saved in UTC. `App\Support\SchoolTime` decides what "today" is, from `SCHOOL_TIMEZONE`.
- **Scheduled work:** `php artisan school:send-due` runs every minute and catches up after a pause.
- **New tables:** also enable row level security in the migration, or Supabase shows the table to anyone
  with the project's public key. A test on Postgres checks this.
- **Limits on requests:** `limitRequests()` in `AppServiceProvider`. A new route that sends, uploads or guesses
  something needs one. On Render they count per visitor with the address that Cloudflare passes on
  (`services.behind_cloudflare`). Keep that off anywhere without Cloudflare in front, or anyone can fake it.
- **New routes:** `EveryRouteTest` goes through all of them: signed out, from another branch and with
  nonsense as input. `SecurityTest` holds the attacks that worked once.
- **Container:** `Dockerfile` and `docker/start.sh`. It listens on port 10000.
