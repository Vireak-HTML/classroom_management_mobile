#!/bin/sh
set -e

case "$APP_KEY" in
    base64:*) ;;
    *) echo "APP_KEY must start with \"base64:\". Create one with: php artisan key:generate --show" >&2; exit 1 ;;
esac

php artisan package:discover --ansi
php artisan config:cache
php artisan route:cache
php artisan view:cache

if [ "$RUN_MIGRATIONS" = "true" ]; then
    php artisan migrate --force
fi

# Scheduled announcements, reports and reminders. Anything missed while the server was
# asleep is sent on the first run after it wakes.
(
    while true; do
        php artisan schedule:run --no-interaction --quiet || true
        sleep 60
    done
) &

export SERVER_NAME=":${PORT}"
exec frankenphp run --config /etc/frankenphp/Caddyfile
