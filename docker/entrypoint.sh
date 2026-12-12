#!/usr/bin/env bash
# Writes eqemu_config.json and login.json from the .env values, then runs the command.
# Every container renders its own copy at start, so editing .env + `docker compose up -d`
# is all it takes to change a setting.
set -euo pipefail

cd /opt/eqemu

if [[ "${EQ_SKIP_CONFIG:-0}" != "1" ]]; then
    export DB_HOST="${DB_HOST:-db}"
    export LOGIN_WORLD_ACCOUNT="${LOGIN_WORLD_ACCOUNT:-*}"
    export LOGIN_WORLD_PASSWORD="${LOGIN_WORLD_PASSWORD:-}"
    export AUTO_CREATE_ACCOUNTS="${AUTO_CREATE_ACCOUNTS:-true}"
    export ZONE_PORT_LOW="${ZONE_PORT_LOW:-7000}"
    export ZONE_PORT_HIGH="${ZONE_PORT_HIGH:-7049}"

    missing=()
    for v in EQ_PUBLIC_IP WORLD_KEY SERVER_LONGNAME SERVER_SHORTNAME DB_NAME DB_USER DB_PASSWORD; do
        [[ -n "${!v:-}" ]] || missing+=("$v")
    done
    if (( ${#missing[@]} )); then
        echo "[entrypoint] ERROR: these settings are empty in .env: ${missing[*]}" >&2
        exit 1
    fi
    if [[ "$EQ_PUBLIC_IP" == *X* ]]; then
        echo "[entrypoint] ERROR: EQ_PUBLIC_IP is still the placeholder; set it to the Mac's LAN IP in .env" >&2
        exit 1
    fi
    for v in WORLD_KEY DB_PASSWORD; do
        if [[ "${!v}" == CHANGE-ME* ]]; then
            echo "[entrypoint] ERROR: $v is still CHANGE-ME in .env; set a real value" >&2
            exit 1
        fi
    done
    # Values are pasted into JSON as-is: refuse the two characters that would break it.
    for v in WORLD_KEY SERVER_LONGNAME SERVER_SHORTNAME DB_NAME DB_USER DB_PASSWORD LOGIN_WORLD_ACCOUNT LOGIN_WORLD_PASSWORD; do
        if [[ "${!v}" == *'"'* || "${!v}" == *'\'* ]]; then
            echo "[entrypoint] ERROR: $v contains a double quote or a backslash; pick another value" >&2
            exit 1
        fi
    done

    vars='${DB_HOST} ${DB_NAME} ${DB_USER} ${DB_PASSWORD} ${EQ_PUBLIC_IP} ${WORLD_KEY}
          ${SERVER_LONGNAME} ${SERVER_SHORTNAME} ${LOGIN_WORLD_ACCOUNT} ${LOGIN_WORLD_PASSWORD}
          ${ZONE_PORT_LOW} ${ZONE_PORT_HIGH} ${AUTO_CREATE_ACCOUNTS}'
    envsubst "$vars" < /opt/eqemu-docker/templates/eqemu_config.json.tmpl > eqemu_config.json
    envsubst "$vars" < /opt/eqemu-docker/templates/login.json.tmpl       > login.json
    jq empty eqemu_config.json login.json
fi

exec "$@"
