#!/usr/bin/env bash
# Rebuilds the whole project from scratch. Run from the repository root:
#   createdb olist_analysis            # once
#   bash scripts/run_all.sh [dbname]
set -euo pipefail
DB="${1:-olist_analysis}"
psql -d "$DB" -v ON_ERROR_STOP=1 -q -f sql/schema.sql
psql -d "$DB" -v ON_ERROR_STOP=1 -f sql/data_import.sql
psql -d "$DB" -v ON_ERROR_STOP=1 -f sql/data_cleaning.sql | tee results/data_cleaning_log.txt
PGDATABASE="$DB" python3 scripts/run_queries.py
