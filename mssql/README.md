# MSSQL Express

## Backup

backup.sh is long because SQL Server will not write a dump straight to a zip file.
The script has to ask the engine for a .bak, then pack that file itself.

SQL Server only creates a backup on a path inside the container.
That path is /var/opt/mssql/backup, which on the host is /var/data/mssql/backup.
The directory has to exist and be owned by user id 10001,
the account the engine runs as, or BACKUP DATABASE fails.
The script starts with sudo for the same reason: after the engine writes the .bak,
that file belongs to 10001, and the script still has to read it, zip it, and delete it.

Express cannot compress a backup, so the .bak is stored as-is.
The script zips it afterward and removes the .bak, leaving one .zip in the backup folder.
The zip also contains database.txt with the real database name.
The file name itself is reduced to letters, numbers, ., _, and -,
so a name with a space or a slash still restores as the original database.

The sqlcmd flags and the two quoting functions are there so the script
can both run BACKUP DATABASE and read a clean list of database names.
] and ' in a name would break the SQL statement, so they are escaped.
With no argument, it backs up every online user database and skips master,
model, msdb, and tempdb. With a name, it checks that the database exists,
then backs up only that one.

## Restor

restore.sh is long because SQL Server will not restore from a zip,
and it will not put the database files back on its own when the backup came from another path.

The script starts by listing the zip files in /var/data/mssql/backup and asking you to pick one.
That menu is there so a restore is a choice, and the second prompt is there because
restoring replaces the database if it already exists. The zip is only a package:
the script unzips it, reads the real database name from database.txt,
and copies the .bak into the backup folder. The engine can read that folder only when
the file is owned so user id 10001 can open it, which is why this script also uses sudo.

RESTORE DATABASE then needs a destination for every file stored in the backup.
RESTORE FILELISTONLY returns those files. A row marked D is a data file and goes
to /var/opt/mssql/data. A row marked L is the log and goes to /var/opt/mssql/log.
Those MOVE clauses are what place the files in this container. Without them,
SQL Server tries to recreate the files at the original paths from the machine that
made the backup, and those paths are not on this host.

If the database is already there, other connections can block the restore.
The script disconnects them with SINGLE_USER, replaces the database, then sets it back
to MULTI_USER. If the restore fails, it still tries to return the database to
MULTI_USER and deletes the temporary .bak.
