-- RESTORE DATABASE {DATABASE_NAME}
-- FROM DISK = '/var/opt/mssql/backup/{BACKUP_FILE}.bak'
-- FROM DISK = '/var/opt/mssql/backup/sms_pt_btb/a9415d5a-ae89-4959-92aa-2de61076b7ff.bak'
-- Logical files for this backup: SMS_PT, SMS_ATTENDANCE, SMS_PT_log
-- The .bak still points at /mnt/volume_sgp1_01/data, which this server cannot write.
RESTORE DATABASE SMS_PT_KKIS
FROM DISK = '/var/opt/mssql/backup/sms_pt_kkis/3fa00a58-2467-4e6f-a136-6a56f97f581c.bak'
WITH
  MOVE 'SMS_PT' TO '/var/opt/mssql/data/SMS_PT_KKIS.mdf',
  MOVE 'SMS_ATTENDANCE' TO '/var/opt/mssql/data/SMS_ATTENDANCE_KKIS.ndf',
  MOVE 'SMS_PT_log' TO '/var/opt/mssql/log/SMS_PT_KKIS_log.ldf',
  REPLACE,
  STATS = 10;
GO
