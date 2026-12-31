FROM php:8.3.36-fpm-alpine3.23

RUN apk add --no-cache \
  # Starts php-fpm, the queue worker, and Reverb.
  supervisor \
  # PostgreSQL client library for pdo_pgsql and pgsql.
  libpq \
  # GD: fonts, JPEG, PNG, WebP.
  freetype libjpeg-turbo libpng libwebp \
  # Runtime library for the PHP zip extension.
  libzip \
  # CLI tools. unzip is Composer's fallback for archives.
  zip unzip \
  # ICU library for the intl extension.
  icu-libs \
  # Full locale data. Alpine's default ICU data is incomplete.
  icu-data-full \
  # curl command. The PHP curl extension is already in the base image.
  curl \
  && apk add --no-cache --virtual .build-deps \
  # Headers to compile pdo_pgsql and pgsql.
  postgresql-dev \
  # Headers to compile GD with FreeType, JPEG, PNG, and WebP.
  freetype-dev libjpeg-turbo-dev libpng-dev libwebp-dev \
  # Headers to compile the PHP zip extension.
  libzip-dev \
  # Headers to compile the intl extension.
  icu-dev \
  && docker-php-source extract \
  && docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
  # pcntl is used by the queue worker and by Reverb.
  && docker-php-ext-install -j"$(nproc)" \
  exif pcntl bcmath gd intl pdo_pgsql pgsql zip \
  && docker-php-source delete \
  && apk del .build-deps \
  && mkdir -p /etc/supervisor.d \
  && cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"

COPY --from=composer:2.11.4 /usr/bin/composer /usr/bin/composer

COPY ./php/conf.d/zz-app.ini "$PHP_INI_DIR/conf.d/zz-app.ini"
COPY ./supervisord.conf /etc/supervisord.conf
COPY ./supervisor.d/worker.ini /etc/supervisor.d/worker.ini
COPY ./supervisor.d/reverb.ini /etc/supervisor.d/reverb.ini
COPY ./worker-entrypoint.sh /usr/local/bin/worker-entrypoint
COPY ./reverb-entrypoint.sh /usr/local/bin/reverb-entrypoint
RUN chmod +x /usr/local/bin/worker-entrypoint /usr/local/bin/reverb-entrypoint

WORKDIR /var/www

EXPOSE 8080

# php-fpm, the queue worker, and Reverb run as www-data.
CMD mkdir -p /var/www/bootstrap/cache /var/www/storage/logs \
  && chown -R www-data:www-data /var/www \
  && chmod -R 755 /var/www/bootstrap/cache /var/www/storage \
  && exec /usr/bin/supervisord -n -c /etc/supervisord.conf
