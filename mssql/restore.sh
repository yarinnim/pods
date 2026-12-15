#! /usr/bin/bash

set -e

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
cd "${SCRIPT_DIR}"

if [ "$(id -u)" -ne 0 ]; then
  exec sudo -- "${SCRIPT_DIR}/restore.sh" "$@"
fi

if [ ! -f "${SCRIPT_DIR}/.env" ]; then
  echo "[ERROR] Missing ${SCRIPT_DIR}/.env" >&2
  exit 1
fi
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/.env"

for var in MSSQL_HOST MSSQL_PORT MSSQL_USER MSSQL_PASSWORD MSSQL_DATA_PATH; do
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

BACKUP_DIR="${MSSQL_DATA_PATH}/backup"
if [ ! -d "${BACKUP_DIR}" ]; then
  echo "[ERROR] Backup folder not found: ${BACKUP_DIR}" >&2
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

mapfile -t files < <(find "${BACKUP_DIR}" -mindepth 1 -maxdepth 2 -type f -name '*.zip' | sort -r)
if [ "${#files[@]}" -eq 0 ]; then
  echo "[INFO] No backup files in ${BACKUP_DIR}"
  exit 0
fi

echo "Backup folder: ${BACKUP_DIR}"
i=1
for f in "${files[@]}"; do
  size=$(du -h "${f}" | awk '{print $1}')
  printf '  %d) %s (%s)\n' "${i}" "${f#"${BACKUP_DIR}/"}" "${size}"
  i=$((i + 1))
done

printf 'Choose a backup [1-%d]: ' "${#files[@]}"
read -r choice
case "${choice}" in
  ''|*[!0-9]*)
    echo "[ERROR] Enter a number from the list." >&2
    exit 1
    ;;
esac
if [ "${choice}" -lt 1 ] || [ "${choice}" -gt "${#files[@]}" ]; then
  echo "[ERROR] Enter a number from the list." >&2
  exit 1
fi

zip_path="${files[$((choice - 1))]}"
db=$(unzip -p "${zip_path}" database.txt | tr -d '\r' | head -n 1)
if [ -z "${db}" ]; then
  echo "[ERROR] ${zip_path} has no database name." >&2
  exit 1
fi

printf 'Restore [%s] from %s? This replaces the database if it already exists. [y/N] ' "${db}" "$(basename "${zip_path}")"
read -r answer
case "${answer}" in
  y|Y|yes|YES) ;;
  *)
    echo "[INFO] Cancelled."
    exit 0
    ;;
esac

stage=$(mktemp -d)
unzip -q -j "${zip_path}" -d "${stage}"
bak_src=$(find "${stage}" -maxdepth 1 -type f -name '*.bak' | head -n 1)
if [ -z "${bak_src}" ]; then
  echo "[ERROR] ${zip_path} does not contain a .bak file." >&2
  rm -rf "${stage}"
  exit 1
fi

mkdir -p "${BACKUP_DIR}"
chown 10001:0 "${BACKUP_DIR}"
chmod 770 "${BACKUP_DIR}"
restore_bak="${BACKUP_DIR}/restore-$$.bak"
cp "${bak_src}" "${restore_bak}"
chmod 644 "${restore_bak}"
rm -rf "${stage}"

container_path="/var/opt/mssql/backup/$(basename "${restore_bak}")"
db_ident=$(sql_ident "${db}")
db_sql=$(sql_literal "${db}")
disk_sql=$(sql_literal "${container_path}")

filelist=$(query "RESTORE FILELISTONLY FROM DISK = N'${disk_sql}';")
moves=""
data_n=0
while IFS='|' read -r logical _physical type _; do
  logical=$(printf '%s' "${logical}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
  [ -z "${logical}" ] && continue
  type=$(printf '%s' "${type}" | tr -d '[:space:]')
  safe_logical=$(printf '%s' "${logical}" | tr -c 'A-Za-z0-9._-' '_')
  case "${type}" in
    D)
      data_n=$((data_n + 1))
      if [ "${data_n}" -eq 1 ]; then
        ext="mdf"
      else
        ext="ndf"
      fi
      target="/var/opt/mssql/data/${safe_logical}.${ext}"
      ;;
    L)
      target="/var/opt/mssql/log/${safe_logical}.ldf"
      ;;
    *)
      continue
      ;;
  esac
  if [ -n "${moves}" ]; then
    moves="${moves}, "
  fi
  moves="${moves}MOVE N'$(sql_literal "${logical}")' TO N'$(sql_literal "${target}")'"
done <<< "${filelist}"

if [ -z "${moves}" ]; then
  echo "[ERROR] Could not read files from ${restore_bak}" >&2
  rm -f "${restore_bak}"
  exit 1
fi

echo "[INFO] Restoring ${db}..."
set +e
SQLCMDPASSWORD="${MSSQL_PASSWORD}" "${SQLCMD}" \
  -S "${MSSQL_HOST},${MSSQL_PORT}" -U "${MSSQL_USER}" -C -b -x \
  -Q "SET NOCOUNT ON;
IF DB_ID(N'${db_sql}') IS NOT NULL
  ALTER DATABASE [${db_ident}] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
RESTORE DATABASE [${db_ident}] FROM DISK = N'${disk_sql}'
WITH ${moves}, REPLACE, STATS = 10;
ALTER DATABASE [${db_ident}] SET MULTI_USER;"
status=$?
set -e

if [ "${status}" -ne 0 ]; then
  query "IF DB_ID(N'${db_sql}') IS NOT NULL ALTER DATABASE [${db_ident}] SET MULTI_USER;" || true
  rm -f "${restore_bak}"
  exit "${status}"
fi

rm -f "${restore_bak}"
echo "[INFO] Restored ${db}"
