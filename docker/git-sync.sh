#!/usr/bin/env bash
# sync_repo <name> <url> <ref> <dir>
#
# Clones a repo, or safely fast-forwards an existing clone. Sourced by content-init.sh
# and web-init.sh. Safety rules (your local edits always win):
#   - folder missing or empty                  -> git clone
#   - SYNC_AUTO_PULL is not "true"             -> left alone
#   - uncommitted changes or untracked files   -> left alone
#   - you have commits that aren't pushed yet  -> left alone
#   - your branch and GitHub have diverged     -> left alone
#   - otherwise, GitHub is simply ahead        -> fast-forward (git merge --ff-only)
# It never runs reset, clean, stash, checkout or rebase, and never pushes.
#
# Private repos: set GITHUB_TOKEN in .env (read access is enough). The token is sent as
# an HTTP header for that one command only; it is never written into the clone.
# Without a token, clone a private repo yourself once; after that its updates are
# skipped here with a message and you pull it with your own git as usual.

SYNC_AUTO_PULL="${SYNC_AUTO_PULL:-true}"
sync_status=0

_git() {
    if [[ -n "${GITHUB_TOKEN:-}" ]]; then
        local auth
        auth=$(printf 'x-access-token:%s' "$GITHUB_TOKEN" | base64 | tr -d '\n')
        git -c credential.helper= -c "http.https://github.com/.extraheader=AUTHORIZATION: basic ${auth}" "$@"
    else
        GIT_TERMINAL_PROMPT=0 git "$@"
    fi
}

sync_repo() {
    local name="$1" url="$2" ref="$3" dir="$4"

    if [[ ! -d "${dir}/.git" ]]; then
        if [[ -d "$dir" && -n "$(ls -A "$dir" 2>/dev/null)" ]]; then
            echo "[sync] ${name}: ERROR: ${dir} has files but isn't a git clone. Not touching it." >&2
            sync_status=1
            return
        fi
        echo "[sync] ${name}: cloning ${url} (${ref})..."
        if ! _git clone --quiet --branch "$ref" "$url" "$dir"; then
            echo "[sync] ${name}: ERROR: clone failed. If ${url} is private, set GITHUB_TOKEN in .env" >&2
            echo "[sync] ${name}:        or clone it yourself on the Mac into ${name}'s folder." >&2
            sync_status=1
        fi
        return
    fi

    if [[ "$SYNC_AUTO_PULL" != "true" ]]; then
        echo "[sync] ${name}: auto-pull is off, not updating."
        return
    fi

    (
        cd "$dir" || exit 0
        if [[ -n "$(git status --porcelain)" ]]; then
            echo "[sync] ${name}: local changes present, not updating (commit or discard them yourself)."
            exit 0
        fi
        if ! git symbolic-ref -q HEAD >/dev/null; then
            echo "[sync] ${name}: not on a branch (detached HEAD), not updating."
            exit 0
        fi
        upstream=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null) || {
            echo "[sync] ${name}: branch has no upstream, not updating."
            exit 0
        }
        if ! _git fetch --quiet origin 2>/dev/null; then
            echo "[sync] ${name}: fetch failed (offline, or a private repo without GITHUB_TOKEN); keeping what's here."
            exit 0
        fi
        behind=$(git rev-list --count "HEAD..${upstream}")
        ahead=$(git rev-list --count "${upstream}..HEAD")
        if (( behind == 0 )); then
            if (( ahead > 0 )); then
                echo "[sync] ${name}: up to date; you have ${ahead} commit(s) not pushed yet."
            else
                echo "[sync] ${name}: up to date."
            fi
        elif (( ahead > 0 )); then
            echo "[sync] ${name}: your branch and ${upstream} have diverged (${ahead} local, ${behind} remote). Not updating; merge it yourself."
        elif git merge --ff-only --quiet "$upstream"; then
            echo "[sync] ${name}: fast-forwarded ${behind} commit(s)."
        else
            echo "[sync] ${name}: ERROR: fast-forward failed; nothing was changed." >&2
            exit 1
        fi
    ) || sync_status=1
}
