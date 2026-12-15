#! /usr/bin/bash

set -e

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
cd "${SCRIPT_DIR}"

if [ "$(id -u)" -ne 0 ]; then
  exec sudo -- "${SCRIPT_DIR}/download.sh" "$@"
fi

load_env() {
  if [ ! -f "${SCRIPT_DIR}/.env" ]; then
    echo "[ERROR] Missing ${SCRIPT_DIR}/.env" >&2
    exit 1
  fi
  # shellcheck disable=SC1091
  source "${SCRIPT_DIR}/.env"

  for var in MSSQL_HOST MSSQL_DATA_PATH MSSQL_SSH_USER MSSQL_REMOTE_BACKUP_PATH; do
    if [ -z "${!var}" ]; then
      echo "[ERROR] ${var} is not set in ${SCRIPT_DIR}/.env" >&2
      exit 1
    fi
  done

  BACKUP_DIR="${MSSQL_DATA_PATH}/backup"
  ssh_port="${MSSQL_SSH_PORT:-22}"
  remote_root="${MSSQL_REMOTE_BACKUP_PATH%/}"
}

prepare_backup_dir() {
  mkdir -p "${BACKUP_DIR}"
  chown 10001:0 "${BACKUP_DIR}"
  chmod 770 "${BACKUP_DIR}"
}

setup_ssh() {
  ssh_opts=(
    -o PreferredAuthentications=password,keyboard-interactive
    -o PubkeyAuthentication=no
    -o PasswordAuthentication=yes
    -o KbdInteractiveAuthentication=yes
    -o StrictHostKeyChecking=accept-new
    -o NumberOfPasswordPrompts=3
  )
}

list_remote_backups() {
  echo "[INFO] Listing backups on ${MSSQL_HOST}. Enter the SSH password when asked."
  mapfile -t remote_files < <(ssh "${ssh_opts[@]}" -p "${ssh_port}" "${MSSQL_SSH_USER}@${MSSQL_HOST}" \
    "find '${remote_root}' -type f -name '*.bak' | sort -r" < /dev/tty)

  if [ "${#remote_files[@]}" -eq 0 ]; then
    echo "[INFO] No .bak files in ${remote_root}"
    exit 0
  fi

  cleaned=()
  for f in "${remote_files[@]}"; do
    f=$(printf '%s' "${f}" | tr -d '\r')
    [ -z "${f}" ] && continue
    cleaned+=("${f}")
  done
  remote_files=("${cleaned[@]}")
}

choose_backup() {
  echo "Remote backup folder: ${remote_root}"
  i=1
  current_db=""
  for f in "${remote_files[@]}"; do
    relative="${f#"${remote_root}/"}"
    db_name=$(dirname "${relative}")
    file_name=$(basename "${relative}")
    if [ "${db_name}" = "." ]; then
      db_name=$(printf '%s' "${file_name}" | sed -E 's/-[0-9]{8}-[0-9]{6}\.bak$//')
    fi
    if [ "${db_name}" != "${current_db}" ]; then
      printf '\n%s:\n' "${db_name}"
      current_db="${db_name}"
    fi
    printf -- '- %d) %s\n' "${i}" "${file_name}"
    i=$((i + 1))
  done
  echo

  printf 'Choose a backup [1-%d]: ' "${#remote_files[@]}"
  read -r choice
  case "${choice}" in
    ''|*[!0-9]*)
      echo "[ERROR] Enter a number from the list." >&2
      exit 1
      ;;
  esac
  if [ "${choice}" -lt 1 ] || [ "${choice}" -gt "${#remote_files[@]}" ]; then
    echo "[ERROR] Enter a number from the list." >&2
    exit 1
  fi

  remote_file="${remote_files[$((choice - 1))]}"
  remote_file=$(printf '%s' "${remote_file}" | tr -d '\r')
  relative="${remote_file#"${remote_root}/"}"
  db_folder=$(dirname "${relative}")
  bak_name=$(basename "${relative}")
  if [ "${db_folder}" = "." ]; then
    db_folder=$(printf '%s' "${bak_name}" | sed -E 's/-[0-9]{8}-[0-9]{6}\.bak$//')
  fi
  local_dir="${BACKUP_DIR}/${db_folder}"
}

prepare_local_dir() {
  mkdir -p "${local_dir}"
  chown 10001:0 "${local_dir}"
  chmod 770 "${local_dir}"
}

download_bak() {
  echo "[INFO] Downloading ${relative}. Enter the SSH password when asked."
  scp -P "${ssh_port}" "${ssh_opts[@]}" \
    "${MSSQL_SSH_USER}@${MSSQL_HOST}:${remote_file}" \
    "${local_dir}/"
}

zip_bak() {
  local_bak="${local_dir}/${bak_name}"
  zip_path="${local_dir}/${bak_name%.bak}.zip"
  meta_dir=$(mktemp -d)
  printf '%s\n' "${db_folder}" > "${meta_dir}/database.txt"
  cp "${local_bak}" "${meta_dir}/${bak_name}"
  zip -j -q "${zip_path}" "${meta_dir}/database.txt" "${meta_dir}/${bak_name}"
  rm -rf "${meta_dir}" "${local_bak}"
  echo "[INFO] Wrote ${zip_path}"
}

load_env
prepare_backup_dir
setup_ssh
list_remote_backups
choose_backup
prepare_local_dir
download_bak
zip_bak
