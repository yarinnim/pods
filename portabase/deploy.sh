#! /usr/bin/bash

set -e

source ./.env

mkdir -p "${PORTABASE_DATA_PATH}"

export PORTABASE_PORT=${PORTABASE_PORT}
export PORTABASE_DATA_PATH=${PORTABASE_DATA_PATH}
export TZ=${TZ}
export PROJECT_URL=${PROJECT_URL}
export PROJECT_NAME=${PROJECT_NAME}
export PROJECT_SECRET=${PROJECT_SECRET}
export TUSD_BEHIND_PROXY=${TUSD_BEHIND_PROXY}

export POSTGRES_USER=${POSTGRES_USER}
export POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
export POSTGRES_HOST=${POSTGRES_HOST}
export POSTGRES_PORT=${POSTGRES_PORT}
export POSTGRES_DB=${POSTGRES_DB}

echo "[INFO] Deploying dashboard as stack..."
docker stack deploy --with-registry-auth \
  --resolve-image=always \
  --detach=true \
  --compose-file docker-compose.yml common
