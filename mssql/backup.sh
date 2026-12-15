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

sql_ident() {
  printf '%s' "$1" | sed 's/]/]]/g'
}

sql_literal() {
  printf '%s' "$1" | sed "s/'/''/g"
}

query() {
  SQLCMDPASSWORD="${MSSQL_PASSWORD}" "${SQLCMD}" \
    -S "${MSSQL_HOST},${MSSQL_PORT}" -U "${MSSQL_USER}" -C -b -x -r1 -h -1 -s "|" -w 65535 -y 4000 \
    -Q "SET NOCOUNT ON; $1"
}

backup_one() {
  db="$1"
  stamp=$(date +%Y%m%d-%H%M%S)
  safe=$(printf '%s' "${db}" | tr -c 'A-Za-z0-9._-' '_')
  bak_name="${safe}-${stamp}.bak"
  container_path="/var/opt/mssql/backup/${safe}/${bak_name}"

  echo "[INFO] Backing up ${db}..."
  SQLCMDPASSWORD="${MSSQL_PASSWORD}" "${SQLCMD}" \
    -S "${MSSQL_HOST},${MSSQL_PORT}" -U "${MSSQL_USER}" -C -b -x \
    -Q "BACKUP DATABASE [$(sql_ident "${db}")] TO DISK = N'$(sql_literal "${container_path}")' WITH INIT, CHECKSUM, STATS = 10;"

  echo "[INFO] Backup file on ${MSSQL_HOST}: ${container_path}"
}

if [ -n "${1:-}" ]; then
  exists=$(query "SELECT CASE WHEN DB_ID(N'$(sql_literal "$1")') IS NULL THEN 0 ELSE 1 END;")
  exists=$(printf '%s' "${exists}" | tr -d '[:space:]')
  if [ "${exists}" != "1" ]; then
    echo "[ERROR] Database not found: $1" >&2
    exit 1
  fi
  if [ "$1" = "tempdb" ]; then
    echo "[ERROR] tempdb cannot be backed up." >&2
    exit 1
  fi
  backup_one "$1"
  exit 0
fi

mapfile -t databases < <(query "SELECT name FROM sys.databases WHERE database_id > 4 AND state = 0 ORDER BY name;")
cleaned=()
for db in "${databases[@]}"; do
  db=$(printf '%s' "${db}" | tr -d '\r' | sed 's/[[:space:]]*$//')
  [ -z "${db}" ] && continue
  cleaned+=("${db}")
done
databases=("${cleaned[@]}")

if [ "${#databases[@]}" -eq 0 ]; then
  echo "[INFO] No user databases to back up."
  exit 0
fi

echo "Databases:"
i=1
for db in "${databases[@]}"; do
  printf -- '- %d) %s\n' "${i}" "${db}"
  i=$((i + 1))
done
echo

printf 'Choose a database to back up [1-%d]: ' "${#databases[@]}"
read -r choice
case "${choice}" in
  ''|*[!0-9]*)
    echo "[ERROR] Enter a number from the list." >&2
    exit 1
    ;;
esac
if [ "${choice}" -lt 1 ] || [ "${choice}" -gt "${#databases[@]}" ]; then
  echo "[ERROR] Enter a number from the list." >&2
  exit 1
fi

backup_one "${databases[$((choice - 1))]}"
