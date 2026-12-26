#! /usr/bin/bash

set -e

source ./.env-agent

mkdir -p "${PORTABASE_AGENT_PATH}"

export TZ=${TZ}
export PORTABASE_AGENT_PATH=${PORTABASE_AGENT_PATH}
export MSSQL_BACKUP_PATH=${MSSQL_BACKUP_PATH}
export AGENT_EDGE_KEY=${AGENT_EDGE_KEY}

mkdir -p "${MSSQL_BACKUP_PATH}"

echo "[INFO] Deploying agent as stack..."
docker stack deploy --with-registry-auth \
  --resolve-image=always \
  --detach=true \
  --compose-file docker-compose.agent.yml portabase-agent
