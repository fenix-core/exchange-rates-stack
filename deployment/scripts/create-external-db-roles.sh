#!/usr/bin/env bash
# create-external-db-roles.sh — prepare an EXTERNAL Postgres (database-stack) for exchange-rates-api.
#
# The embedded `postgres` service does this on first init (postgres/01-create-roles.sh).
# An external cluster needs it once, by hand: this script creates the database and the
# four project roles with the passwords from ./secrets, and transfers DB ownership to the
# migration role. Idempotent: re-running only re-syncs the passwords (use it after rotating).
#
# Usage (from deployment/, after ./generate-env.sh and the secrets exist):
#   ./scripts/create-external-db-roles.sh [container] [admin_user]
# Defaults: container=database-stack_postgres-db, admin_user=postgres
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTAINER="${1:-database-stack_postgres-db}"
ADMIN_USER="${2:-postgres}"
SECRETS_DIR="$HERE/secrets"

env_value() {
  grep -E "^$1=" "$HERE/.env" | tail -n 1 | cut -d= -f2- | sed -e 's/[[:space:]]*#.*$//' -e 's/^"//' -e 's/"$//'
}

read_secret() {
  local file="$SECRETS_DIR/$1.txt"
  [[ -s "$file" ]] || { echo "missing secret: $file (run ./generate_random_secrets.sh)" >&2; exit 1; }
  local value
  value="$(tr -d '\r\n' < "$file")"
  [[ "$value" != changeme* ]] || { echo "placeholder secret: $file (run ./generate_random_secrets.sh)" >&2; exit 1; }
  # psql \set literal: escape backslashes and single quotes.
  value="${value//\\/\\\\}"
  printf '%s' "${value//\'/\\\'}"
}

[[ -f "$HERE/.env" ]] || { echo "missing $HERE/.env (run ./generate-env.sh)" >&2; exit 1; }
DB_NAME="$(env_value REST_API_DB_NAME)"
[[ -n "$DB_NAME" ]] || { echo "REST_API_DB_NAME is empty in .env" >&2; exit 1; }
docker inspect "$CONTAINER" > /dev/null 2>&1 || { echo "container not found: $CONTAINER" >&2; exit 1; }

echo "Preparing database '$DB_NAME' and roles in $CONTAINER (admin: $ADMIN_USER)…"

# Passwords travel through stdin (\set), never through argv / the process list.
docker exec -i "$CONTAINER" psql -v ON_ERROR_STOP=1 --quiet -U "$ADMIN_USER" -d postgres <<EOSQL
\set db_name '$DB_NAME'
\set migration_pw '$(read_secret postgres_migration_password)'
\set app_pw '$(read_secret postgres_app_password)'
\set readonly_pw '$(read_secret postgres_readonly_password)'
\set public_pw '$(read_secret postgres_public_password)'

-- Roles: create when missing, always (re)set the password.
SELECT format('CREATE ROLE %I LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT', role_name)
FROM (VALUES ('exchange_rates_migration'), ('exchange_rates_app'), ('exchange_rates_readonly'), ('exchange_rates_public')) AS roles(role_name)
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = role_name) \gexec

SELECT format('ALTER ROLE %I PASSWORD %L', 'exchange_rates_migration', :'migration_pw') \gexec
SELECT format('ALTER ROLE %I PASSWORD %L CONNECTION LIMIT 50', 'exchange_rates_app', :'app_pw') \gexec
SELECT format('ALTER ROLE %I PASSWORD %L CONNECTION LIMIT 20', 'exchange_rates_readonly', :'readonly_pw') \gexec
SELECT format('ALTER ROLE %I PASSWORD %L CONNECTION LIMIT 50', 'exchange_rates_public', :'public_pw') \gexec

-- Database owned by the migration role (DDL), created when missing.
SELECT format('CREATE DATABASE %I OWNER exchange_rates_migration', :'db_name')
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = :'db_name') \gexec
SELECT format('ALTER DATABASE %I OWNER TO exchange_rates_migration', :'db_name') \gexec

SELECT format('GRANT CONNECT, CREATE, TEMPORARY ON DATABASE %I TO exchange_rates_migration', :'db_name') \gexec
SELECT format('GRANT CONNECT ON DATABASE %I TO %I', :'db_name', role_name)
FROM (VALUES ('exchange_rates_app'), ('exchange_rates_readonly'), ('exchange_rates_public')) AS roles(role_name) \gexec

-- Same search_path as the embedded init: migrations and queries work without the app. prefix.
SELECT format('ALTER ROLE %I IN DATABASE %I SET search_path TO app, public', role_name, :'db_name')
FROM (VALUES ('exchange_rates_migration'), ('exchange_rates_app'), ('exchange_rates_readonly'), ('exchange_rates_public')) AS roles(role_name) \gexec
EOSQL

echo "Done: database '$DB_NAME' + roles exchange_rates_{migration,app,readonly,public}."
