-- RESTORE DATABASE {DATABASE_NAME}
RESTORE DATABASE SMS_PT_Next
-- FROM DISK = '/var/opt/mssql/backup/{BACKUP_FILE}.bak'
FROM DISK = '/var/opt/mssql/backup/SMS_PT_Next-20261215-100051.bak'
WITH 
  -- MOVE '{DATABASE_LOGICAL_DATA_NAME}' TO '/var/opt/mssql/data/{DATABASE_NAME}.mdf',
  MOVE 'SMS_PT' TO '/var/opt/mssql/data/SMS_PT_Next.mdf',
  MOVE 'SMS_PT_log' TO '/var/opt/mssql/data/SMS_PT_Next_log.ldf',
  REPLACE,
  STATS = 10;
GO
