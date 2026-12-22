# syntax=docker/dockerfile:1

# ─── 1. Dependency PHP (composer) ────────────────────────────────────────────
FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
# Ekstensi PHP (pgsql, gd, intl, ...) ada di stage "app", bukan di image composer
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist --no-interaction --ignore-platform-reqs
COPY . .
RUN composer dump-autoload --optimize --no-dev

# ─── 2. Build aset frontend (Vite) ───────────────────────────────────────────
FROM node:22-alpine AS assets
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY vite.config.js tailwind.config.js postcss.config.js ./
COPY resources ./resources
# Tailwind juga memindai view pagination di vendor
COPY --from=vendor /app/vendor/laravel/framework/src/Illuminate/Pagination/resources/views ./vendor/laravel/framework/src/Illuminate/Pagination/resources/views
RUN npm run build

# ─── 3. Aplikasi (PHP-FPM) ───────────────────────────────────────────────────
FROM php:8.3-fpm-alpine AS app

RUN apk add --no-cache \
        libpng-dev \
        libzip-dev \
        icu-dev \
        postgresql-dev \
    && docker-php-ext-install \
        pdo_pgsql \
        exif \
        pcntl \
        bcmath \
        gd \
        zip \
        intl \
        opcache

COPY docker/php/local.ini /usr/local/etc/php/conf.d/local.ini

WORKDIR /var/www

COPY --from=vendor --chown=www-data:www-data /app /var/www
COPY --from=assets --chown=www-data:www-data /app/public/build /var/www/public/build

# Struktur folder storage (isinya tidak ikut di-copy, lihat .dockerignore)
RUN mkdir -p storage/app/public storage/app/private \
        storage/framework/cache/data storage/framework/sessions storage/framework/views \
        storage/logs bootstrap/cache \
    && ln -sfn ../storage/app/public public/storage \
    && chown -R www-data:www-data storage bootstrap/cache

COPY docker/entrypoint.sh /usr/local/bin/entrypoint
RUN chmod +x /usr/local/bin/entrypoint

EXPOSE 9000
ENTRYPOINT ["entrypoint"]
CMD ["php-fpm"]

# ─── 4. Web server (nginx) ───────────────────────────────────────────────────
FROM nginx:1.27-alpine AS web
COPY docker/nginx/default.conf /etc/nginx/conf.d/default.conf
# File statis (build, favicon, symlink storage) dari image aplikasi
COPY --from=app /var/www/public /var/www/public
