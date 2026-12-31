#!/bin/sh
set -eu

DB_FILE="${DB_FILE:-var/data.db}"
mkdir -p var "$(dirname "$DB_FILE")"

if [ ! -f vendor/autoload.php ] && command -v composer >/dev/null 2>&1; then
    composer install --no-interaction --prefer-dist
fi

if [ "${1:-}" = "supervisord" ] || [ "${1:-}" = "php-fpm" ]; then
    DB_IS_NEW=0
    if [ ! -s "$DB_FILE" ]; then
        DB_IS_NEW=1
    fi

    if [ -f bin/console ]; then
        php bin/console doctrine:migrations:migrate --no-interaction --allow-no-migration

        if [ "${APP_ENV:-dev}" = "dev" ] && [ "${LOAD_FIXTURES:-1}" = "1" ] && [ "$DB_IS_NEW" = "1" ]; then
            php bin/console doctrine:fixtures:load --no-interaction
        fi

        if [ "${APP_ENV:-dev}" = "prod" ] && [ ! -d var/cache/prod ]; then
            php bin/console cache:warmup --no-interaction
        fi
    fi
fi

exec "$@"
