#!/usr/bin/env bash
# Clones or safely updates quests, plugins, lua_modules and maps under ./content on the Mac.
# The rules that protect your local edits are in git-sync.sh.
set -uo pipefail

SYNC_AUTO_PULL="${CONTENT_AUTO_PULL:-true}"
# shellcheck source=git-sync.sh
source /opt/eqemu-docker/git-sync.sh

sync_repo quests      "${QUESTS_REPO:-https://github.com/proxeeus/quests.git}"           "${QUESTS_REF:-master}"      /content/quests
sync_repo plugins     "${PLUGINS_REPO:-https://github.com/proxeeus/plugins.git}"         "${PLUGINS_REF:-master}"     /content/plugins
sync_repo lua_modules "${LUA_MODULES_REPO:-https://github.com/proxeeus/lua_modules.git}" "${LUA_MODULES_REF:-master}" /content/lua_modules
sync_repo maps        "${MAPS_REPO:-https://github.com/proxeeus/maps.git}"               "${MAPS_REF:-master}"        /content/maps

exit "$sync_status"
