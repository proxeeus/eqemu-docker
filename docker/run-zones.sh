#!/usr/bin/env bash
# Starts the zone processes for EQ_MODE. Each mode mirrors one of the old
# "t_start_server - <MODE>.bat" files exactly:
#   eqlaunch <name>  -> the zones listed for that launcher in the launcher_zones table
#   zone <shortname> -> one static zone
#   zone             -> one dynamic zone (world assigns it when someone zones in)
# eqlaunch restarts its own zones; the loops below restart eqlaunch / standalone zones
# if they exit.
set -uo pipefail
cd /opt/eqemu

MODE="${EQ_MODE:-light}"
LAUNCHERS=()
STATIC=()
case "$MODE" in
    light)           DYNAMIC=6 ;;
    trilogy)         DYNAMIC=0; STATIC=(ecommons freportw halas thurgadina) ;;
    ships)           DYNAMIC=2; LAUNCHERS=(Ships) ;;
    kunark)          DYNAMIC=2; LAUNCHERS=(Ships Kunark) ;;
    velious)         DYNAMIC=3; LAUNCHERS=(Ships Velious) ;;
    velious-noships) DYNAMIC=3; LAUNCHERS=(Velious) ;;
    full)            DYNAMIC=0; LAUNCHERS=(Ships zones Kunark Velious) ;;
    *)
        echo "[zones] ERROR: unknown EQ_MODE '${MODE}'." >&2
        echo "[zones] Use one of: light trilogy ships kunark velious velious-noships full" >&2
        exit 1 ;;
esac
DYNAMIC="${EQ_DYNAMIC_ZONES:-$DYNAMIC}"

supervise() {
    local label="$1"; shift
    while :; do
        "$@"
        echo "[zones] ${label} exited (code $?); restarting in 5 s."
        sleep 5
    done
}

echo "[zones] mode=${MODE}: launchers=[${LAUNCHERS[*]:-}] static=[${STATIC[*]:-}] dynamic=${DYNAMIC}"

for l in "${LAUNCHERS[@]}"; do supervise "eqlaunch ${l}" ./eqlaunch "$l" & done
for z in "${STATIC[@]}";    do supervise "zone ${z}"     ./zone "$z"     & done
for ((i = 1; i <= DYNAMIC; i++)); do supervise "dynamic zone #${i}" ./zone & sleep 1; done

# On `docker compose stop`, tini (PID 1, -g) sends SIGTERM to this whole process group:
# the loops above die with it, eqlaunch shuts its zones down, and the zones save and exit.
# Stay until the last one is done: the container ends with this script, and that kills a zone
# that is still saving or writing a crash trace. stop_grace_period is the upper limit.
stop() {
    while pgrep -x 'zone|eqlaunch' > /dev/null; do sleep 0.2; done
    exit 0
}
trap stop TERM INT
wait
