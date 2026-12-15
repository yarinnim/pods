-- {USER_NAME}=admin
-- {USER_PWD}=admin@Secret1
-  {DATABASE}=mydb

-- Step 1: Create the server-level login
USE master;
CREATE LOGIN {USER_NAME} WITH PASSWORD = '{USER_PWD}';

-- Step 2: Switch to your target database and create the mapped database user
USE {DATATABASE};
CREATE USER {USER_NAME} FOR LOGIN {USER_NAME};

-- By default, a newly created user has no permissions to read or write data.
-- Add the user to the appropriate built-in database role(s):


-- Standard application access (read and write data in all tables)
-- ALTER ROLE db_datareader ADD MEMBER app_user;
-- ALTER ROLE db_datawriter ADD MEMBER app_user;

-- OR: Full administrative access to this specific database (needed if running migrations/DDL)
-- ALTER ROLE db_owner ADD MEMBER app_user;
ALTER ROLE db_owner add MEMBER {USER_NAME};
