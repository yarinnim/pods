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

for var in MSSQL_HOST MSSQL_PORT MSSQL_USER MSSQL_PASSWORD \
  MSSQL_LINK_NAME MSSQL_LINK_HOST MSSQL_LINK_PORT MSSQL_LINK_USER MSSQL_LINK_PASSWORD; do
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

link_ident=$(sql_ident "${MSSQL_LINK_NAME}")
link_sql=$(sql_literal "${MSSQL_LINK_NAME}")
host_sql=$(sql_literal "${MSSQL_LINK_HOST},${MSSQL_LINK_PORT}")
user_sql=$(sql_literal "${MSSQL_LINK_USER}")
pass_sql=$(sql_literal "${MSSQL_LINK_PASSWORD}")

echo "[INFO] Linking ${MSSQL_LINK_NAME} to ${MSSQL_LINK_HOST},${MSSQL_LINK_PORT}..."
SQLCMDPASSWORD="${MSSQL_PASSWORD}" "${SQLCMD}" \
  -S "${MSSQL_HOST},${MSSQL_PORT}" -U "${MSSQL_USER}" -C -b -x \
  -Q "SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM sys.servers WHERE name = N'${link_sql}' AND is_linked = 1)
  EXEC master.dbo.sp_dropserver @server = N'${link_sql}', @droplogins = 'droplogins';
EXEC master.dbo.sp_addlinkedserver
  @server = N'${link_sql}',
  @srvproduct = N'',
  @provider = N'MSOLEDBSQL',
  @provstr = N'encrypt=mandatory;trustservercertificate=yes',
  @datasrc = N'${host_sql}';
EXEC master.dbo.sp_addlinkedsrvlogin
  @rmtsrvname = N'${link_sql}',
  @useself = N'False',
  @locallogin = NULL,
  @rmtuser = N'${user_sql}',
  @rmtpassword = N'${pass_sql}';
EXEC master.dbo.sp_serveroption @server = N'${link_sql}', @optname = N'rpc', @optvalue = N'true';
EXEC master.dbo.sp_serveroption @server = N'${link_sql}', @optname = N'rpc out', @optvalue = N'true';
EXEC master.dbo.sp_serveroption @server = N'${link_sql}', @optname = N'data access', @optvalue = N'true';"

echo "[INFO] Testing ${MSSQL_LINK_NAME}..."
SQLCMDPASSWORD="${MSSQL_PASSWORD}" "${SQLCMD}" \
  -S "${MSSQL_HOST},${MSSQL_PORT}" -U "${MSSQL_USER}" -C -b -x -h -1 -y 200 \
  -Q "SET NOCOUNT ON; SELECT remote_name FROM OPENQUERY([${link_ident}], 'SELECT @@SERVERNAME AS remote_name');"

echo "[INFO] Linked server ${MSSQL_LINK_NAME} is ready."
