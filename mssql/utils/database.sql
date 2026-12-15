SELECT 
  database_id AS ID,
  name AS DatabaseName,
  state_desc AS State,
  recovery_model_desc AS RecoveryModel,
  create_date AS CreatedDate
FROM sys.databases
ORDER BY name;
GO
