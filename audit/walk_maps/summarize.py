"""Collect navcheck's results into zones.csv (one line per zone) and details.json (holes and NPCs, by zone).

    python3 summarize.py <db.sqlite> <measured folder> [<measured after a default rebuild>]
"""
import csv
import glob
import json
import os
import sqlite3
import sys

here = os.path.dirname(os.path.abspath(__file__))
db = sqlite3.connect(f"file:{sys.argv[1]}?mode=ro", uri=True)
info = {r[0].lower(): r[1:] for r in db.execute("select short_name,long_name,expansion from zone where version=0")}


def read(folder):
    out = {}
    for p in glob.glob(folder + "/*.json"):
        with open(p) as f:
            out[os.path.basename(p)[:-5]] = json.load(f)
    return out


now, then = read(sys.argv[2]), read(sys.argv[3]) if len(sys.argv) > 3 else {}
rows, details = [], {}
# Picked by hand from the numbers and the pictures: a real fault that many NPCs meet. README.md says why, zone by zone.
FIX = "highpass firiona trakanon rivervale steamfont dalnir paw akanon swampofnohope airplane".split()
UNKNOWN = "kedge powater nedaria".split()  # nobody there stands on ground
for z, d in now.items():
    name, era = info.get(z, ("", ""))
    row = dict(zone=z, name=name, expansion=era, verdict="not judged")
    if "error" in d:
        rows.append(dict(row, problem=d["error"]))
        continue
    s, g, w, b = d["spawns"], d["patrols"], d["wander"], d["built"]
    row.update(
        problem="", open_ground=d["open_ground"], uncovered_pct=d["hole_pct"], big_holes=d["big_holes"],
        cut_off_pct=round(d["cut_pct"] - d["cut_empty_pct"], 3), cut_off_without_npcs_pct=d["cut_empty_pct"], crumbs=d["crumbs"],
        spawns=s["all"], spawns_judged=s["judged"], spawns_no_map=s["none"], spawns_map_too_far=s["far"], spawns_cut_off=s["island"],
        spawns_on_cliff_or_prop=s["odd"], spawns_no_floor=s["no_floor"], spawns_in_water=s["in_water"], spawns_fly_swim_boat=s["fly_swim_boat"],
        patrol_stretches=g["stretches"], patrol_no_way=g["no_way"], patrol_partly=g["partly"], patrol_through_ground_or_off_edge=g["through_or_off"],
        patrol_map_at_fault=g["fault"], patrol_npcs_hurt_by_map=g["fault_users"],
        wanderers=w["npcs"], wander_no_way_pct=w["no_way_pct"], wander_through_ground_or_off_edge_pct=w["through_pct"],
        wander_no_ground_pct=w["no_ground_pct"], wander_water_pct=w["water_pct"], wander_npcs_over_5pct=w["bad_npcs"],
        wander_npcs_hurt_by_map=w["fault_npcs"])
    row.update({"wander_" + k: v for k, v in d["why_wander"].items()})
    row.update(tile=b["tile"], tiles=b["tiles"], tiles_missing=b["missing_tiles"], polygons=b["polys"], connections=b["connections"],
               disabled=b["disabled"], parts=b["parts"], settings=" / ".join(b["settings"]))
    t = then.get(z)
    if t and "error" not in t:
        key = lambda d: {(x[0], x[1]) for x in d["patrols"]["list"]}
        ids = lambda d: {x[0] for x in d["spawns"]["list"]}
        row.update(rebuilt_patrol_mended=len(key(d) - key(t)), rebuilt_patrol_broken=len(key(t) - key(d)),
                   rebuilt_spawns_mended=len(ids(d) - ids(t)), rebuilt_spawns_broken=len(ids(t) - ids(d)),
                   rebuilt_wander_no_way_pct=t["wander"]["no_way_pct"], rebuilt_through_pct=t["wander"]["through_pct"],
                   rebuilt_patrol_through=t["patrols"]["through_or_off"], rebuilt_big_holes=t["big_holes"], rebuilt_uncovered_pct=t["hole_pct"])
    hurt = s["none"] + s["far"] + s["island"] + g["fault"] + w["fault_npcs"]
    row["verdict"] = "needs fixing" if z in FIX else "not judged" if z in UNKNOWN else "later era" if int(era or 0) > 2 else "minor" if hurt else "fine"
    rows.append(row)
    details[z] = dict(
        holes=[h for h in d["holes"] if h["npcs"] or not h["cut_off"]],
        spawns=[x for x in s["list"]], patrols=[x for x in g["list"]], wander=[x for x in w["list"]])
rows.sort(key=lambda r: (r["expansion"] if r["expansion"] != "" else 99, r["zone"]))
fields = list(max(rows, key=len))
with open(here + "/zones.csv", "w", newline="") as f:
    c = csv.DictWriter(f, fields)
    c.writeheader()
    c.writerows(rows)
with open(here + "/details.json", "w") as f:
    f.write("{\n" + ",\n".join(f'"{z}":' + json.dumps(details[z], separators=(",", ":")) for z in sorted(details)) + "\n}\n")
print(len(rows), "zones")
