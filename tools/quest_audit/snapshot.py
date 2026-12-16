#!/usr/bin/env python3
"""Copies the world-content tables the audit needs into a local SQLite file.

    snapshot.py            build .cache/world.sqlite if it isn't there
    snapshot.py --refresh  read the database again

Audit agents query this copy, so they can never change or slow down the live database. Only game
content is copied: no accounts, characters, guilds, logs or login tables. The reads go through
db_source.CLIENT, whose session is READ ONLY.
"""
import argparse
import os
import re
import sqlite3
import subprocess
import time

import db_source

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
PATH = os.path.join(HERE, ".cache", "world.sqlite")

TABLES = """npc_types spawn2 spawnentry spawngroup spawn2_disabled spawn_conditions spawn_condition_values
spawn_events grid grid_entries loottable loottable_entries lootdrop lootdrop_entries global_loot merchantlist
ground_spawns object forage fishing tradeskill_recipe tradeskill_recipe_entries items books starting_items
spells_new faction_list faction_list_mod npc_faction npc_faction_entries npc_emotes doors zone_points
trilogy_zone_points trilogy_zone_line_nodes trilogy_item_models trilogy_model_map zone start_zones tasks
task_activities pets horses rule_values content_flags""".split()

INDEXES = """npc_types(loottable_id) npc_types(merchant_id) npc_types(name) spawn2(spawngroupID) spawn2(zone)
spawnentry(spawngroupID) spawnentry(npcID) spawn2_disabled(spawn2_id) grid(zoneid,id) grid_entries(zoneid,gridid)
loottable_entries(loottable_id) loottable_entries(lootdrop_id) lootdrop_entries(lootdrop_id)
lootdrop_entries(item_id) merchantlist(merchantid) merchantlist(item) ground_spawns(item) forage(Itemid)
fishing(Itemid) tradeskill_recipe_entries(recipe_id) tradeskill_recipe_entries(item_id) items(Name)
npc_faction_entries(npc_faction_id) doors(zone) starting_items(item_id) books(name)""".split()

UNESCAPE = {"\\n": "\n", "\\t": "\t", "\\\\": "\\", "\\0": ""}


def cell(text):
    if text == "NULL":
        return None
    return re.sub(r"\\[nt0\\]", lambda m: UNESCAPE[m.group(0)], text) if "\\" in text else text


def build(path=PATH):
    tmp = path + ".tmp"
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if os.path.exists(tmp):
        os.remove(tmp)
    con = sqlite3.connect(tmp)
    for t in TABLES:
        cols = [(r[0], r[1]) for r in db_source.run_select(ROOT, "DESCRIBE `%s`" % t)]
        affinity = lambda ty: ("INTEGER" if re.search(r"int", ty) else "REAL" if re.search(r"float|double|decimal", ty) else "TEXT")
        con.execute('CREATE TABLE "%s" (%s)' % (t, ", ".join('"%s" %s' % (c, affinity(ty)) for c, ty in cols)))
        p = subprocess.Popen(["docker", "compose", "exec", "-T", "db", "sh", "-c", db_source.CLIENT + " --quick"],
                             stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, cwd=ROOT)
        p.stdin.write(("SELECT * FROM `%s`" % t).encode())
        p.stdin.close()
        n, insert = 0, 'INSERT INTO "%s" VALUES (%s)' % (t, ",".join("?" * len(cols)))

        def rows():
            nonlocal n
            for line in p.stdout:
                r = [cell(c) for c in line.decode("utf8", "replace").rstrip("\n").split("\t")]
                if len(r) != len(cols):
                    raise RuntimeError("%s: %d columns, expected %d" % (t, len(r), len(cols)))
                n += 1
                yield r
        con.executemany(insert, rows())
        err = p.stderr.read().decode("utf8", "replace")
        if p.wait():
            raise RuntimeError("%s: %s" % (t, err.strip()))
        print("%-28s %8d" % (t, n))
    for i, spec in enumerate(INDEXES):
        con.execute("CREATE INDEX ix%d ON %s" % (i, spec))
    con.execute("CREATE TABLE _meta (key TEXT, value TEXT)")
    con.execute("INSERT INTO _meta VALUES ('taken', ?)", (time.strftime("%Y-%m-%d %H:%M"),))
    con.commit()
    con.close()
    os.replace(tmp, path)


def connect(path=PATH):
    """Read-only connection to the snapshot."""
    if not os.path.exists(path):
        build(path)
    con = sqlite3.connect("file:%s?mode=ro" % path, uri=True)
    con.row_factory = sqlite3.Row
    return con


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--refresh", action="store_true")
    if ap.parse_args().refresh or not os.path.exists(PATH):
        build()
    print(PATH, "%.0f MB" % (os.path.getsize(PATH) / 1e6))
