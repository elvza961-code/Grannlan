#!/usr/bin/env bash
# Runs migrations, seed and pgTAP tests against a throwaway database on a
# local Postgres (needs psql, pg_prove and the pgtap + btree_gist extensions).
# CI uses `supabase test db` instead.
set -euo pipefail
cd "$(dirname "$0")/.."
DB=${TEST_DB:-grannlan_test}
PSQL="psql -X -q -v ON_ERROR_STOP=1"
dropdb --if-exists "$DB" && createdb "$DB"
$PSQL -d "$DB" -f scripts/local-supabase-stub.sql
for f in migrations/*.sql; do $PSQL -d "$DB" -f "$f"; done
$PSQL -d "$DB" -c 'create extension if not exists pgtap with schema extensions;'
[ "${SKIP_SEED:-}" = 1 ] || $PSQL -d "$DB" -f seed.sql
PGOPTIONS='--search_path=public,extensions' pg_prove -d "$DB" --ext .sql -r tests/
