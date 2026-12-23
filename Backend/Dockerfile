# ── PHP packages ─────────────────────────────────────────────────────────────
FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist --no-interaction --ignore-platform-reqs
COPY . .
RUN composer dump-autoload --no-dev --optimize --no-scripts

# ── The API, served by FrankenPHP (also runs on ARM servers) ─────────────────
FROM dunglas/frankenphp:1-php8.3-bookworm

RUN install-php-extensions pdo_pgsql opcache \
    # The server listens on a port above 1024, so it does not need this privilege
    && setcap -r /usr/local/bin/frankenphp

COPY docker/php.ini "$PHP_INI_DIR/conf.d/zz-classmaster.ini"
WORKDIR /app
COPY --from=vendor --chown=www-data:www-data /app /app
RUN mkdir -p storage/framework/cache/data storage/framework/sessions storage/framework/views storage/logs bootstrap/cache \
    && chown -R www-data:www-data storage bootstrap/cache /data/caddy /config/caddy \
    && chmod +x docker/start.sh

# Each thread holds one database connection, and Supabase's free plan allows 15
ENV FRANKENPHP_CONFIG="num_threads 8" SERVER_ROOT=/app/public PORT=10000

USER www-data
EXPOSE 10000
CMD ["docker/start.sh"]
