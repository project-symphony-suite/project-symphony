#!/bin/sh
set -eu

create_service_role_and_database() {
  service="$1"
  password="$2"

  if ! psql --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" --tuples-only --no-align \
    --command="SELECT 1 FROM pg_roles WHERE rolname = '$service'" | grep -q 1; then
    printf "SELECT format('CREATE ROLE %%I LOGIN PASSWORD %%L', :'role_name', :'role_password')\nWHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'role_name')\n\\gexec\n" |
      psql --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
        --set=role_name="$service" --set=role_password="$password"
  fi

  if ! psql --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" --tuples-only --no-align \
    --command="SELECT 1 FROM pg_database WHERE datname = '$service'" | grep -q 1; then
    createdb --username "$POSTGRES_USER" --owner "$service" "$service"
  fi
}

create_service_role_and_database identity "$IDENTITY_DB_PASSWORD"
create_service_role_and_database booking "$BOOKING_DB_PASSWORD"
create_service_role_and_database payment "$PAYMENT_DB_PASSWORD"
create_service_role_and_database notification "${NOTIFICATION_DB_PASSWORD:-notification_local_only}"
