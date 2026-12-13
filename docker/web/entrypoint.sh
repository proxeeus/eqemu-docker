#!/usr/bin/env bash
# Renders /etc/eqemu/eqemu_config.json (read by the playtest panel) from .env with the same
# template the game servers use, then starts Apache.
set -euo pipefail

export DB_HOST="${DB_HOST:-db}"
export LOGIN_WORLD_ACCOUNT="${LOGIN_WORLD_ACCOUNT:-*}"
export LOGIN_WORLD_PASSWORD="${LOGIN_WORLD_PASSWORD:-}"
export AUTO_CREATE_ACCOUNTS="${AUTO_CREATE_ACCOUNTS:-true}"
export ZONE_PORT_LOW="${ZONE_PORT_LOW:-7000}"
export ZONE_PORT_HIGH="${ZONE_PORT_HIGH:-7049}"

vars='${DB_HOST} ${DB_NAME} ${DB_USER} ${DB_PASSWORD} ${EQ_PUBLIC_IP} ${WORLD_KEY}
      ${SERVER_LONGNAME} ${SERVER_SHORTNAME} ${LOGIN_WORLD_ACCOUNT} ${LOGIN_WORLD_PASSWORD}
      ${ZONE_PORT_LOW} ${ZONE_PORT_HIGH} ${AUTO_CREATE_ACCOUNTS}'
mkdir -p /etc/eqemu
envsubst "$vars" < /opt/eqemu-docker/eqemu_config.json.tmpl > /etc/eqemu/eqemu_config.json
chown root:www-data /etc/eqemu/eqemu_config.json
chmod 0640 /etc/eqemu/eqemu_config.json

exec "$@"
