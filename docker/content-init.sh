#!/usr/bin/env bash
# Clones or updates quests, plugins, lua_modules and maps under ./content on the Mac.
#
# Safety rules (your local edits always win):
#   - folder missing or empty                  -> git clone
#   - CONTENT_AUTO_PULL is not "true"          -> left alone
#   - uncommitted changes or untracked files   -> left alone
#   - you have commits that aren't pushed yet  -> left alone
#   - your branch and GitHub have diverged     -> left alone
#   - otherwise, GitHub is simply ahead        -> fast-forward (git merge --ff-only)
# It never runs reset, clean, stash, checkout or rebase, and never pushes.
set -uo pipefail

AUTO_PULL="${CONTENT_AUTO_PULL:-true}"
status=0

sync_repo() {
    local name="$1" url="$2" ref="$3"
    local dir="/content/${name}"

    if [[ ! -d "${dir}/.git" ]]; then
        if [[ -d "$dir" && -n "$(ls -A "$dir" 2>/dev/null)" ]]; then
            echo "[content] ${name}: ERROR: ${dir} has files but isn't a git clone. Not touching it." >&2
            status=1
            return
        fi
        echo "[content] ${name}: cloning ${url} (${ref})..."
        if ! git clone --quiet --branch "$ref" "$url" "$dir"; then
            echo "[content] ${name}: ERROR: clone failed." >&2
            status=1
        fi
        return
    fi

    if [[ "$AUTO_PULL" != "true" ]]; then
        echo "[content] ${name}: CONTENT_AUTO_PULL is off, not updating."
        return
    fi

    cd "$dir" || return
    if [[ -n "$(git status --porcelain)" ]]; then
        echo "[content] ${name}: local changes present, not updating (commit or discard them yourself)."
        return
    fi
    if ! git symbolic-ref -q HEAD >/dev/null; then
        echo "[content] ${name}: not on a branch (detached HEAD), not updating."
        return
    fi
    local upstream
    if ! upstream=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null); then
        echo "[content] ${name}: branch has no upstream, not updating."
        return
    fi
    if ! git fetch --quiet origin; then
        echo "[content] ${name}: fetch failed (offline?), keeping what's here."
        return
    fi

    local behind ahead
    behind=$(git rev-list --count "HEAD..${upstream}")
    ahead=$(git rev-list --count "${upstream}..HEAD")
    if (( behind == 0 )); then
        if (( ahead > 0 )); then
            echo "[content] ${name}: up to date; you have ${ahead} commit(s) not pushed yet."
        else
            echo "[content] ${name}: up to date."
        fi
    elif (( ahead > 0 )); then
        echo "[content] ${name}: your branch and ${upstream} have diverged (${ahead} local, ${behind} remote). Not updating; merge it yourself."
    else
        git merge --ff-only --quiet "$upstream" \
            && echo "[content] ${name}: fast-forwarded ${behind} commit(s)." \
            || { echo "[content] ${name}: ERROR: fast-forward failed; nothing was changed." >&2; status=1; }
    fi
}

sync_repo quests      "${QUESTS_REPO:-https://github.com/proxeeus/quests.git}"           "${QUESTS_REF:-master}"
sync_repo plugins     "${PLUGINS_REPO:-https://github.com/proxeeus/plugins.git}"         "${PLUGINS_REF:-master}"
sync_repo lua_modules "${LUA_MODULES_REPO:-https://github.com/proxeeus/lua_modules.git}" "${LUA_MODULES_REF:-master}"
sync_repo maps        "${MAPS_REPO:-https://github.com/proxeeus/maps.git}"               "${MAPS_REF:-master}"

exit "$status"
