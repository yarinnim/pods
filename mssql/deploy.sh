#! /usr/bin/bash

set -e

source ./.env

if [ -z "${MSSQL_SA_PASSWORD}" ]; then
  echo "[ERROR] MSSQL_SA_PASSWORD is not set in .env" >&2
  exit 1
fi

# mssql.conf names these paths, and first start does not create them.
mkdir -p \
  "${MSSQL_DATA_PATH}/data" \
  "${MSSQL_DATA_PATH}/log" \
  "${MSSQL_DATA_PATH}/secrets" \
  "${MSSQL_DATA_PATH}/backup"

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

# The 2025 image runs sqlservr as uid 10001.
chown -R 10001:0 "${MSSQL_DATA_PATH}"
find "${MSSQL_DATA_PATH}" -type d -exec chmod 755 {} \;
chmod 660 "${MSSQL_DATA_PATH}/mssql.conf"

export ACCEPT_EULA=${ACCEPT_EULA}
export MSSQL_IMAGE=${MSSQL_IMAGE}
export MSSQL_SA_PASSWORD=${MSSQL_SA_PASSWORD}
export MSSQL_PID=${MSSQL_PID}
export MSSQL_AGENT_ENABLED=${MSSQL_AGENT_ENABLED}
export MSSQL_MEMORY_LIMIT_MB=${MSSQL_MEMORY_LIMIT_MB}
export MSSQL_CPU_LIMIT=${MSSQL_CPU_LIMIT}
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

echo "[INFO] Waiting for the system database (up to 5 minutes)..."
master="${MSSQL_DATA_PATH}/data/master.mdf"
ready=0
for i in $(seq 1 60); do
  if [ -f "${master}" ]; then
    ready=1
    break
  fi
  if [ $((i % 3)) -eq 0 ]; then
    echo "[INFO] Still waiting ($((i * 5))s). Latest task:"
    docker service ps common_mssql --format 'table {{.Name}}\t{{.CurrentState}}\t{{.Error}}' 2>/dev/null | head -4 || true
  fi
  sleep 5
done

if [ "${ready}" -ne 1 ]; then
  echo "[ERROR] SQL Server did not create ${master}" >&2
  docker service ps common_mssql --no-trunc || true
  docker service logs common_mssql --tail 50 || true
  exit 1
fi

echo "[INFO] System database created: ${master}"
