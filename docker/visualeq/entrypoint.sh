#!/usr/bin/env bash
# Starts VisualEQ for the browser:
#   1. clones or safely fast-forwards the source in /visualeq (./visualeq on the Mac)
#   2. compiles it when the source changed since the last build (uncommitted edits included)
#   3. points its settings at the Docker database and the mounted EverQuest client
#   4. runs it on a virtual display that noVNC shows at http://<mac>:<WEB_PORT>/visualeq/
# It draws only while a browser is connected; otherwise it is paused and uses no CPU.
set -uo pipefail

SRC=/visualeq            # the git clone
BUILD=/build             # named volume: NuGet packages, build output, last good build
DATA=/data/VisualEQ      # ./visualeq-data on the Mac: settings, decoded zones, pending edits
APP=$BUILD/app
PAUSE_AFTER=30           # seconds without a browser before pausing

log() { echo "[visualeq] $*"; }

# --- 1. source ------------------------------------------------------------------
SYNC_AUTO_PULL="${WEB_AUTO_PULL:-${CONTENT_AUTO_PULL:-true}}"
# shellcheck source=../git-sync.sh
source /opt/eqemu-docker/git-sync.sh
sync_repo visualeq "${VISUALEQ_REPO:-https://github.com/proxeeus/visualeq.git}" "${VISUALEQ_REF:-master}" "$SRC"

# --- 2. compile -----------------------------------------------------------------
# Compiled from a copy, so no Linux bin/ and obj/ folders land in your clone.
build() {
    local id
    id=$(cd "$SRC" && find . \( -name .git -o -name bin -o -name obj \) -prune -o -type f -print0 \
        | sort -z | xargs -0 sha1sum | sha1sum | cut -d' ' -f1)
    if [[ -f "$APP/VisualEQ.dll" && "$(cat "$APP/.source-id" 2>/dev/null)" == "$id" ]]; then
        log "source unchanged, using the existing build."
        return 0
    fi
    log "compiling $(git -C "$SRC" describe --always --dirty 2>/dev/null) (the first time also downloads its packages)..."
    rm -rf "$BUILD/src" "$BUILD/app.new"
    mkdir -p "$BUILD/src"
    (cd "$SRC" && tar -c --exclude=.git --exclude=bin --exclude=obj .) | tar -x -C "$BUILD/src"
    if ! dotnet publish "$BUILD/src/VisualEQ/VisualEQ.csproj" -c Release -o "$BUILD/app.new" \
            -nologo -v quiet -p:WarningLevel=0 -clp:ErrorsOnly; then
        return 1
    fi
    rm -f "$BUILD/app.new/cimgui.dll"
    cp /opt/visualeq/native/cimgui.so "$BUILD/app.new/"
    cp "$BUILD/src/VisualEQ/flame.png" "$BUILD/app.new/"
    echo "$id" > "$BUILD/app.new/.source-id"
    rm -rf "$APP" && mv "$BUILD/app.new" "$APP"
    log "compiled."
}
if [[ -f "$SRC/VisualEQ/VisualEQ.csproj" ]]; then
    if ! build; then
        log "ERROR: the source does not compile (errors above)." >&2
        [[ -f "$APP/VisualEQ.dll" ]] && log "Starting the last build that worked instead." >&2
    fi
fi
if [[ ! -f "$APP/VisualEQ.dll" ]]; then
    log "ERROR: there is no build to run. Fix the problem above, then: docker compose restart visualeq" >&2
    exec sleep infinity   # don't clone and compile in a loop
fi

# --- 3. settings ----------------------------------------------------------------
# Database, client path and zones path always come from .env; your other settings are kept.
mkdir -p "$DATA/zones"
cp "$APP/flame.png" "$DATA/flame.png"   # the app opens it from its working folder
cfg="$DATA/settings.json"
jq -e . "$cfg" >/dev/null 2>&1 || echo '{}' > "$cfg"
if jq '.Database = ((.Database // {ConnectionTimeout: 10}) + {
            Server: (env.DB_HOST // "db"), Port: 3306,
            Database: env.DB_NAME, Username: env.DB_USER, Password: env.DB_PASSWORD})
        | .EqInstallPath = "/eq" | .ConvertedAssetsPath = "/data/VisualEQ/zones"' "$cfg" > "$cfg.tmp"; then
    mv "$cfg.tmp" "$cfg"
    chmod 600 "$cfg"
fi
ls /eq/*_obj.s3d >/dev/null 2>&1 \
    || log "No EverQuest client files: set EQ_CLIENT_DIR in .env to your client's folder to decode zones."

# --- 4. display, viewer, app ----------------------------------------------------
# VNC passwords are limited to 8 characters by the protocol; the viewer page cuts yours the same way.
password="${VISUALEQ_PASSWORD:-${PLAYTEST_PASSWORD:-}}"
if [[ -z "$password" || "$password" == CHANGE-ME ]]; then
    log "No password set: set VISUALEQ_PASSWORD in .env. Until then every login is refused." >&2
    password=$(head -c 32 /dev/urandom | base64)
fi
(umask 077; printf '%s\n' "${password:0:8}" | vncpasswd -f > /tmp/vncpasswd)
unset password VISUALEQ_PASSWORD PLAYTEST_PASSWORD DB_PASSWORD DB_ROOT_PASSWORD GITHUB_TOKEN WORLD_KEY LOGIN_WORLD_PASSWORD

export DISPLAY=:1
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
Xvnc :1 -geometry "${VISUALEQ_RESOLUTION:-1440x810}" -depth 24 -rfbport 5901 -localhost \
    -SecurityTypes VncAuth -PasswordFile /tmp/vncpasswd -AlwaysShared >/tmp/xvnc.log 2>&1 &
for _ in $(seq 50); do [[ -S /tmp/.X11-unix/X1 ]] && break; sleep 0.1; done
# Keys arrive by position, so typed text needs your layout here: "fr", "de", "fr mac", ...
read -r layout variant <<< "${VISUALEQ_KEYBOARD:-us}"
setxkbmap -layout "$layout" ${variant:+-variant "$variant"} \
    || { log "Unknown VISUALEQ_KEYBOARD '${VISUALEQ_KEYBOARD}', using us." >&2; setxkbmap us; }
openbox --config-file /opt/visualeq/openbox.xml >/dev/null 2>&1 &
websockify --web /opt/visualeq/www 6080 localhost:5901 >/tmp/websockify.log 2>&1 &

# Software OpenGL: two thirds of the CPUs unless VISUALEQ_THREADS says otherwise.
threads="${VISUALEQ_THREADS:-}"
[[ "$threads" =~ ^[1-9][0-9]*$ ]] || threads=$(( $(nproc) * 2 / 3 ))
(( threads >= 1 )) || threads=1
export LP_NUM_THREADS=$threads LIBGL_ALWAYS_SOFTWARE=1
export VISUALEQ_REMOTE_DISPLAY=1 VISUALEQ_MAX_FPS="${VISUALEQ_MAX_FPS:-30}"

app_pid=
viewers() { ss -Htn state established '( sport = :5901 )' | grep -c .; }

# Let it close its window itself, so edits that aren't in its pending file yet get written.
stop() {
    if [[ -n "$app_pid" ]] && kill -CONT "$app_pid" 2>/dev/null; then
        wmctrl -l | awk '{print $1}' | xargs -r -n1 wmctrl -i -c
        for _ in $(seq 40); do kill -0 "$app_pid" 2>/dev/null || break; sleep 0.1; done
    fi
    exit 0
}
trap stop TERM INT

log "ready: drawing with $threads threads, at most $VISUALEQ_MAX_FPS frames per second."
cd "$DATA"
while true; do
    dotnet "$APP/VisualEQ.dll" &
    app_pid=$!
    idle=0 paused=0
    while kill -0 "$app_pid" 2>/dev/null; do
        if (( $(viewers) > 0 )); then
            idle=0
            if (( paused )); then kill -CONT "$app_pid"; paused=0; fi
        elif (( ! paused && ++idle >= PAUSE_AFTER )); then
            kill -STOP "$app_pid"; paused=1
        fi
        sleep 1 & wait $!
    done
    wait "$app_pid" 2>/dev/null
    log "VisualEQ closed; starting it again."
    sleep 2
done
