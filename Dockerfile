# syntax=docker/dockerfile:1

FROM php:8.4-fpm-alpine AS base

RUN apk add --no-cache sqlite-libs icu-libs supervisor \
    && apk add --no-cache --virtual .build-deps $PHPIZE_DEPS icu-dev \
    && docker-php-ext-install intl opcache \
    && apk del .build-deps

WORKDIR /app

COPY docker/php-fpm.conf /usr/local/etc/php-fpm.d/zz-app.conf
COPY docker/supervisord.conf /etc/supervisord.conf
COPY docker/entrypoint.sh /usr/local/bin/docker-entrypoint
RUN sed -i 's/\r$//' /usr/local/bin/docker-entrypoint \
    && chmod +x /usr/local/bin/docker-entrypoint \
    && mkdir -p /app/var/data /app/vendor \
    && chown -R www-data:www-data /app

EXPOSE 9000

ENV APP_ENV=prod \
    APP_DEBUG=0 \
    TPHP_USE_DIST=1

ENTRYPOINT ["docker-entrypoint"]
CMD ["supervisord", "-c", "/etc/supervisord.conf"]

FROM base AS dev

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
RUN apk add --no-cache git unzip shadow

# Match the host user, so the container can write to the bind-mounted project.
ARG UID=1000
ARG GID=1000
RUN groupmod -o -g "$GID" www-data \
    && usermod -o -u "$UID" www-data \
    && chown -R www-data:www-data /app

COPY docker/php.dev.ini $PHP_INI_DIR/conf.d/99-app.ini

ENV APP_ENV=dev \
    APP_DEBUG=1 \
    TPHP_USE_DIST=0 \
    COMPOSER_HOME=/tmp/composer

COPY --chown=www-data:www-data . .

USER www-data

FROM base AS builder

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
RUN apk add --no-cache git unzip

ENV COMPOSER_HOME=/tmp/composer

COPY --chown=www-data:www-data composer.json composer.lock tphp_autoload.php typephp.php ./
RUN chown -R www-data:www-data /app/vendor

USER www-data

RUN composer install --no-interaction --prefer-dist --no-scripts

COPY --chown=www-data:www-data . .

RUN php vendor/bin/tphp build --exclude=tests/** \
    && composer install --no-dev --no-interaction --prefer-dist --optimize-autoloader --no-scripts

FROM base AS prod

COPY docker/php.prod.ini $PHP_INI_DIR/conf.d/99-app.ini

COPY --from=builder --chown=www-data:www-data /app/bin ./bin
COPY --from=builder --chown=www-data:www-data /app/config ./config
COPY --from=builder --chown=www-data:www-data /app/dist ./dist
COPY --from=builder --chown=www-data:www-data /app/migrations ./migrations
COPY --from=builder --chown=www-data:www-data /app/public ./public
COPY --from=builder --chown=www-data:www-data /app/src ./src
COPY --from=builder --chown=www-data:www-data /app/templates ./templates
COPY --from=builder --chown=www-data:www-data /app/vendor ./vendor
COPY --from=builder --chown=www-data:www-data /app/.env /app/composer.json /app/tphp_autoload.php /app/typephp.php ./

USER www-data

RUN php bin/console cache:warmup --no-interaction
