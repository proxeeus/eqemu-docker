#!/bin/sh
# Serves the offline copy of the Project 1999 wiki (a Kiwix ZIM file in ./wiki) with kiwix-serve.
# Downloads the file first if it is missing. An interrupted download continues at the next start.
# Runs in the official kiwix-serve image (Alpine), so plain sh and busybox tools only.
set -u

: "${WIKI_ZIM_URL:?}"
WIKI_ZIM_SHA1="${WIKI_ZIM_SHA1:-}"
zim="/data/$(basename "$WIKI_ZIM_URL")"

# Docker restarts the container when it exits; the pause keeps a lasting problem from looping fast.
fail() { echo "[wiki] ERROR: $*" >&2; sleep 60; exit 1; }

checksum_ok() {
    [ -z "$WIKI_ZIM_SHA1" ] && return 0
    echo "[wiki] checking the download..."
    [ "$(sha1sum "$1" | cut -d' ' -f1)" = "$WIKI_ZIM_SHA1" ]
}

# Downloads WIKI_ZIM_URL to $1, continuing a partial file. archive.org sometimes serves a connection
# at a few KB/s while a new one is fast, so reconnect when it gets less than 100 KB/s.
size() { stat -c %s "$1" 2>/dev/null || echo 0; }
download() {
    while :; do
        wget -q -c -T 60 -O "$1" "$WIKI_ZIM_URL" &
        pid=$!
        before="$(size "$1")"; waited=0
        while kill -0 "$pid" 2>/dev/null; do
            sleep 1; waited=$((waited + 1))
            [ "$waited" -lt 30 ] && continue
            now="$(size "$1")"
            echo "[wiki] $((now / 1000000)) MB"
            if [ $((now - before)) -lt 3000000 ] && kill "$pid" 2>/dev/null; then
                echo "[wiki] slow connection, reconnecting"
                wait "$pid"
                continue 2
            fi
            before="$now"; waited=0
        done
        wait "$pid"
        return
    done
}

if [ ! -f "$zim" ]; then
    [ -w /data ] || fail "./wiki is not writable by user $(id -u)."
    # Never download gigabytes again and again when the file doesn't match its checksum.
    [ -e "$zim.bad" ] && fail "the last download didn't match WIKI_ZIM_SHA1. Check WIKI_ZIM_URL and WIKI_ZIM_SHA1 in .env, then delete wiki/$(basename "$zim").bad to try again."

    echo "[wiki] downloading $WIKI_ZIM_URL (several GB, only once)..."
    finished=0
    download "$zim.part" && finished=1

    # A server also reports an error when asked to continue a file that is already complete, so
    # with a checksum to go by, that decides and not wget's exit code.
    if [ "$finished" = 0 ] && { [ -z "$WIKI_ZIM_SHA1" ] || [ ! -s "$zim.part" ]; }; then
        fail "download interrupted; it continues in a minute."
    fi
    if checksum_ok "$zim.part"; then
        mv "$zim.part" "$zim"
    elif [ "$finished" = 1 ]; then
        mv "$zim.part" "$zim.bad"
        fail "the download doesn't match WIKI_ZIM_SHA1."
    else
        fail "download interrupted; it continues in a minute."
    fi
fi

# kiwix-serve names the book after the file. The link keeps it "p99" (see /wiki/ in apache.conf)
# whichever edition is used.
ln -sf "$zim" /tmp/p99.zim
echo "[wiki] serving $(basename "$zim")"
exec kiwix-serve --port=8080 --urlRootLocation=/wiki /tmp/p99.zim
