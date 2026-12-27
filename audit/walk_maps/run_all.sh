#!/bin/sh
# Measure every zone: ./run_all.sh <navcheck> <npcs folder> <out folder> [jobs]    (reads content/maps only)
# NAVS=<folder> takes the walk maps from somewhere else.
maps=$(cd "$(dirname "$0")/../../content/maps" && pwd)
mkdir -p "$3"
export maps check="$1" npcs="$2" out="$3" navs="${NAVS:-$maps/nav}"
ls "$2" | sed 's/\.txt$//' | xargs -P "${4:-4}" -n1 sh -c '
    s=$(date +%s)
    perl -e "alarm 900; exec @ARGV" "$check" $1 $maps/base/$1.map $navs/$1.nav $maps/water/$1.wtr "$npcs/$1.txt" "$out/$1.ppm" > "$out/$1.json" 2> "$out/$1.err"
    echo $1 $? $(( $(date +%s) - s ))' _
