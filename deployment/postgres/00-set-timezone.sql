-- Set time zone on the Postgres engine. Runs once at first container init
-- because the file lives in /docker-entrypoint-initdb.d/.

ALTER SYSTEM SET timezone = 'America/Caracas';
SELECT pg_reload_conf();
