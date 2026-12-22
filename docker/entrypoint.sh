#!/bin/sh
set -e

# Cache config/route/view saat container aplikasi start (membaca .env yang di-mount)
if [ "$1" = "php-fpm" ]; then
    php artisan optimize
fi

exec "$@"
