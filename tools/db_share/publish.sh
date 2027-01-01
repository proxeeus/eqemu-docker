#!/usr/bin/env bash
# Publishes a shareable copy of the database to the eqemu_db repo, the one new installs of this
# stack download on their first start. Run it through ./eqctl:
#
#   ./eqctl publish-db             build the dump, check it, show what changes, ask, commit, push
#   ./eqctl publish-db --dry-run   build and check only; nothing is pushed
#   ./eqctl publish-db --yes       don't ask before pushing
#
# The dump has the structure of EVERY table, view and function. Rows are copied only for
# the tables tools/db_share/tables.conf marks "keep" (game content). Tables marked "strip"
# (accounts, characters, bots, guilds, logs, runtime state) are created empty.
#
# Before anything is pushed, the dump is imported into a scratch database next to yours
# (eqemu_share_check, dropped afterwards) and checked: every table is there, every stripped
# table is empty, and none of your IP addresses, password hashes or .env secrets appear.
#
# Works with macOS's built-in bash 3.2.
set -euo pipefail
cd "$(dirname "$0")/../.."

CONF=tools/db_share/tables.conf
CHECK_DB=eqemu_share_check
OUT_DIR=backups/shareable
CLONE=eqemu_db

die()  { echo "publish-db: $*" >&2; exit 1; }
step() { echo; echo "== $*"; }
envval() { local v; v="$(grep "^$1=" .env | tail -1 | cut -d= -f2- || true)"; echo "${v:-$2}"; }

dry_run=0; assume_yes=0
for a in "$@"; do
    case "$a" in
        --dry-run) dry_run=1 ;;
        --yes|-y)  assume_yes=1 ;;
        *) die "unknown option $a (use --dry-run or --yes)" ;;
    esac
done

[ -f .env ] || die ".env not found"
if [ "$dry_run" = 0 ] && [ "$assume_yes" = 0 ] && [ ! -t 0 ]; then
    die "no terminal to ask before pushing: use --yes (or --dry-run)"
fi
[ -f "$CONF" ] || die "$CONF not found"
DB="$(envval DB_NAME proxeeus_db)"
REPO="$(envval DB_SHARE_REPO https://github.com/proxeeus/eqemu_db.git)"
REF="$(envval DB_SHARE_REF master)"
[ -n "$REPO" ] || die "DB_SHARE_REPO is empty in .env"
docker compose exec -T db true </dev/null 2>/dev/null || die "the db service isn't running (docker compose up -d db)"

# SQL on stdin -> tab-separated rows. $1: database (default: yours).
sql() { docker compose exec -T db sh -c 'exec mariadb -uroot -p"$MARIADB_ROOT_PASSWORD" -N -B "$1"' sh "${1:-$DB}"; }

work="$(mktemp -d)"
cleanup() {
    rm -rf "$work"
    echo "DROP DATABASE IF EXISTS \`$CHECK_DB\`;" | sql mysql >/dev/null 2>&1 || true
}
trap cleanup EXIT

# --- 1. Sort every table into keep / strip ----------------------------------------------------
step "Sorting the tables of ${DB} with ${CONF}"
echo "SELECT table_name, table_type FROM information_schema.tables WHERE table_schema=DATABASE() ORDER BY table_name;" \
    | sql > "$work/tables.tsv"
[ -s "$work/tables.tsv" ] || die "${DB} has no tables"

# The rules, in order, as "action pattern" lines.
grep -Ev '^[[:space:]]*(#|$)' "$CONF" | awk '{print $1, $2}' > "$work/rules"
if awk '$1!="keep" && $1!="strip"' "$work/rules" | grep -q .; then
    die "$CONF: every rule must start with keep or strip: $(awk '$1!="keep" && $1!="strip"' "$work/rules" | head -1)"
fi

: > "$work/keep"; : > "$work/strip"; : > "$work/views"; : > "$work/unknown"
set -f   # the patterns are globs for case, not for file names
while IFS="$(printf '\t')" read -r t type; do
    if [ "$type" = "VIEW" ]; then echo "$t" >> "$work/views"; continue; fi
    action=""
    while read -r act pat; do
        case "$t" in $pat) action="$act"; break ;; esac
    done < "$work/rules"
    if [ -z "$action" ]; then echo "$t" >> "$work/unknown"; else echo "$t" >> "$work/$action"; fi
done < "$work/tables.tsv"
set +f

if [ -s "$work/unknown" ]; then
    echo "These tables match no rule in ${CONF}:" >&2
    sed 's/^/    /' "$work/unknown" >&2
    die "add a keep or strip rule for each of them, then run it again"
fi
n_keep=$(wc -l < "$work/keep" | tr -d ' ')
n_strip=$(wc -l < "$work/strip" | tr -d ' ')
n_views=$(wc -l < "$work/views" | tr -d ' ')
echo "keep rows: ${n_keep} tables   structure only: ${n_strip} tables   views: ${n_views}"
[ "$n_keep" -gt 0 ] && [ "$n_strip" -gt 0 ] || die "nothing to keep or nothing to strip: check ${CONF}"

# --- 2. Dump ----------------------------------------------------------------------------------
step "Dumping"
mkdir -p "$OUT_DIR"
stamp="$(date +%Y-%m-%d_%H%M%S)"
name="${DB}-shareable-${stamp}.sql"
out="$OUT_DIR/$name"

dump() {
    docker compose exec -T db sh -c \
        'exec mariadb-dump -uroot -p"$MARIADB_ROOT_PASSWORD" --single-transaction --add-drop-table --max-allowed-packet=1G "$@"' \
        sh "$@" </dev/null
}

# Definers name an account of this server; the importer becomes the owner instead.
strip_definers() { sed -E '/^(\/\*!500(13|17|20) |CREATE )/s/DEFINER=`[^`]*`@`[^`]*` ?//'; }

{
    cat <<EOF
-- Shareable copy of ${DB}, made by ./eqctl publish-db on $(date '+%Y-%m-%d %H:%M %Z').
-- Every table is here. Rows were left out of ${n_strip} tables (accounts, characters, bots,
-- guilds, logs, runtime state); see TABLES.md in the eqemu_db repo for the list.

EOF
    # Structure-only tables first, so the views and functions in the second part find every table.
    # Their AUTO_INCREMENT counters are dropped: they would only tell how many rows there were.
    # shellcheck disable=SC2046
    dump --no-data --skip-triggers "$DB" $(cat "$work/strip") \
        | sed -E '/^\) ENGINE=/s/ AUTO_INCREMENT=[0-9]+//' | strip_definers
    # shellcheck disable=SC2046
    dump --routines "$DB" $(cat "$work/keep") $(cat "$work/views") | strip_definers
} > "$out"

tail -1 "$out" | grep -q '^-- Dump completed' || die "the dump didn't finish: ${out}"
echo "${out} ($(du -h "$out" | cut -f1))"

# --- 3. Check it ------------------------------------------------------------------------------
step "Checking the dump in a scratch database (${CHECK_DB})"
problems=0
problem() { echo "  PROBLEM: $*"; problems=$((problems + 1)); }

# 3a. Your secrets must not appear anywhere in it.
{
    # IP addresses players logged in from, e-mails and password hashes. One query at a time,
    # so a column a later schema renames only skips its own query.
    while read -r q; do echo "$q" | sql 2>/dev/null || true; done <<'SQL'
SELECT DISTINCT CONCAT("'", ip, "'") FROM account_ip WHERE ip NOT LIKE '127.%'
SELECT DISTINCT CONCAT("'", minilogin_ip, "'") FROM account WHERE minilogin_ip NOT LIKE '127.%' AND minilogin_ip <> ''
SELECT DISTINCT CONCAT("'", password, "'") FROM account WHERE LENGTH(password) >= 16
SELECT DISTINCT CONCAT("'", last_ip_address, "'") FROM login_accounts WHERE last_ip_address NOT LIKE '127.%' AND last_ip_address <> ''
SELECT DISTINCT CONCAT("'", account_password, "'") FROM login_accounts WHERE LENGTH(account_password) >= 16
SELECT DISTINCT CONCAT("'", account_email, "'") FROM login_accounts WHERE account_email LIKE '%@%'
SELECT DISTINCT CONCAT("'", password, "'") FROM peq_admin WHERE LENGTH(password) >= 16
SQL
    # Values from .env.
    for k in WORLD_KEY DB_PASSWORD DB_ROOT_PASSWORD PLAYTEST_PASSWORD VISUALEQ_PASSWORD GITHUB_TOKEN LOGIN_WORLD_PASSWORD; do
        v="$(envval "$k" "")"
        case "$v" in ""|CHANGE-ME*) ;; *) [ ${#v} -ge 6 ] && echo "$v" ;; esac
    done
    v="$(envval EQ_PUBLIC_IP "")"; case "$v" in ""|*XX*) ;; *) echo "'$v'" ;; esac
} | grep -v '^$' | sort -u > "$work/secrets" || true
if [ -s "$work/secrets" ]; then
    hits=$(grep -F -c -f "$work/secrets" "$out" || true)
    if [ "$hits" -gt 0 ]; then
        problem "${hits} lines contain one of your IP addresses, e-mails, password hashes or .env secrets."
        echo "           See which tables with: grep -nF -f <your values> ${out} | cut -c1-80"
    else
        echo "  ok: none of your $(wc -l < "$work/secrets" | tr -d ' ') IP addresses, e-mails, password hashes and .env secrets appear"
    fi
fi

# 3b. Import it.
echo "DROP DATABASE IF EXISTS \`$CHECK_DB\`; CREATE DATABASE \`$CHECK_DB\`;" | sql mysql
echo "  importing (a minute or two)..."
docker compose exec -T db sh -c \
    'exec mariadb -uroot -p"$MARIADB_ROOT_PASSWORD" --max-allowed-packet=1G "$1"' sh "$CHECK_DB" < "$out" \
    || die "the dump doesn't import cleanly: ${out}"

# 3c. Every table and view is there.
echo "SELECT table_name FROM information_schema.tables WHERE table_schema=DATABASE() ORDER BY table_name;" \
    | sql "$CHECK_DB" > "$work/imported"
cut -f1 "$work/tables.tsv" > "$work/expected"
missing="$(comm -23 "$work/expected" "$work/imported" | tr '\n' ' ')"
if [ -n "$missing" ]; then problem "missing after import: ${missing}"
else echo "  ok: all $(wc -l < "$work/expected" | tr -d ' ') tables and views are there"; fi
for t in db_version account character_data login_accounts; do   # what db-init.sh checks
    grep -qx "$t" "$work/imported" || problem "table ${t} is missing (db-init.sh requires it)"
done

# 3d. Stripped tables are empty; kept tables have their rows.
count_sql() { sed 's/.*/SELECT "&", COUNT(*) FROM `&`;/' "$1"; }
count_sql "$work/strip" | sql "$CHECK_DB" | awk -F'\t' '$2 != 0' > "$work/strip_rows"
if [ -s "$work/strip_rows" ]; then problem "stripped tables that have rows: $(tr '\t\n' '= ' < "$work/strip_rows")"
else echo "  ok: the ${n_strip} stripped tables are empty"; fi

count_sql "$work/keep" | sql "$CHECK_DB" | sort > "$work/keep_rows_dump"
count_sql "$work/keep" | sql | sort > "$work/keep_rows_live"
kept_rows=$(awk -F'\t' '{s+=$2} END{print s+0}' "$work/keep_rows_dump")
if ! diff -q "$work/keep_rows_live" "$work/keep_rows_dump" >/dev/null; then
    # The game is running, so a few runtime tables can move between the dump and this count.
    echo "  note: row counts that changed since the dump (the game is running):"
    join -t "$(printf '\t')" "$work/keep_rows_live" "$work/keep_rows_dump" \
        | awk -F'\t' '$2 != $3 {printf "        %s: %s now, %s in the dump\n", $1, $2, $3}'
fi
echo "  ok: ${kept_rows} rows in the ${n_keep} kept tables"

echo "SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema=DATABASE();" | sql > "$work/r_live"
echo "SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema=DATABASE();" | sql "$CHECK_DB" > "$work/r_dump"
if diff -q "$work/r_live" "$work/r_dump" >/dev/null; then echo "  ok: $(cat "$work/r_dump") functions/procedures"
else problem "functions/procedures: $(cat "$work/r_live") in ${DB}, $(cat "$work/r_dump") in the dump"; fi

[ "$problems" -eq 0 ] || die "${problems} problem(s): nothing was published. The dump is in ${out}"

if [ "$dry_run" = 1 ]; then
    step "Dry run: nothing published. The dump is in ${out}"
    exit 0
fi

# --- 4. Put it in the eqemu_db clone ----------------------------------------------------------
step "Updating ./${CLONE} (${REPO}, ${REF})"
if [ ! -d "$CLONE/.git" ]; then
    [ ! -e "$CLONE" ] || die "./${CLONE} exists but isn't a git clone"
    git clone --quiet --branch "$REF" "$REPO" "$CLONE"
else
    [ -z "$(git -C "$CLONE" status --porcelain)" ] || die "./${CLONE} has uncommitted changes; commit or discard them first"
    git -C "$CLONE" fetch --quiet origin "$REF"
    git -C "$CLONE" checkout --quiet "$REF"
    git -C "$CLONE" merge --quiet --ff-only "origin/$REF" \
        || die "./${CLONE} has commits that aren't on GitHub; push or drop them first"
fi

rm -f "$CLONE/master.zip"
( cd "$OUT_DIR" && zip -q -9 -X "../../$CLONE/master.zip" "$name" )
zip_mb=$(( $(wc -c < "$CLONE/master.zip") / 1048576 ))
[ "$zip_mb" -lt 95 ] || die "master.zip is ${zip_mb} MB; GitHub refuses files over 100 MB"

# From the running world, or from the image when the game is stopped.
server_commit="$(docker compose exec -T world cat /opt/eqemu/SERVER_COMMIT </dev/null 2>/dev/null \
    || docker run --rm --network none --entrypoint cat eqemu-trilogy:latest /opt/eqemu/SERVER_COMMIT 2>/dev/null \
    || echo unknown)"
db_version="$(echo "SELECT CONCAT_WS(' / ', version, bots_version) FROM db_version LIMIT 1;" | sql 2>/dev/null || echo unknown)"

# TABLES.md: what's in it. Its diff between two publishes shows what changed.
{
    echo "# Tables in master.zip"
    echo
    echo "Made by \`./eqctl publish-db\` (eqemu-docker) on $(date '+%Y-%m-%d %H:%M %Z')."
    echo
    echo "| Table | Rows | |"
    echo "|---|---:|---|"
    {
        awk -F'\t' '{print $1 "\t" $2 "\t"}' "$work/keep_rows_dump"
        awk '{print $0 "\t0\tstructure only"}' "$work/strip"
        awk '{print $0 "\t\tview"}' "$work/views"
    } | sort | awk -F'\t' '{printf "| %s | %s | %s |\n", $1, $2, $3}'
} > "$CLONE/TABLES.md"

cat > "$CLONE/README.md" <<EOF
# EQEmulator database with Trilogy support

The database of [proxeeus/Server](https://github.com/proxeeus/Server), the EQEmu fork with
Trilogy client support, ready to import: every table, view and function of the server, with the
game content (items, NPCs, spawns, loot, spells, factions, quests' data, rules, the bot and
playerbot systems) and no player data.

The tables that hold accounts, logins, characters, bots, guilds, logs and runtime state are
there but empty, so the server starts on a clean world. [TABLES.md](TABLES.md) lists every table
with its row count.

## What you need

- An EverQuest Trilogy client, your own copy: the 2001 client (\`eqgame.exe\` built 21 August
  2001), which this server is made for. No game files are in this repo. Play it on Windows, or as
  a native Apple silicon app with
  [everquest-trilogy-mac](https://github.com/proxeeus/everquest-trilogy-mac).
- The server: [proxeeus/Server](https://github.com/proxeeus/Server). The easiest way to run it is
  [eqemu-docker](https://github.com/proxeeus/eqemu-docker), which also brings the quests, plugins,
  lua_modules, maps and web tools; its README lists every repo of the stack.

## Use

With [eqemu-docker](https://github.com/proxeeus/eqemu-docker), nothing to do: on its first start,
when \`import/\` has no dump, it downloads this one.

By hand: \`master.zip\` holds a single \`.sql\` file. Import it into an empty database:

\`\`\`sh
unzip -p master.zip '*.sql' | mariadb -u root -p your_database
\`\`\`

Accounts are created on first login. To make yours a GM afterwards:
\`UPDATE account SET status = 255 WHERE name = 'yourname';\`

## This version

- Published: $(date '+%Y-%m-%d')
- Server build: ${server_commit}
- db_version: ${db_version}
- ${n_keep} tables with rows (${kept_rows} rows), ${n_strip} structure only, ${n_views} views
EOF

git -C "$CLONE" add -A
echo
git -C "$CLONE" status --short
echo "master.zip: ${zip_mb} MB"
git -C "$CLONE" --no-pager diff --cached --stat -- TABLES.md | tail -1 || true

# --- 5. Push ----------------------------------------------------------------------------------
if [ "$assume_yes" != 1 ]; then
    echo
    printf 'Push this to %s (%s)? Anyone can download it there. [y/N] ' "$REPO" "$REF"
    read -r answer || answer=""
    case "$answer" in y|Y|yes|YES) ;; *)
        git -C "$CLONE" reset --quiet --hard HEAD
        echo "Not pushed. ./${CLONE} is back as it was; the dump stays in ${out}."
        exit 0 ;;
    esac
fi
git -C "$CLONE" commit --quiet -m "database update $(date +%Y-%m-%d)"
git -C "$CLONE" push --quiet origin "HEAD:$REF"
echo "Published: ${REPO%.git}/commit/$(git -C "$CLONE" rev-parse --short HEAD)"
