#!/usr/bin/env bash
# First-run database restore.
#
# Imports the newest dump found in ./import (*.sql, *.sql.gz or *.zip) into DB_NAME. When ./import
# has none, it downloads and imports the starter database from DB_SHARE_REPO instead
# (proxeeus/eqemu_db: the game content, no accounts, characters or bots).
# It does this ONLY when DB_NAME has no tables yet, and never drops or overwrites anything:
#   - a database that already has tables is left alone (this run just reports it);
#   - an import that was interrupted is reported, and nothing is retried automatically.
# Bookkeeping lives in a separate schema (eqemu_docker) so your game database is untouched.
set -euo pipefail

: "${DB_HOST:=db}"
: "${DB_NAME:?DB_NAME must be set in .env}"
: "${DB_ROOT_PASSWORD:?DB_ROOT_PASSWORD must be set in .env}"
export MYSQL_PWD="$DB_ROOT_PASSWORD"

sql() { mariadb --protocol=tcp -h "$DB_HOST" -u root -N -B "$@"; }

echo "[db-init] waiting for MariaDB at ${DB_HOST}..."
for _ in $(seq 1 60); do
    sql -e "SELECT 1" >/dev/null 2>&1 && break
    sleep 2
done
sql -e "SELECT 1" >/dev/null

sql -e "CREATE DATABASE IF NOT EXISTS eqemu_docker;
        CREATE TABLE IF NOT EXISTS eqemu_docker.import_log (
            id          INT AUTO_INCREMENT PRIMARY KEY,
            db_name     VARCHAR(64)  NOT NULL,
            file        VARCHAR(255) NOT NULL,
            started_at  DATETIME     NOT NULL,
            finished_at DATETIME     NULL
        );"

finished=$(sql -e "SELECT COUNT(*) FROM eqemu_docker.import_log WHERE db_name='${DB_NAME}' AND finished_at IS NOT NULL")
if (( finished > 0 )); then
    echo "[db-init] ${DB_NAME} was imported earlier ($(sql -e "SELECT CONCAT(file,' at ',finished_at) FROM eqemu_docker.import_log WHERE db_name='${DB_NAME}' AND finished_at IS NOT NULL ORDER BY id DESC LIMIT 1")). Nothing to do."
    exit 0
fi

unfinished=$(sql -e "SELECT COUNT(*) FROM eqemu_docker.import_log WHERE db_name='${DB_NAME}' AND finished_at IS NULL")
tables=$(sql -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='${DB_NAME}'")

if (( unfinished > 0 )); then
    cat >&2 <<EOF
[db-init] ERROR: an earlier import into ${DB_NAME} did not finish (${tables} tables exist).
[db-init] Nothing was changed. To start over with an empty database, run on the Mac:
[db-init]     docker compose down
[db-init]     docker volume rm eqemu_eq-db
[db-init]     docker compose up -d
EOF
    exit 1
fi

if (( tables > 0 )); then
    echo "[db-init] ${DB_NAME} already has ${tables} tables and wasn't imported by this tool: leaving it as it is."
    exit 0
fi

dump=$(ls -1t /import/*.sql /import/*.sql.gz /import/*.zip 2>/dev/null | head -n 1 || true)
source_name=""
share_repo="${DB_SHARE_REPO-https://github.com/proxeeus/eqemu_db.git}"
if [[ -z "$dump" && -n "$share_repo" ]]; then
    # No dump of your own: download the shareable one (game content, no player data).
    share_ref="${DB_SHARE_REF:-master}"
    echo "[db-init] no dump in import/: downloading the starter database from ${share_repo} (${share_ref})..."
    rm -rf /tmp/eqemu_db
    if GIT_TERMINAL_PROMPT=0 git clone --quiet --depth 1 --branch "$share_ref" "$share_repo" /tmp/eqemu_db; then
        dump=$(ls -1t /tmp/eqemu_db/*.sql /tmp/eqemu_db/*.sql.gz /tmp/eqemu_db/*.zip 2>/dev/null | head -n 1 || true)
        source_name="$(basename "$share_repo" .git)@$(git -C /tmp/eqemu_db rev-parse --short HEAD):$(basename "${dump:-none}")"
    else
        echo "[db-init] the download failed." >&2
    fi
fi
if [[ -z "$dump" ]]; then
    cat >&2 <<EOF
[db-init] ERROR: ${DB_NAME} is empty and there is no dump to import.
[db-init] Put your dump (.sql, .sql.gz or .zip) in the import/ folder next to docker-compose.yml,
[db-init] then run: docker compose up -d
EOF
    exit 1
fi
source_name="${source_name:-$(basename "$dump")}"

echo "[db-init] importing ${source_name} into ${DB_NAME} ($(du -h "$dump" | cut -f1)). This takes a few minutes."
sql -e "CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\`;
        INSERT INTO eqemu_docker.import_log (db_name, file, started_at) VALUES ('${DB_NAME}', '${source_name}', NOW());"

case "$dump" in
    *.sql.gz) reader=(gzip -dc "$dump") ;;
    *.zip)    reader=(unzip -p "$dump" '*.sql') ;;
    *)        reader=(cat "$dump") ;;
esac

# pv prints the amount imported so far every 15 s (visible in `docker compose logs -f db-init`).
"${reader[@]}" | pv -f -i 15 -b -t \
    | mariadb --protocol=tcp -h "$DB_HOST" -u root --max-allowed-packet=1G "$DB_NAME"

for t in db_version account character_data login_accounts; do
    n=$(sql -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='${DB_NAME}' AND table_name='${t}'")
    if (( n == 0 )); then
        echo "[db-init] ERROR: the import finished but table '${t}' is missing. Is this the full dump of ${DB_NAME}?" >&2
        exit 1
    fi
done

sql -e "UPDATE eqemu_docker.import_log SET finished_at=NOW() WHERE db_name='${DB_NAME}' AND finished_at IS NULL;"
tables=$(sql -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='${DB_NAME}'")
chars=$(sql -e "SELECT COUNT(*) FROM \`${DB_NAME}\`.character_data")
echo "[db-init] done: ${tables} tables, ${chars} characters."
if (( chars == 0 )); then
    echo "[db-init] No accounts yet: logging in with a new name creates one (AUTO_CREATE_ACCOUNTS)."
fi
