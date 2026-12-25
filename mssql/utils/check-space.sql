-- Run this query to see how much space is actually
-- unused inside each file before shrinking:
SELECT
  name AS LogicalName,
  type_desc,
  size / 128.0 AS TotalSizeMB,
  size / 128.0 - CAST(FILEPROPERTY(name, 'SpaceUsed') AS INT) / 128.0 AS FreeSpaceMB
FROM sys.database_files;
GO
