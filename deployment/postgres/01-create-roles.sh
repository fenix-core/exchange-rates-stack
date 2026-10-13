#!/bin/bash
# Init script (runs once at first container init, as POSTGRES_USER = cluster admin).
#
# Creates the four DB-scoped roles that exchange-rates-api uses, with minimal privileges:
#
#   - exchange_rates_migration: DB owner. Runs DDL (CREATE/ALTER/DROP) on this
#                               database only. NOT cluster-wide SUPERUSER —
#                               cannot create other databases or roles.
#   - exchange_rates_app:       runtime CRUD on tables in schema `app`
#                               (SELECT/INSERT/UPDATE/DELETE). NO DDL.
#                               Used by the Rust binary's runtime pool.
#   - exchange_rates_readonly:  read-only on ALL tables in `app` (including
#                               audit, future auth/billing). For BI tools,
#                               internal admin reports, replication consumers.
#   - exchange_rates_public:    read-only on PUBLIC-FACING tables only
#                               (countries, currencies, providers, rates,
#                               provider_currencies, holidays). NO access to
#                               audit (rate_fetch_attempts) nor future
#                               auth/billing/PII tables. For external partner
#                               integrations or a future separate read pool.
#
# All roles get `search_path = app, public` so that queries and migrations work
# without explicit `app.` prefixes everywhere.
#
# Cluster admin (POSTGRES_USER = `postgres`) is kept neutral — never used by the
# app, only here at init time. DB ownership is transferred to exchange_rates_migration.
#
# Passwords come from docker secrets — never hardcoded in this file.

set -e

MIGRATION_PASSWORD=$(cat /run/secrets/postgres_migration_password)
APP_PASSWORD=$(cat /run/secrets/postgres_app_password)
READONLY_PASSWORD=$(cat /run/secrets/postgres_readonly_password)
PUBLIC_PASSWORD=$(cat /run/secrets/postgres_public_password)

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
	-- ---------------------------------------------------------------
	-- Migration role: DB owner, DDL on this DB, no cluster privileges
	-- ---------------------------------------------------------------
	CREATE ROLE exchange_rates_migration
		LOGIN PASSWORD '${MIGRATION_PASSWORD}'
		NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT;

	GRANT CONNECT, CREATE, TEMPORARY ON DATABASE ${POSTGRES_DB} TO exchange_rates_migration;
	ALTER ROLE exchange_rates_migration SET search_path TO app, public;

	-- Transfer DB ownership: migration role now owns the database and
	-- can CREATE SCHEMA, install trusted extensions, etc.
	ALTER DATABASE ${POSTGRES_DB} OWNER TO exchange_rates_migration;

	-- ---------------------------------------------------------------
	-- App role: runtime CRUD only, no DDL
	-- ---------------------------------------------------------------
	CREATE ROLE exchange_rates_app
		LOGIN PASSWORD '${APP_PASSWORD}'
		NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT
		CONNECTION LIMIT 50;

	GRANT CONNECT ON DATABASE ${POSTGRES_DB} TO exchange_rates_app;
	ALTER ROLE exchange_rates_app SET search_path TO app, public;

	-- ---------------------------------------------------------------
	-- Readonly role: SELECT on ALL tables in app (incl. audit + future auth)
	-- For BI, admin reports, replication consumers.
	-- ---------------------------------------------------------------
	CREATE ROLE exchange_rates_readonly
		LOGIN PASSWORD '${READONLY_PASSWORD}'
		NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT
		CONNECTION LIMIT 20;

	GRANT CONNECT ON DATABASE ${POSTGRES_DB} TO exchange_rates_readonly;
	ALTER ROLE exchange_rates_readonly SET search_path TO app, public;

	-- ---------------------------------------------------------------
	-- Public role: SELECT only on PUBLIC-FACING tables (explicit GRANTs in migrations).
	-- No DEFAULT PRIVILEGES — forces conscious decision when new tables land.
	-- For external partner integrations / future read-only API channels.
	-- ---------------------------------------------------------------
	CREATE ROLE exchange_rates_public
		LOGIN PASSWORD '${PUBLIC_PASSWORD}'
		NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT
		CONNECTION LIMIT 50;

	GRANT CONNECT ON DATABASE ${POSTGRES_DB} TO exchange_rates_public;
	ALTER ROLE exchange_rates_public SET search_path TO app, public;
EOSQL

echo "Init: created 4 roles — exchange_rates_{migration,app,readonly,public}."
