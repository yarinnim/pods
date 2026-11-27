SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE (query ILIKE 'DISCARD ALL%' OR query ILIKE 'DEALLOCATE%')
  --  AND state = 'active'
  AND pid <> pg_backend_pid();