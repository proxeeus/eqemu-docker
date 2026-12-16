#!/usr/bin/env python3
"""Evidence lookups for quest auditors. Reads the snapshot, the scripts and the source; changes nothing.

    q.py npc  <id | name> [zone]     does it spawn, where, how, what blocks it
    q.py item <id | name>            stats, obtainable or not, and every source with its ids
    q.py uses <item id>              scripts that take or give the item
    q.py faction <id | name>         faction_list row(s)
    q.py npcfaction <npc id>         the NPC's own faction and its hits
    q.py script <zone/file.pl>       indexer's view: NPCs, events, hand-ins, lint
    q.py api  <name>                 where the server registers a quest API or event name
    q.py wiki <page>                 text of a P99 wiki page (quest, item, NPC, zone, faction)
    q.py wikifind <text>             wiki pages whose title contains the text
    q.py grid <zone> <grid id>       grid and its waypoints
    q.py doors <zone>                locked, keyed and teleporting doors
    q.py sql  "<SELECT ...>"         any SELECT on the snapshot (SQLite syntax; same tables as the server)
"""
import json
import os
import re
import sys

import evidence
import snapshot
import wiki_source
from build_manifest import ROOT


def wiki_text(w, page):
    name = w.b.wiki.resolve(page.replace(" ", "_")) or w.b.wiki.resolve(page)
    if not name:
        return None
    t = wiki_source.plain(wiki_source.to_text(w.b.wiki.pages[name]["body"]))
    t = t.replace("\x04", "## ").replace("\x05", "[checklist]")
    t = re.sub(r'^id="mw-content-text"[^\n]*\n', "", t)
    return re.sub(r"(?s)^Project 1999 Auction Tracker.*?ADMIN \(Last \d+ Recorded Auctions\)\n(?=(?!Date Seller|.*\d{4}-\d\d-\d\d|Project 1999|.*Avg|Warning:|\? ±))",
                  "", t)


def rows(cur, limit=200):
    names = [d[0] for d in cur.description]
    out = ["\t".join(names)]
    for k, r in enumerate(cur):
        if k == limit:
            out.append("... more rows; narrow the query")
            break
        out.append("\t".join("NULL" if v is None else str(v) for v in r))
    return "\n".join(out)


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    cmd, arg = sys.argv[1], sys.argv[2]
    if cmd == "api":
        pat = re.compile(r'(?:package\.add|\.def|luabind::def)\("%s"|"%s"' % (re.escape(arg), re.escape(arg)), re.I)
        hits = []
        for d, files in ((os.path.join(ROOT, "server", "zone"), r"(perl_|lua_|embparser).*\.cpp$"),
                         (os.path.join(ROOT, "content", "plugins"), r".*\.pl$"), (os.path.join(ROOT, "content", "lua_modules"), r".*\.lua$")):
            for f in sorted(os.listdir(d)):
                if re.match(files, f):
                    with open(os.path.join(d, f), encoding="utf8", errors="replace") as fh:
                        for n, line in enumerate(fh, 1):
                            if pat.search(line) or (not d.endswith("zone") and re.search(r"(sub|function)\s+[\w.:]*\b%s\b" % re.escape(arg), line, re.I)):
                                hits.append("%s:%d %s" % (os.path.relpath(os.path.join(d, f), ROOT), n, line.strip()[:140]))
        print("\n".join(hits[:30]) or "%s: not registered anywhere, a call to it fails" % arg)
        return
    if cmd == "sql":
        if not re.match(r"\s*(select|with|pragma table_info)\b", arg, re.I):
            sys.exit("SELECT only")
        print(rows(snapshot.connect().execute(arg)))
        return
    w = evidence.load()
    if cmd == "npc":
        ids = w.find_npcs(arg)
        zone = sys.argv[3] if len(sys.argv) > 3 else None
        ids.sort(key=lambda i: (i not in w.alive, not any(r["zone"] == zone for r in w.spawns.get(i, [])), i))
        print("\n".join(w.npc_text(i, zone) for i in ids[:12]) or "no NPC called %r in npc_types" % arg)
        if len(ids) > 12:
            print("... %d more NPCs with this name" % (len(ids) - 12))
    elif cmd == "item":
        ids = sorted(w.find_items(arg), key=lambda i: (i not in w.have, i))
        for i in ids[:12]:
            print(w.item_stats(i) + "\n" + w.item_text(i, 12))
        if not ids:
            near = w.con.execute("SELECT id, Name FROM items WHERE Name LIKE ? LIMIT 15", ("%" + arg + "%",)).fetchall()
            print("no item called %r. Similar: %s" % (arg, ", ".join("%s (%d)" % (r["Name"], r["id"]) for r in near) or "none"))
    elif cmd == "uses":
        i = int(arg)
        print("taken by: " + (", ".join("%s:%d x%d" % x for x in w.handin_by.get(i, [])) or "no script"))
        print("given by: " + (", ".join("%s:%d (%s)" % (g["path"], g["line"], g["how"]) for g in w.given_by.get(i, [])) or "no script"))
    elif cmd == "faction":
        ids = [int(arg)] if arg.isdigit() else w.b.factions_by_name.get(evidence.norm(arg), [])
        for i in ids:
            f = w.factions.get(i)
            mods = w.con.execute("SELECT mod, mod_name FROM faction_list_mod WHERE faction_id = ?", (i,)).fetchall()
            print("%s (faction %d) base %s mods %s" % (f["name"], i, f["base"], " ".join("%s:%+d" % (m["mod_name"], m["mod"]) for m in mods))
                  if f else "faction %d NOT IN faction_list" % i)
        if not ids:
            print("no faction called %r" % arg)
    elif cmd == "npcfaction":
        n = w.npcs[int(arg)]
        print(rows(w.con.execute("""SELECT f.id npc_faction_id, f.name, f.primaryfaction, l.name primary_name, e.faction_id, x.name hit, e.value, e.npc_value
            FROM npc_faction f LEFT JOIN faction_list l ON l.id = f.primaryfaction LEFT JOIN npc_faction_entries e ON e.npc_faction_id = f.id
            LEFT JOIN faction_list x ON x.id = e.faction_id WHERE f.id = ?""", (n["npc_faction_id"],))))
    elif cmd == "script":
        s = w.scripts.get(arg.replace("content/quests/", ""))
        if not s:
            sys.exit("no such script; the path is <zone>/<file>")
        print(json.dumps({k: s[k] for k in ("path", "kind", "events", "triggers", "refs", "api_calls", "handins")}, indent=1, default=sorted)[:12000])
        print("\n".join(w.npc_text(i, s["folder"]) for i in w.script_npcs(s["path"])) or "no NPC uses it")
        print("lint: " + ("; ".join(w.lint(s["path"])) or "nothing"))
    elif cmd == "wiki":
        print(wiki_text(w, arg) or "no wiki page %r; try wikifind" % arg)
    elif cmd == "wikifind":
        t = arg.lower().replace(" ", "_")
        print("\n".join("%s [%s]" % (p, w.b.wiki.kind.get(p)) for p in sorted(w.b.wiki.pages) if t in p.lower())[:4000])
    elif cmd == "grid":
        z = w.zones[arg]["zoneidnumber"]
        print(rows(w.con.execute("SELECT * FROM grid WHERE zoneid = ? AND id = ?", (z, int(sys.argv[3])))))
        print(rows(w.con.execute("SELECT * FROM grid_entries WHERE zoneid = ? AND gridid = ? ORDER BY number", (z, int(sys.argv[3])))))
    elif cmd == "doors":
        print(rows(w.con.execute("""SELECT id, doorid, name, round(pos_x) x, round(pos_y) y, round(pos_z) z, opentype, guild, lockpick, keyitem,
            triggerdoor, dest_zone, round(dest_x) dx, round(dest_y) dy FROM doors WHERE zone = ? AND version = 0
            AND (keyitem OR lockpick OR guild OR (dest_zone <> 'NONE' AND dest_zone <> ''))""", (arg,))))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
