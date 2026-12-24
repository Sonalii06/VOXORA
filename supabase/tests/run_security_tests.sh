#!/usr/bin/env bash
# Runs the migrations and security tests against a throwaway local PostgreSQL.
set -euo pipefail
cd "$(dirname "$0")/.."
db="voxora_test_$$"
createdb "$db"
trap 'dropdb --force "$db"' EXIT
psql -qX -v ON_ERROR_STOP=1 -d "$db" -f tests/shim.sql
for migration in migrations/*.sql; do psql -qX -v ON_ERROR_STOP=1 -d "$db" -f "$migration"; done
psql -qX -d "$db" -o /dev/null -f tests/security_test.sql
echo "Security tests passed"
