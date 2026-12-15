RESTORE DATABASE {DATABASE_NAME}
FROM DISK = '/var/opt/mssql/backup/{BACKUP_FILE}.bak'
WITH 
  MOVE '{DATABASE_LOGICAL_DATA_NAME}' TO '/var/opt/mssql/data/{DATABASE_NAME}.mdf',
  MOVE '{DATABASE_LOGICAL_LOG_NAME}e' TO '/var/opt/mssql/data/{DATABASE_NAME}_log.ldf',
  REPLACE,
  STATS = 10;
GO
