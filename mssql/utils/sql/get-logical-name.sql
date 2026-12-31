-- LogicalName, Type (D = data, L = log), and the path stored in the backup.
-- FROM DISK = '/var/opt/mssql/backup/{BACKUP_FILE}.bak'
-- FROM DISK = '/var/opt/mssql/backup/sms_pt_btb/a9415d5a-ae89-4959-92aa-2de61076b7ff.bak'


-- RESTORE FILELISTONLY 
-- FROM DISK = '/var/opt/mssql/backup/sms-pt-psis4/10b42db1-913e-4b25-b0b8-f505cb3dcfa6.bak';
-- GO;

IF OBJECT_ID('tempdb..#backup_files') IS NOT NULL
  DROP TABLE #backup_files;
GO

CREATE TABLE #backup_files (
  LogicalName nvarchar(128),
  PhysicalName nvarchar(260),
  Type char(1),
  FileGroupName nvarchar(128),
  Size numeric(20, 0),
  MaxSize numeric(20, 0),
  FileId bigint,
  CreateLSN numeric(25, 0),
  DropLSN numeric(25, 0),
  UniqueId uniqueidentifier,
  ReadOnlyLSN numeric(25, 0),
  ReadWriteLSN numeric(25, 0),
  BackupSizeInBytes bigint,
  SourceBlockSize int,
  FileGroupId int,
  LogGroupGUID uniqueidentifier,
  DifferentialBaseLSN numeric(25, 0),
  DifferentialBaseGUID uniqueidentifier,
  IsReadOnly bit,
  IsPresent bit,
  TDEThumbprint varbinary(32),
  SnapshotUrl nvarchar(360)
);
GO

INSERT INTO #backup_files
-- EXEC(N'RESTORE FILELISTONLY FROM DISK = N''/var/opt/mssql/backup/sms_pt_kkis/3fa00a58-2467-4e6f-a136-6a56f97f581c.bak''');
-- EXEC(N'RESTORE FILELISTONLY FROM DISK = N''/var/opt/mssql/backup/sms-pt-psis4/10b42db1-913e-4b25-b0b8-f505cb3dcfa6.bak''');
-- EXEC(N'RESTORE FILELISTONLY FROM DISK = N''/var/opt/mssql/backup/sms-pt/6f0bb182-6016-480a-b079-ffe7d6f31d12.bak''');
EXEC(N'RESTORE FILELISTONLY FROM DISK = N''/var/opt/mssql/backup/20261224-SMS_PT_ELT.BAK''');
GO

SELECT LogicalName, Type, PhysicalName
FROM #backup_files
ORDER BY FileId;
GO
