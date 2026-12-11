#! /usr/bin/bash

set -e

source ./.env

mkdir -p "${MSSQL_DATA_PATH}"
# The 2025 image runs sqlservr as uid 10001 and will not create this directory itself.
chown 10001:0 "${MSSQL_DATA_PATH}"
chmod 770 "${MSSQL_DATA_PATH}"

if [ ! -f ./mssql.conf ]; then
  echo "[ERROR] SQL Server config not found: ./mssql.conf" >&2
  exit 1
fi
# Lands at /var/opt/mssql/mssql.conf through the data directory mount.
# Startup writes the agent and memory env values into this copy, not ./mssql.conf.
if [ -f "${MSSQL_DATA_PATH}/mssql.conf" ]; then
  echo "[INFO] Config already exists, skipping copy: ${MSSQL_DATA_PATH}/mssql.conf"
else
  cp ./mssql.conf "${MSSQL_DATA_PATH}/mssql.conf"
fi
chown 10001:0 "${MSSQL_DATA_PATH}/mssql.conf"
chmod 660 "${MSSQL_DATA_PATH}/mssql.conf"

export ACCEPT_EULA=${ACCEPT_EULA}
export MSSQL_IMAGE=${MSSQL_IMAGE}
export MSSQL_SA_PASSWORD=${MSSQL_SA_PASSWORD}
export MSSQL_PID=${MSSQL_PID}
export MSSQL_AGENT_ENABLED=${MSSQL_AGENT_ENABLED}
export MSSQL_MEMORY_LIMIT_MB=${MSSQL_MEMORY_LIMIT_MB}
export MSSQL_PORT=${MSSQL_PORT}
export MSSQL_DATA_PATH=${MSSQL_DATA_PATH}
export MSSQL_MEMORY_LIMIT=${MSSQL_MEMORY_LIMIT}
export MSSQL_MEMORY_RESERVATION=${MSSQL_MEMORY_RESERVATION}

echo "[INFO] Pulling image (${MSSQL_IMAGE}) from docker..."
docker pull "${MSSQL_IMAGE}"

echo "[INFO] Deploying as stack..."
docker stack deploy --with-registry-auth \
  --resolve-image=always \
  --detach=true \
  --compose-file docker-compose.yml common
