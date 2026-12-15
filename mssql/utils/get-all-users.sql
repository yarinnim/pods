SELECT
  name AS LoginName,
  type_desc AS LoginType,
  is_disabled AS IsDisabled,
  create_date AS CreatedDate
FROM sys.server_principals
WHERE type IN ('S', 'U', 'G') -- SQL Login, Windows User, Windows Group
  AND name NOT LIKE '##%'    -- Excludes internal system certificates
  AND principal_id > 4
ORDER BY name;


SELECT 
  name AS UserName,
  type_desc AS UserType,
  authentication_type_desc AS AuthType,
  create_date AS CreatedDate
FROM sys.database_principals
WHERE type IN ('S', 'U', 'G') -- SQL User, Windows User, Windows Group
  AND principal_id > 4        -- Excludes built-in users (dbo, guest, sys, INFORMATION_SCHEMA)
ORDER BY name;
