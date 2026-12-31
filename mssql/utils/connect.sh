#! /usr/bin/bash

set -e

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
cd "${SCRIPT_DIR}"

if [ ! -f "${SCRIPT_DIR}/.env" ]; then
  echo "[ERROR] Missing ${SCRIPT_DIR}/.env" >&2
  exit 1
fi
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/.env"

for var in MSSQL_HOST MSSQL_PORT MSSQL_USER MSSQL_PASSWORD; do
  if [ -z "${!var}" ]; then
    echo "[ERROR] ${var} is not set in ${SCRIPT_DIR}/.env" >&2
    exit 1
  fi
done

SQLCMD=/opt/mssql-tools18/bin/sqlcmd
if [ ! -x "${SQLCMD}" ]; then
  echo "[ERROR] sqlcmd is not installed. Run ./install-client.sh" >&2
  exit 1
fi

# -C trusts the container certificate. sqlcmd 18 encrypts the connection by default.
export SQLCMDPASSWORD="${MSSQL_PASSWORD}"
exec "${SQLCMD}" -S "${MSSQL_HOST},${MSSQL_PORT}" -U "${MSSQL_USER}" -C "$@"
