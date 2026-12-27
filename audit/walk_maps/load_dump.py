"""Read the few tables this audit needs out of a shareable SQL dump into a small SQLite file.

    python3 load_dump.py <dump.sql> <out.sqlite>

No database server is touched.
"""
import os
import re
import sqlite3
import sys

TABLES = {"spawn2", "spawngroup", "spawnentry", "grid", "grid_entries", "npc_types", "zone", "rule_values",
          "spawn2_disabled", "content_flags", "horses", "spawn_conditions", "spawn_condition_values"}
TOKEN = re.compile(r"'((?:[^'\\]|\\.|'')*)'|([^,()'\s]+)|([(),])", re.S)
ESC = {"n": "\n", "r": "\r", "0": "\0", "t": "\t", "Z": "\x1a"}


def rows(text):
    row = None
    for m in TOKEN.finditer(text):
        s, w, p = m.groups()
        if p == "(":
            row = []
        elif p == ")":
            yield row
            row = None
        elif p == ",":
            pass
        elif w is not None:
            if w == ";" or row is None:
                continue
            row.append(None if w == "NULL" else float(w) if re.search(r"[.eE]", w) else int(w))
        else:
            row.append(re.sub(r"\\(.)|''", lambda k: ESC.get(k.group(1), k.group(1)) if k.group(1) else "'", s, flags=re.S))


def main(dump, out):
    if os.path.exists(out):
        os.remove(out)
    db = sqlite3.connect(out)
    cols, table, insert = {}, None, None
    with open(dump, encoding="latin-1", newline="") as f:
        for line in f:
            if insert:
                buf.append(line)
                if line.rstrip().endswith(");"):
                    flush(db, insert, cols, "".join(buf))
                    insert = None
                continue
            if line.startswith("CREATE TABLE `"):
                table = line.split("`")[1]
                if table in TABLES:
                    cols[table] = []
                else:
                    table = None
            elif table and line.startswith("  `"):
                cols[table].append(line.split("`")[1])
            elif line.startswith(")"):
                table = None
            elif line.startswith("INSERT INTO `"):
                t = line.split("`")[1]
                if t in TABLES:
                    insert, buf = t, [line]
                    if line.rstrip().endswith(");"):
                        flush(db, insert, cols, line)
                        insert = None
    db.commit()
    have = {r[0] for r in db.execute("select name from sqlite_master")}
    for t in sorted(have):
        print(t, db.execute(f'select count(*) from "{t}"').fetchone()[0])


def flush(db, t, cols, text):
    head = text.index("VALUES") + 6
    c = cols[t]
    db.execute(f'create table if not exists "{t}" (' + ",".join(f'"{x}"' for x in c) + ")")
    q = f'insert into "{t}" values (' + ",".join("?" * len(c)) + ")"
    db.executemany(q, rows(text[head:]))


main(*sys.argv[1:3])
