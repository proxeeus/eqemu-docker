# Zone-wide floors and sky lids in the zone maps

Some zone maps (`content/maps/base/<zone>.map`, EQEmu map v2) carry a huge flat sheet far under the terrain
and another over the sky: the faces of a box around the zone, left in the main mesh by map generation. NPCs,
pets, bots and corpses end up standing on the hidden floor. This folder reads the maps and navmeshes, finds
those sheets, and strips them.

```
python3 tools/map_planes/strip_planes.py --maps content/maps --trilogy          dry run over the 122 audit zones
python3 tools/map_planes/strip_planes.py --maps content/maps --all              every base/*.map
python3 tools/map_planes/strip_planes.py --maps DIR nektulos commons --apply    write the patched files into DIR
        --dump backups/<dump>.sql.gz    also list spawn2 / grid_entries points standing on a sheet it would strip
        --json FILE                     the report as JSON
```

It writes nothing without `--apply`. With it, it copies each original to `DIR/unstripped/` first, and never
overwrites a backup already there. `legacy/` copies get the same patch when they're identical to the `base/`
or `nav/` file, and are left alone otherwise. Every map it writes is read back and checked. Stdlib only.

`eqmap.py` reads and writes v2 maps (layout of `Map::LoadV2`, `server/zone/map.cpp`). `eqnav.py` reads the
navmesh (`PathfinderNavmesh::Load`, Detour tile data from `server/submodules/recastnavigation`) and patches
poly flags. An unedited map or nav read and rewritten by these comes back byte for byte (inflated data).

## How mobs get down there

`Map::FindBestZ` (`zone/map.cpp`) casts straight down from the start point +1 (rule
`Map:FindBestZHeightAdjust`), and only casts up when nothing is below. Roambox destinations
(`zone/mob_ai.cpp`, `zone/npc.cpp`) take `GetGroundZ(dest_x, dest_y)` from the mob's *current* Z, so when the
ground at the destination is higher, the ray starts under the terrain and hits the floor. `Mob::FixZ`
(`zone/waypoints.cpp`) refuses any Z change over 100, so nothing pulls the mob back up. Pets and bots following
an owner, and corpses, go through the same calls. In `logs/zone/nektulos_*` the `[Trilogy desync-pos]` lines
show dozens of mobs at z -150 to -198, and the pet Xarn at (404.9, 1781.4, -195.2), where the ground is z 49.1.

## What gets stripped

All the sheets are in the zone's **main mesh**; none come from placeables. A flat sheet covering at least 20%
of the map's xy box is stripped only when it is one face of a box around the zone:

- **floor:** nothing below it, it faces up, and other geometry lies directly above nearly all of it, at least
  20 units up. That geometry has to face up too: it's the underside of the ground seen from below.
- **lid:** nothing above it, it faces down, and other geometry lies directly below nearly all of it, mostly
  facing up (the tops of the ground and trees).

These are kept, and that's what each test is for:
- **A sea or lake bed** has only water above it. Water isn't collidable, so most of the sheet has nothing
  above it.
- **An indoor floor** has ceilings over it, and those face down. That's the facing test. Without it, Plane of
  Hate's main floor at z 0 got flagged.
- **Wakening's z 373.4 sheet** faces up, and runs as a skirt around the outside of the zone with nothing
  under 98% of it.

Facing comes from the winding: main-mesh ground winds clockwise seen from above. The loader swaps x and y on
placeable triangles, which mirrors them, so their winding reads the other way.

The Trilogy scan (121 zones with a map) finds three zones:

| Zone | Floor | Lid | Nav polys on them |
|---|---|---|---|
| nektulos | z -199.0, 542 tris, 45% of the box, ground 190 above | z 512.9, 464 tris | none |
| commons | z -290.0, 531 tris, 61%, ground 242 above | z 500.0, 537 tris | none |
| lavastorm | z -378.0, 152 tris, 27%, ground 420 above | z 614.9, 143 tris | 1325 on the floor (23% of the walkable area) |

Lavastorm's floor is 100 units below the bottom of the lava volume (z -12 to -278 in the water map), not the
floor of the lava pool.

Large flat sheets that are kept: erudnext -48 (the harbor floor: 146 grid and spawn points, the boats),
wakening -195.4 (the lake bed, 32 spawns), erudsxing and oot -295.8, iceclad -151, lakerathe -238 (sea and lake
beds), hateplane, runnyeye, kurn, unrest, necropolis and citymist (indoor floors), and a few city and Kunark
ground sheets. One to look at if the same symptom ever shows there: **timorous -211.6**. It faces down, has
geometry above 99.9% of it, and has nobody standing on it.

### Spawns on a stripped sheet

Every spawn2 and grid point of the three zones was checked against the 2026-12-19 dump. Only four stand on a
stripped sheet, and they need a DB fix:

| spawn2 | NPC | At | Ground there |
|---|---|---|---|
| nektulos 11465 | a_leatherfoot_skeleton | (1020, -1645, -198.9) | 95.3 |
| lavastorm 10009 | a_fire_goblin_scout | (537.8, 982, -89.0), inside the lava | surface at 1.3 |
| lavastorm 223218 | `_1_` | (460, 460, -85.2) | 32.7 |
| lavastorm 223223 | `_27_` | (856.6, -6.5, 3.8) | 110.0 |

## The navmeshes

The nektulos and commons navs have no polys on their sheets. Lavastorm's
has 1325 walkable polys on the floor, which are disconnected from the zone above. Rather than rebuilding the
nav, the tool sets those polys' flags to `PathingDisabled` (2048, `zone/pathfinder_interface.h`). Every
pathfinder query filters with `PathingNotDisabled`, so they are never used. Only those flag bytes change.

A full rebuild from a patched map would need the zone-utilities nav builder (Recast), and the per-zone build
settings the navs were first made with. Neither repo has either one: no Recast build code outside the
submodule, no `.prj` files in maps. Flagging is exact and needs neither.

## Checks run on the patched files

- **FindBestZ:** simulated with the server's +1 adjust, against the original and patched maps, at every spawn2
  and grid point and 40,000 random points per zone (2 above the top surface and 50 below the lowest). It changes
  only where the original returned a stripped sheet, and there it now finds the real ground. Xarn's spot:
  -199.0 becomes 49.1.
- **Lavastorm nav:** the only bytes that differ are the flags of the 1325 disabled polys.

## Deploying

The patched files are in [proxeeus/maps#1](https://github.com/proxeeus/maps/pull/1). `content/maps` is a clone of
that repo, bind-mounted into the zone containers. Nothing comes from the image.

1. Merge the PR, then `git -C content/maps pull --ff-only`. `content-init` would do the same on the next `up`,
   but it skips a clone with local changes. Running zones keep the map they loaded at boot, so this alone
   changes nothing in game; a zone that boots after it loads the new files.
2. Restart only the three zones, ideally when they're empty: `#zoneshutdown nektulos`, `#zoneshutdown commons`,
   `#zoneshutdown lavastorm`. With `EQ_MODE=full` every zone runs under `eqlaunch`, which starts a zone again
   when it exits. That disconnects players in those zones only. No `docker compose up -d` is needed.
3. Check the zone logs (`logs/zone/<zone>_*`) for "Loaded V2 Map File" and "Loaded Navmesh". Then watch the
   `[Trilogy desync-pos]` lines in nektulos for server z under -150.
4. Fix the four spawns above in the DB.

Rollback: copy a zone's files from `content/maps/unstripped/` over `base/`, `nav/` and `legacy/` (or revert the
PR and pull), then `#zoneshutdown` that zone.

After the patch, a mob under the ground finds it: the downward ray misses, and the upward one hits the ground
from below. That's the roambox case. Only over a real hole in the ground do both rays miss, and then
`FindBestZ` returns `BEST_Z_INVALID`. In that case:
- `FixZ` and `GetFixedZ` keep the current Z.
- The roambox code doesn't check, and calls `NavigateTo` with that Z. It already does the same in every zone
  whose map has no hidden floor, which is nearly all of them.

The roambox guard proposed as a follow-up covers that case: check the destination Z before navigating.
