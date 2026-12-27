"""Write one text file per zone with its NPCs, wander areas and patrols, for navcheck.

    python3 npc_lists.py <db.sqlite> <out folder>

S spawn2-id kind grid x y z dist minx maxx miny maxy name    kind: 0 walks, 1 flies, 2 water only, 3 boat
G grid type kind users name, then its waypoints: W x y z     name: the NPC that walks it
A spawn is judged by the NPC it brings most often.
"""
import os
import sqlite3
import sys

BOATS = {72, 73, 114, 141}

db = sqlite3.connect(f"file:{sys.argv[1]}?mode=ro", uri=True)
out = sys.argv[2]
os.makedirs(out, exist_ok=True)

npc = {r[0]: r[1:] for r in db.execute("select id,name,race,flymode,underwater,walkspeed,runspeed from npc_types")}
entries = {}
for g, n, c in db.execute("select spawngroupID,npcID,chance from spawnentry order by chance desc, npcID"):
    entries.setdefault(g, []).append(n)
off = {r[0] for r in db.execute("select spawn2_id from spawn2_disabled where disabled=1")}
zone_id = dict(db.execute("select short_name,zoneidnumber from zone where version=0"))
types = {(z, g): t for g, z, t in db.execute("select id,zoneid,type from grid")}
points = {}
for z, g, x, y, h in db.execute("select zoneid,gridid,x,y,z from grid_entries order by zoneid,gridid,number"):
    points.setdefault((z, g), []).append((x, y, h))


def kind(n):
    name, race, fly, under, walk, run = npc[n]
    return 3 if race in BOATS else 2 if under else 1 if fly == 1 else 0


zones, empty = {}, 0
for i, g, z, x, y, h, grid, dist, ax, ix, ay, iy in db.execute(
        """select s.id,s.spawngroupID,lower(s.zone),s.x,s.y,s.z,s.pathgrid,coalesce(g.dist,0),
                  coalesce(g.max_x,0),coalesce(g.min_x,0),coalesce(g.max_y,0),coalesce(g.min_y,0)
           from spawn2 s left join spawngroup g on g.id=s.spawngroupID order by s.id"""):
    who = [n for n in entries.get(g, []) if n in npc]
    if not who or i in off:
        empty += 1
        continue
    zones.setdefault(z, []).append((i, kind(who[0]), grid, x, y, h, dist, ix, ax, iy, ay, npc[who[0]][0]))

for z, rows in zones.items():
    with open(f"{out}/{z}.txt", "w") as f:
        walkers = {}
        for r in rows:
            f.write("S %d %d %d %f %f %f %f %f %f %f %f %s\n" % r)
            if r[2] > 0 and r[6] <= 0:      # a wander area goes before a patrol
                walkers.setdefault(r[2], []).append(r)
        for g, rs in sorted(walkers.items()):
            key = (zone_id.get(z), g)
            if key not in points:
                continue
            # one that walks decides; a patrol only used by others is left alone
            f.write("G %d %d %d %d %s\n" % (g, types.get(key, 0), min(r[1] for r in rs), len(rs), min(rs, key=lambda r: r[1])[11]))
            for p in points[key]:
                f.write("W %f %f %f\n" % p)
print(len(zones), "zones,", empty, "spawns without an NPC or switched off")
