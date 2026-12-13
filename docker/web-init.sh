#!/usr/bin/env bash
# Clones or safely updates the web tools under ./web on the Mac, then writes each tool's
# config file IF IT IS MISSING. An existing config is never touched, so your own edits stay.
#
# The generated configs read the database settings from the web container's environment
# (getenv), so changing a password in .env needs no edit in them. The only values written
# into them are random session secrets, and those files are gitignored by each tool's repo.
set -uo pipefail

SYNC_AUTO_PULL="${WEB_AUTO_PULL:-${CONTENT_AUTO_PULL:-true}}"
# shellcheck source=git-sync.sh
source /opt/eqemu-docker/git-sync.sh

TPL=/opt/eqemu-docker/web

sync_repo botroster            "${BOTROSTER_REPO:-https://github.com/proxeeus/botroster.git}"                       "${BOTROSTER_REF:-main}"   /web/botroster
sync_repo charbrowser          "${CHARBROWSER_REPO:-https://github.com/proxeeus/charbrowser.git}"                   "${CHARBROWSER_REF:-master}" /web/charbrowser
sync_repo EQEmuAllakhazamClone "${ALLACLONE_REPO:-https://github.com/proxeeus/EQEmuAllakhazamClone.git}"            "${ALLACLONE_REF:-master}" /web/EQEmuAllakhazamClone
sync_repo peqphpeditor         "${PEQPHPEDITOR_REPO:-https://github.com/proxeeus/peqphpeditor.git}"                 "${PEQPHPEDITOR_REF:-master}" /web/peqphpeditor
sync_repo playtest             "${PLAYTEST_REPO:-https://github.com/proxeeus/playtest.git}"                         "${PLAYTEST_REF:-main}"    /web/playtest

secret() { head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n'; }

# write_config <tool> <target> <command producing the file on stdout>
write_config() {
    local tool="$1" target="$2"; shift 2
    if [[ ! -d "/web/${tool}/.git" ]]; then
        return   # not cloned (an error was already reported above)
    fi
    if [[ -e "$target" ]]; then
        echo "[web] ${tool}: ${target#/web/} exists, leaving it as it is."
        return
    fi
    if "$@" > "${target}.tmp"; then
        mv "${target}.tmp" "$target"
        echo "[web] ${tool}: wrote ${target#/web/}."
    else
        rm -f "${target}.tmp"
        echo "[web] ${tool}: ERROR: could not write ${target#/web/}." >&2
        sync_status=1
    fi
}

with_secret() { sed "s/__SESSION_SECRET__/$(secret)/" "$1"; }

# charbrowser: its own template, with the settings of the XAMPP install applied.
charbrowser_config() {
    sed -E \
        -e "s|^\\\$cb_db[[:space:]]+=.*|\$cb_db     =   getenv('DB_NAME');|" \
        -e "s|^\\\$cb_host[[:space:]]+=.*|\$cb_host   =   getenv('DB_HOST');|" \
        -e "s|^\\\$cb_user[[:space:]]+=.*|\$cb_user   =   getenv('DB_USER');|" \
        -e "s|^\\\$cb_pass[[:space:]]+=.*|\$cb_pass   =   getenv('DB_PASSWORD');|" \
        -e "s|^\\\$blockbazaar([[:space:]]+)= 0|\$blockbazaar\\1= 1|" \
        -e "s|^\\\$blockbarter([[:space:]]+)= 0|\$blockbarter\\1= 1|" \
        -e "s|^\\\$blockadventurestats([[:space:]]+)= 0|\$blockadventurestats\\1= 1|" \
        -e "s|^\\\$cb_blockversioncheck = 0;|\$cb_blockversioncheck = 1;|" \
        -e "s|^\\\$cb_show_bots = 0;|\$cb_show_bots = 1;|" \
        -e "s|^\\\$link_item = .*|\$link_item = \"/EQEmuAllakhazamClone/?a=item\&id={ITEM_ID}\";|" \
        -e "s|^\\\$link_spell = .*|\$link_spell = \"/EQEmuAllakhazamClone/?a=spell\&id={SPELL_ID}\";|" \
        -e "s|^\\\$link_zone = .*|\$link_zone = \"/EQEmuAllakhazamClone/?a=zone\&name={ZONE_SHORTNAME}\";|" \
        -e "s|^\\\$link_faction = .*|\$link_faction = \"/EQEmuAllakhazamClone/?a=faction\&id={FACTION_ID}\";|" \
        /web/charbrowser/include/config.template
}

# peqphpeditor: its own template already reads DB_* and EXPANSION_LIMIT from the environment.
peqphpeditor_config() {
    sed -E "s|^\\\$login[[:space:]]+=.*|\$login    = 'admin';|" /web/peqphpeditor/config.php.dist
}

write_config botroster            /web/botroster/api/config.php                 with_secret "$TPL/botroster.config.php"
write_config playtest             /web/playtest/api/config.php                  with_secret "$TPL/playtest.config.php"
write_config EQEmuAllakhazamClone /web/EQEmuAllakhazamClone/includes/config.php cat "$TPL/allaclone.config.php"
write_config charbrowser          /web/charbrowser/include/config.php           charbrowser_config
write_config peqphpeditor         /web/peqphpeditor/config.php                  peqphpeditor_config

# The landing page at http://<mac>:<WEB_PORT>/ is ours: refreshed on every run.
cp "$TPL/index.html" /web/index.html

# Always exit 0: one tool failing to clone must not keep the web server (and the other
# tools) offline. The errors are above, in `docker compose logs web-init`.
if (( sync_status != 0 )); then
    echo "[web] finished WITH ERRORS (see above); the web server starts anyway." >&2
fi
exit 0
