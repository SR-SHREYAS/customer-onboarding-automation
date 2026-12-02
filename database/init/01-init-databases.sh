#!/usr/bin/env bash

set -euo pipefail

psql \
    --username "$POSTGRES_USER" \
    --dbname postgres \
    --set=ON_ERROR_STOP=1 \
    --set=n8n_user="$N8N_DB_USER" \
    --set=n8n_password="$N8N_DB_PASSWORD" \
    --set=n8n_db="$N8N_DB_NAME" \
    --set=app_user="$APP_DB_USER" \
    --set=app_password="$APP_DB_PASSWORD" \
    --set=app_db="$APP_DB_NAME" <<'SQL'

CREATE ROLE :"n8n_user"
    WITH LOGIN PASSWORD :'n8n_password';

CREATE DATABASE :"n8n_db"
    OWNER :"n8n_user";

CREATE ROLE :"app_user"
    WITH LOGIN PASSWORD :'app_password';

CREATE DATABASE :"app_db"
    OWNER :"app_user";

REVOKE CONNECT ON DATABASE :"n8n_db" FROM PUBLIC;
REVOKE CONNECT ON DATABASE :"app_db" FROM PUBLIC;

GRANT CONNECT ON DATABASE :"n8n_db" TO :"n8n_user";
GRANT CONNECT ON DATABASE :"app_db" TO :"app_user";

SQL

echo "Database initialization completed successfully."
