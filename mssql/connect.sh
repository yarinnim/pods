#! /usr/bin/bash

set -e

cd "$(dirname "$0")"
source ./.env

SQLCMD=/opt/mssql-tools18/bin/sqlcmd
if [ ! -x "${SQLCMD}" ]; then
  echo "[ERROR] sqlcmd is not installed. Run ./install-client.sh" >&2
  exit 1
fi

# -C trusts the container certificate. sqlcmd 18 encrypts the connection by default.
export SQLCMDPASSWORD="${MSSQL_SA_PASSWORD}"
exec "${SQLCMD}" -S "127.0.0.1,${MSSQL_PORT}" -U sa -C "$@"
