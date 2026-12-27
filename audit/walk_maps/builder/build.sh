#!/bin/sh
# Compile the walk map tools: ./build.sh <folder for the programs>
#   navbuild <zone.map> <old.nav> <new.nav> [cs= ch= height= radius= climb= slope= tile=]   a new walk map, keeping the old one's links
#   mask     <old.nav> <new.nav> <out.nav> <height> [x1 y1 x2 y2]...    switch off new ground below a height, except in the boxes
#   compose  <base.nav> <other.nav> <out.nav> [x1 y1 x2 y2]...          take the tiles in the boxes from another build
#   routes   <old.nav> <new.nav> <npcs.txt>                             which patrols and chases each of two walk maps can do
# The builder is proxeeus/zone-utilities' own, without its window. Run these on copies, never straight into content/maps.
set -e
here=$(cd "$(dirname "$0")" && pwd)
sub=$here/../../../server/submodules
r=$sub/recastnavigation
lib="$r/Detour/Source/*.cpp $r/Recast/Source/*.cpp"
cc() { out=$1; shift; clang++ -std=c++17 -O2 -w -I"$here" -I"$here/.." -I$r/Detour/Include -I$r/Recast/Include -I$sub/glm "$@" $lib -lz -o "$out"; }
mkdir -p "$1"
cc "$1/navbuild" "$here/main.cpp" "$here/module_navigation_build_tile.cpp" "$here/rc_chunky_tri_mesh.cpp" "$here/zone_map.cpp"
for t in mask compose routes; do cc "$1/$t" "$here/$t.cpp" "$here/zone_map.cpp"; done
