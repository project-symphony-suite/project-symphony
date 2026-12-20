#!/bin/sh
set -eu

# A shared local role simplifies bootstrap; production uses isolated roles.
for database in identity booking payment; do
  if ! psql --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" --tuples-only --no-align \
    --command="SELECT 1 FROM pg_database WHERE datname = '$database'" | grep -q 1; then
    createdb --username "$POSTGRES_USER" --owner "$POSTGRES_USER" "$database"
  fi
done
