#! /usr/bin/bash

set -e

cd "$(dirname "$0")"

if [ "$(id -u)" -ne 0 ]; then
  exec sudo -- "$0" "$@"
fi

source ./.env

SQLCMD=/opt/mssql-tools18/bin/sqlcmd
if [ ! -x "${SQLCMD}" ]; then
  echo "[ERROR] sqlcmd is not installed. Run ./install-client.sh" >&2
  exit 1
fi

BACKUP_DIR="${MSSQL_DATA_PATH}/backup"
mkdir -p "${BACKUP_DIR}"
chown 10001:0 "${BACKUP_DIR}"
chmod 770 "${BACKUP_DIR}"

sql_ident() {
  printf '%s' "$1" | sed 's/]/]]/g'
}

sql_literal() {
  printf '%s' "$1" | sed "s/'/''/g"
}

query() {
  SQLCMDPASSWORD="${MSSQL_SA_PASSWORD}" "${SQLCMD}" \
    -S "127.0.0.1,${MSSQL_PORT}" -U sa -C -b -x -r1 -h -1 -W -s "|" -w 65535 -y 0 \
    -Q "SET NOCOUNT ON; $1"
}

backup_one() {
  db="$1"
  stamp=$(date +%Y%m%d-%H%M%S)
  safe=$(printf '%s' "${db}" | tr -c 'A-Za-z0-9._-' '_')
  bak_name="${safe}-${stamp}.bak"
  container_path="/var/opt/mssql/backup/${bak_name}"
  host_path="${BACKUP_DIR}/${bak_name}"
  zip_path="${BACKUP_DIR}/${safe}-${stamp}.zip"

  echo "[INFO] Backing up ${db}..."
  SQLCMDPASSWORD="${MSSQL_SA_PASSWORD}" "${SQLCMD}" \
    -S "127.0.0.1,${MSSQL_PORT}" -U sa -C -b -x \
    -Q "BACKUP DATABASE [$(sql_ident "${db}")] TO DISK = N'$(sql_literal "${container_path}")' WITH INIT, CHECKSUM, STATS = 10;"

  meta_dir=$(mktemp -d)
  printf '%s\n' "${db}" > "${meta_dir}/database.txt"
  cp "${host_path}" "${meta_dir}/${bak_name}"
  zip -j -q "${zip_path}" "${meta_dir}/database.txt" "${meta_dir}/${bak_name}"
  rm -rf "${meta_dir}" "${host_path}"
  echo "[INFO] Wrote ${zip_path}"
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
if [ "${#databases[@]}" -eq 0 ]; then
  echo "[INFO] No user databases to back up."
  exit 0
fi

for db in "${databases[@]}"; do
  [ -z "${db}" ] && continue
  backup_one "${db}"
done
