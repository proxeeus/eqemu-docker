#!/bin/sh
# Compile navcheck: ./build.sh <folder with zone_map.cpp/.h and eq_physics.h> <where to put it>
# zone_map.cpp is the map reader of proxeeus/zone-utilities (src/common); Detour and Recast are the server's own copy.
set -e
here=$(cd "$(dirname "$0")" && pwd)
sub=$here/../../server/submodules
r=$sub/recastnavigation
clang++ -std=c++17 -O2 -w -I"$1" -I$r/Detour/Include -I$r/Recast/Include -I$sub/glm \
    "$here/navcheck.cpp" "$1/zone_map.cpp" $r/Detour/Source/*.cpp $r/Recast/Source/*.cpp -lz -o "$2"
