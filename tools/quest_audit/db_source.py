"""Read-only snapshot of the few database tables the index needs.

Runs SELECTs through the db container's own client as the game user, inside a session that is set
to READ ONLY, so MariaDB itself rejects any write. The password never leaves the container.
"""
import hashlib
import json
import os
import re
import subprocess

QUERIES = {
    "zones": ("zoneidnumber short_name long_name expansion version min_status",
              "SELECT zoneidnumber, short_name, long_name, expansion, version, min_status FROM zone "
              "ORDER BY zoneidnumber, version, id"),
    "npcs": ("id name level merchant_id npc_faction_id",
             "SELECT id, name, level, merchant_id, npc_faction_id FROM npc_types ORDER BY id"),
    "spawns": ("spawn2_id zone npc_id grid",
               "SELECT s.id, LOWER(s.zone), e.npcID, s.pathgrid FROM spawn2 s "
               "JOIN spawnentry e ON e.spawngroupID = s.spawngroupID ORDER BY s.id, e.npcID"),
    "items": ("id name", "SELECT id, Name FROM items ORDER BY id"),
    "factions": ("id name", "SELECT id, name FROM faction_list ORDER BY id"),
}

CLIENT = ('MYSQL_PWD="$MARIADB_PASSWORD" exec mariadb -u"$MARIADB_USER" --batch --skip-column-names '
          '--default-character-set=utf8mb4 '
          '--init-command="SET SESSION TRANSACTION READ ONLY" "$MARIADB_DATABASE"')


def run_select(root, sql):
    if not re.match(r"\s*(SELECT|SHOW|DESCRIBE)\b", sql, re.I) or ";" in sql.rstrip().rstrip(";"):
        raise ValueError("only single SELECT/SHOW/DESCRIBE statements are allowed")
    p = subprocess.run(["docker", "compose", "exec", "-T", "db", "sh", "-c", CLIENT],
                       input=sql.encode(), cwd=root, capture_output=True)
    if p.returncode:
        raise RuntimeError("database query failed: " + p.stderr.decode("utf8", "replace").strip())
    unesc = {"\\n": "\n", "\\t": "\t", "\\\\": "\\", "\\0": ""}
    return [[re.sub(r"\\[nt0\\]", lambda m: unesc[m.group(0)], c) for c in line.split("\t")]
            for line in p.stdout.decode("utf8", "replace").split("\n") if line]


def load(root, cache_dir, refresh=False):
    path = os.path.join(cache_dir, "db_snapshot.json")
    if refresh or not os.path.exists(path):
        data = {}
        for name, (cols, sql) in QUERIES.items():
            cols = cols.split()
            rows = run_select(root, sql)
            bad = [r for r in rows if len(r) != len(cols)]
            if bad:
                raise RuntimeError("%s: unexpected column count in %r" % (name, bad[0]))
            data[name] = [dict(zip(cols, r)) for r in rows]
        os.makedirs(cache_dir, exist_ok=True)
        with open(path, "w") as f:
            json.dump(data, f)
    with open(path, "rb") as f:
        raw = f.read()
    return json.loads(raw), hashlib.sha256(raw).hexdigest()[:16]
