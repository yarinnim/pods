#!/bin/sh
set -e

if [ ! -f /var/www/artisan ]; then
  echo "reverb: /var/www/artisan is missing; reverb disabled"
  exec sleep infinity
fi

if ! php /var/www/artisan list --raw 2>/dev/null | grep -q '^reverb:start'; then
  echo "reverb: reverb:start is not installed; reverb disabled"
  exec sleep infinity
fi

exec php /var/www/artisan reverb:start \
  --host="${REVERB_SERVER_HOST:-0.0.0.0}" \
  --port="${REVERB_SERVER_PORT:-8080}"
