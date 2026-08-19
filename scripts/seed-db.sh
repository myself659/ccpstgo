#!/usr/bin/env bash
# Seeds the database at $DATABASE_URL.
set -euo pipefail

cd "$(dirname "$0")/.."

# Pull DATABASE_URL from .env if it isn't already exported.
if [ -z "${DATABASE_URL:-}" ] && [ -f .env ]; then
  set -a; . ./.env; set +a
fi
: "${DATABASE_URL:?DATABASE_URL is not set (export it, or put it in .env)}"

echo "==> Seeding database"
# Replace with your real seed command, e.g.:
#   psql "$DATABASE_URL" -f db/seed.sql
#   go run ./cmd/seed
echo "(placeholder — wire up your actual seed command here)"
