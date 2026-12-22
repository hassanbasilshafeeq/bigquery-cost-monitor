#!/usr/bin/env bash
# Runs one of the SQL files, after showing how much data it will scan.
# Usage: bash scripts/run.sh sql/02_most_expensive_queries.sql [--yes]
set -euo pipefail

file="${1:?usage: run.sh <file.sql> [--yes]}"
[[ -f "$file" ]] || { echo "File not found: $file" >&2; exit 1; }
: "${PROJECT_ID:?set PROJECT_ID}"
: "${REGION:?set REGION, for example us or asia-southeast1}"

sql="$(cat "$file")"
if [[ "$sql" == *'${BILLING_TABLE}'* ]]; then
  : "${BILLING_TABLE:?set BILLING_TABLE to your billing export table}"
  sql="${sql//'${BILLING_TABLE}'/$BILLING_TABLE}"
fi
sql="${sql//'${PROJECT_ID}'/$PROJECT_ID}"
sql="${sql//'${REGION}'/$REGION}"

# Job history lives in one region. The billing export can live in another,
# so let bq work out the location for that one.
location=""
[[ "$sql" == *INFORMATION_SCHEMA* ]] && location="--location=$REGION"

# The SQL goes in on stdin, because bq would read a leading "--" comment as a flag.
run_bq() {
  printf '%s\n' "$sql" | bq ${location:+"$location"} --project_id="$PROJECT_ID" query --use_legacy_sql=false "$@"
}

echo "Dry run:"
run_bq --dry_run

if [[ "${2:-}" != "--yes" ]]; then
  read -r -p "Run it? [y/N] " answer
  [[ "$answer" == [yY] ]] || exit 0
fi

run_bq --max_rows=100
