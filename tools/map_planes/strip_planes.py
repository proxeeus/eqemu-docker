#!/usr/bin/env python3
"""Find and strip the zone-wide flat floors and sky lids in EQEmu v2 zone maps.

Some maps carry huge flat sheets in their main mesh: a floor far under the terrain
(nektulos z -199, commons z -290, lavastorm z -378) and a lid over the sky (nektulos
512.9, commons 500, lavastorm 614.9). Map::FindBestZ casts down from a mob's own Z, so a mob whose Z is below
the ground at its destination lands on the floor and stays there. See README.md.

A flat sheet (main mesh, covering at least MIN_COVER of the map's xy box) is stripped
only when the geometry says it is one face of a box around the zone:

  floor  nothing below it; it faces up; other geometry lies directly above nearly all of
         it, at least MIN_GAP up, and that geometry faces up too: it's the underside of
         the ground, seen from below. A sea or lake bed has only water over it (water
         isn't collidable), and an indoor floor has ceilings over it, which face down;
         both are kept.
  lid    nothing above it; it faces down; other geometry lies directly below nearly all
         of it, at least MIN_GAP down, and that geometry faces up (the tops of the ground
         and trees). An up-facing skirt round the zone's edge (wakening) is kept.

Mixed cases are kept and listed for a look by hand.

Dry run by default: prints what it would do. With --apply it writes the patched files
into the maps folder and copies the originals to <maps>/unstripped/ first. Stdlib only.

    python3 tools/map_planes/strip_planes.py --maps content/maps --trilogy
    python3 tools/map_planes/strip_planes.py --maps content/maps nektulos commons --apply

Pass --dump with a mysqldump to also list spawn2 and grid_entries points that stand on a
sheet it would strip: none should, so any it lists is worth a look.
"""

import argparse
import collections
import glob
import gzip
import json
import os
import shutil
import statistics
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from eqmap import read_map, write_map, parse_tail          # noqa: E402
from eqnav import read_nav, write_nav, set_flags, PATHING_DISABLED, poly_area_xy  # noqa: E402

FLAT_EPS = 0.05        # a triangle is flat when its three z agree to this
MERGE_EPS = 0.2        # flat triangles within this z are one sheet
MIN_COVER = 0.20       # a sheet must cover this share of the map's xy bounding box
BURIED_MIN = 0.98      # share of a sheet's samples that must have geometry on the far side
LID_UP_MIN = 0.90      # a lid looks down on trees and other placeables, whose winding is loose
FACING_MIN = 0.95      # a box face points into the box: floor up, lid down
MIN_GAP = 20.0         # median gap to that geometry; a sheet hugging real ground is kept
NAV_Z_EPS = 4.0        # nav polys within this of a stripped sheet's z are on it
CELL = 100.0           # spatial grid cell for the point queries


def tri_z_at(tri, x, y):
    (x1, y1, z1), (x2, y2, z2), (x3, y3, z3) = tri
    d = (y2 - y3) * (x1 - x3) + (x3 - x2) * (y1 - y3)
    if abs(d) < 1e-9:
        return None
    a = ((y2 - y3) * (x - x3) + (x3 - x2) * (y - y3)) / d
    b = ((y3 - y1) * (x - x3) + (x1 - x3) * (y - y3)) / d
    c = 1 - a - b
    if a < -1e-6 or b < -1e-6 or c < -1e-6:
        return None
    return a * z1 + b * z2 + c * z3


def faces_up(tri, placeable):
    """True when tri faces up. Main-mesh ground winds so the cross product points down;
    the loader swaps x/y on placeable triangles, which mirrors them and flips that."""
    (a, b, c) = tri
    ux, uy = b[0] - a[0], b[1] - a[1]
    vx, vy = c[0] - a[0], c[1] - a[1]
    nz = ux * vy - uy * vx
    return nz > 0 if placeable else nz < 0


def area_xy(tri):
    a, b, c = tri
    return abs((b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])) / 2


class Grid:
    def __init__(self, tris):
        self.tris = tris
        self.cells = collections.defaultdict(list)
        for i, t in enumerate(tris):
            xs = [v[0] for v in t]
            ys = [v[1] for v in t]
            for gx in range(int(min(xs) // CELL), int(max(xs) // CELL) + 1):
                for gy in range(int(min(ys) // CELL), int(max(ys) // CELL) + 1):
                    self.cells[gx, gy].append(i)

    def surfaces(self, x, y, skip=()):
        out = []
        for i in self.cells.get((int(x // CELL), int(y // CELL)), ()):
            if i in skip:
                continue
            z = tri_z_at(self.tris[i], x, y)
            if z is not None:
                out.append((z, i))
        return out


def flat_sheets(m):
    by_z = collections.defaultdict(list)
    for t in range(m.tri_count):
        a, b, c = m.triangle(t)
        if abs(a[2] - b[2]) <= FLAT_EPS and abs(a[2] - c[2]) <= FLAT_EPS:
            by_z[round(a[2], 1)].append(t)
    sheets = []
    for z in sorted(by_z):
        if sheets and z - sheets[-1]["z_hi"] <= MERGE_EPS:
            sheets[-1]["tris"] += by_z[z]
            sheets[-1]["z_hi"] = z
        else:
            sheets.append(dict(z_lo=z, z_hi=z, tris=list(by_z[z])))
    return sheets


def analyse(zone, maps_dir):
    path = os.path.join(maps_dir, "base", f"{zone}.map")
    m = read_map(path)
    tail = parse_tail(m)
    if m.tail_info["placeable_groups"]:
        return dict(zone=zone, error="has placeable groups (later-era map); not handled")
    main = [m.triangle(t) for t in range(m.tri_count)]
    every = main + [tr for _, tr in tail["placeables"]] + [tr for _, tr in tail["terrain"]]
    n_main = len(main)
    xs = [v[0] for t in every for v in t]
    ys = [v[1] for t in every for v in t]
    bbox = (max(xs) - min(xs)) * (max(ys) - min(ys)) or 1.0

    grid = None
    result = dict(zone=zone, main_tris=m.tri_count, placeable_tris=len(tail["placeables"]),
                  sheets=[])
    for s in flat_sheets(m):
        cover = sum(area_xy(main[t]) for t in s["tris"]) / bbox
        if cover < MIN_COVER:
            continue
        if grid is None:
            grid = Grid(every)
        own = set(s["tris"])
        z = statistics.median(main[t][0][2] for t in s["tris"])
        above = below = up_above = up_below = 0
        gaps_above, gaps_below = [], []
        for t in s["tris"]:
            tri = main[t]
            cx = sum(v[0] for v in tri) / 3
            cy = sum(v[1] for v in tri) / 3
            hits = grid.surfaces(cx, cy, own)
            up = [(hz - z, i) for hz, i in hits if hz > z + 0.5]
            down = [(z - hz, i) for hz, i in hits if hz < z - 0.5]
            if up:
                gap, i = min(up)
                above += 1
                gaps_above.append(gap)
                up_above += faces_up(every[i], i >= n_main)
            if down:
                gap, i = min(down)
                below += 1
                gaps_below.append(gap)
                up_below += faces_up(every[i], i >= n_main)
        n = len(s["tris"])
        own_up = sum(faces_up(main[t], False) for t in s["tris"]) / n
        info = dict(z=round(z, 2), tris=n, cover=round(cover, 3),
                    above=round(above / n, 3), below=round(below / n, 3),
                    gap_above=round(statistics.median(gaps_above), 1) if gaps_above else None,
                    gap_below=round(statistics.median(gaps_below), 1) if gaps_below else None,
                    # share of the nearest surfaces above / below that face up: under a
                    # buried floor that's the underside of the ground (faces up, away from
                    # it); over an indoor floor it's a ceiling (faces down, toward it)
                    up_above=round(up_above / above, 3) if above else None,
                    up_below=round(up_below / below, 3) if below else None,
                    faces_up=round(own_up, 3))
        if (below == 0 and above / n >= BURIED_MIN and info["gap_above"] >= MIN_GAP
                and info["up_above"] >= BURIED_MIN and own_up >= FACING_MIN):
            info["verdict"] = "strip: buried floor"
        elif (above == 0 and below / n >= BURIED_MIN and info["gap_below"] >= MIN_GAP
                and info["up_below"] >= LID_UP_MIN and 1 - own_up >= FACING_MIN):
            info["verdict"] = "strip: sky lid"
        else:
            info["verdict"] = "keep"
        info["_tris"] = s["tris"]
        result["sheets"].append(info)
    result["_map"] = m
    result["_grid"] = grid
    result["_main"] = main
    return result


def load_points(dump, zones):
    """spawn2 (version 0) and grid_entries points per zone short name, from a mysqldump."""
    ids, pts, cur = {}, collections.defaultdict(list), None
    rows = collections.defaultdict(list)
    opener = gzip.open if dump.endswith(".gz") else open
    with opener(dump, "rt", errors="replace") as f:
        for line in f:
            if line.startswith("INSERT INTO"):
                cur = line.split("`")[1]
                continue
            if cur not in ("zone", "spawn2", "grid_entries") or not line.startswith("("):
                continue
            rows[cur].append(line.strip().rstrip(",;").strip("()").split(","))
    for f in rows["zone"]:
        # zone: id, zoneidnumber, version, short_name, ...
        if f[2] == "0" and f[3].strip("'") in zones:
            ids[int(f[1])] = f[3].strip("'")
    for f in rows["spawn2"]:
        z = f[2].strip("'")
        if z in zones and f[3] == "0":
            pts[z].append((f"spawn2 {f[0]}", float(f[4]), float(f[5]), float(f[6])))
    for f in rows["grid_entries"]:
        z = ids.get(int(f[1]))
        if z:
            pts[z].append((f"grid {f[0]} #{f[2]}", float(f[3]), float(f[4]), float(f[5])))
    return pts


def points_on(result, stripped, pts):
    """Spawn and grid points whose ground (first surface at or under z+5) is stripped."""
    grid = result["_grid"]
    out = []
    for name, x, y, z in pts:
        hits = [(hz, i) for hz, i in grid.surfaces(x, y) if hz <= z + 5]
        if not hits:
            continue
        hz, i = max(hits)
        if i in stripped:
            real = sorted(round(h, 1) for h, j in grid.surfaces(x, y) if j not in stripped)
            out.append(dict(point=name, x=x, y=y, z=z, surfaces_left=real))
    return out


def nav_on(nav_path, main, stripped_by_z):
    """Nav polys lying on a stripped sheet: centroid over a stripped triangle, all verts
    within NAV_Z_EPS of its z."""
    tiles, data = read_nav(nav_path, keep_data=True)
    sgrid = Grid([main[t] for ts in stripped_by_z.values() for t in ts])
    zs = [z for z, ts in stripped_by_z.items() for _ in ts]
    hit = []
    per_z = collections.Counter()
    for tile in tiles:
        for p in tile["polys"]:
            if p["offmesh"] or p["flags"] == PATHING_DISABLED:
                continue
            v = p["verts"]
            cx = sum(a[0] for a in v) / len(v)
            cy = sum(a[1] for a in v) / len(v)
            for _, k in sgrid.surfaces(cx, cy):
                if all(abs(a[2] - zs[k]) <= NAV_Z_EPS for a in v):
                    hit.append(p)
                    per_z[zs[k]] += 1
                    break
    return tiles, data, hit, per_z


def backup(src, maps_dir, rel):
    dst = os.path.join(maps_dir, "unstripped", rel)
    if os.path.exists(dst):
        return dst  # first original wins; never overwrite it with a patched file
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copy2(src, dst)
    return dst


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("zones", nargs="*", help="zone short names")
    ap.add_argument("--maps", required=True, help="maps folder (holds base/, nav/)")
    ap.add_argument("--trilogy", action="store_true",
                    help="the 122 zones of audit/manifests (the Trilogy-era zones)")
    ap.add_argument("--all", action="store_true", help="every base/*.map")
    ap.add_argument("--dump", help="mysqldump (.sql or .sql.gz) to check spawn/grid points")
    ap.add_argument("--apply", action="store_true", help="write the patched files")
    ap.add_argument("--json", help="also write the report as JSON here")
    a = ap.parse_args()

    zones = list(a.zones)
    here = os.path.dirname(os.path.abspath(__file__))
    if a.trilogy:
        man = os.path.join(here, "..", "..", "audit", "manifests")
        zones += sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(man, "*.json")))
    if a.all:
        zones += sorted(os.path.basename(p)[:-4] for p in glob.glob(os.path.join(a.maps, "base", "*.map"))
                        if "(" not in os.path.basename(p))
    zones = list(dict.fromkeys(zones))
    if not zones:
        ap.error("name zones, or pass --trilogy or --all")

    pts = load_points(a.dump, set(zones)) if a.dump else {}
    report = []
    for zone in zones:
        if not os.path.exists(os.path.join(a.maps, "base", f"{zone}.map")):
            print(f"{zone}: no base map", file=sys.stderr)
            continue
        try:
            r = analyse(zone, a.maps)
        except Exception as e:  # a malformed map shouldn't stop the scan
            r = dict(zone=zone, error=str(e))
        if "error" in r:
            print(f"{zone}: skipped, {r['error']}")
            report.append(r)
            continue
        strip = {s["z"]: s["_tris"] for s in r["sheets"] if s["verdict"].startswith("strip")}
        stripped = {t for ts in strip.values() for t in ts}
        for s in r["sheets"]:
            print(f"{zone:14s} z {s['z']:9.2f} {s['tris']:5d} tris  cover {s['cover']*100:5.1f}%  "
                  f"above {s['above']*100:5.1f}% (gap {s['gap_above']}, up-facing {_pct(s['up_above'])})  "
                  f"below {s['below']*100:5.1f}% (gap {s['gap_below']}, up-facing {_pct(s['up_below'])})"
                  f"  faces up {_pct(s['faces_up'])}  -> {s['verdict']}")
        entry = dict(zone=zone, main_tris=r["main_tris"],
                     sheets=[{k: v for k, v in s.items() if not k.startswith("_")} for s in r["sheets"]],
                     removed_tris=len(stripped))
        if stripped and zone in pts:
            entry["points_on_stripped"] = points_on(r, stripped, pts[zone])
            for p in entry["points_on_stripped"]:
                print(f"{'':14s} {p['point']} at ({p['x']:.1f}, {p['y']:.1f}, {p['z']:.1f}) stands on a "
                      f"stripped sheet; surfaces left there: {p['surfaces_left']}")
        nav_path = os.path.join(a.maps, "nav", f"{zone}.nav")
        nav_hit = []
        if stripped and os.path.exists(nav_path):
            tiles, data, nav_hit, per_z = nav_on(nav_path, r["_main"], strip)
            total = sum(poly_area_xy(p["verts"]) for t in tiles for p in t["polys"] if not p["offmesh"])
            hit_area = sum(poly_area_xy(p["verts"]) for p in nav_hit)
            entry["nav_polys_disabled"] = len(nav_hit)
            entry["nav_area_share"] = round(hit_area / total, 3) if total else 0
            entry["nav_polys_by_z"] = {str(k): v for k, v in per_z.items()}
            print(f"{'':14s} nav: {len(nav_hit)} polys on stripped sheets "
                  f"({entry['nav_area_share']*100:.1f}% of walkable area)"
                  + (f", by z {dict(per_z)} -> flag PathingDisabled" if nav_hit else ""))
        if stripped:
            print(f"{'':14s} remove {len(stripped)} of {r['main_tris']} main-mesh triangles")

        if a.apply and stripped:
            m = r["_map"]
            orig = list(m.indices)
            m.indices = [i for t in range(m.tri_count) if t not in stripped
                         for i in orig[3 * t:3 * t + 3]]
            for rel in (f"base/{zone}.map", f"legacy/base/{zone}.map"):
                p = os.path.join(a.maps, rel)
                if not os.path.exists(p):
                    continue
                src = os.path.join(a.maps, "unstripped", "base", f"{zone}.map")
                if rel.startswith("legacy") and not _same(p, src if os.path.exists(src) else os.path.join(a.maps, "base", f"{zone}.map")):
                    print(f"{'':14s} {rel} differs from base/{zone}.map; left alone, check it by hand")
                    continue
                backup(p, a.maps, rel)
                write_map(m, p, original_indices=orig)
                print(f"{'':14s} wrote {rel}")
            if nav_hit:
                for p_ in nav_hit:
                    set_flags(data, p_, PATHING_DISABLED)
                for rel in (f"nav/{zone}.nav", f"legacy/nav/{zone}.nav"):
                    p = os.path.join(a.maps, rel)
                    if not os.path.exists(p):
                        continue
                    if rel.startswith("legacy") and not _same(p, os.path.join(a.maps, "unstripped", "nav", f"{zone}.nav")):
                        print(f"{'':14s} {rel} differs from nav/{zone}.nav; left alone, check it by hand")
                        continue
                    backup(p, a.maps, rel)
                    write_nav(data, p)
                    print(f"{'':14s} wrote {rel}")
            _verify(zone, a.maps, r["main_tris"] - len(stripped), m.tail)
        report.append(entry)

    print()
    hits = [e for e in report if e.get("removed_tris")]
    print(f"{len(report)} zones scanned; {len(hits)} with sheets to strip:")
    for e in hits:
        print(f"  {e['zone']:14s} {e['removed_tris']:5d} triangles"
              + (f", {e['nav_polys_disabled']} nav polys" if e.get("nav_polys_disabled") else ""))
    if a.json:
        with open(a.json, "w") as f:
            json.dump(report, f, indent=1)
    if not a.apply and hits:
        print("dry run: nothing written (pass --apply)")


def _pct(v):
    return "-" if v is None else f"{v*100:.0f}%"


def _same(p, q):
    if not os.path.exists(q):
        return False
    with open(p, "rb") as f1, open(q, "rb") as f2:
        return f1.read() == f2.read()


def _verify(zone, maps_dir, want_tris, tail):
    m = read_map(os.path.join(maps_dir, "base", f"{zone}.map"))
    if m.tri_count != want_tris or m.tail != tail:
        raise SystemExit(f"{zone}: written map doesn't read back as expected")
    t = parse_tail(m)
    if t["_end"] != t["_len"]:
        raise SystemExit(f"{zone}: written map's tail doesn't parse to the end")


if __name__ == "__main__":
    main()
