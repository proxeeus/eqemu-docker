#!/usr/bin/env python3
"""Writes the dossiers the auditors read: wiki text, scripts, NPC and item evidence for a few quests each.

    dossier.py --all           every zone, into .cache/dossiers/<zone>.<part>.md, and plan.json
    dossier.py --zone qeynos   one zone

A part holds up to MAX_QUESTS quests and about MAX_CHARS characters, so that one auditor can read all of it.
Quests that share a script stay together where possible.
"""
import argparse
import glob
import json
import os
import re

import evidence
import q as lookup
from build_manifest import AUDIT, CACHE

OUT = os.path.join(CACHE, "dossiers")
MAX_QUESTS, MAX_CHARS = 14, 190000
MAX_SCRIPT, MAX_WIKI = 26000, 45000


def load_manifests():
    out = {}
    for f in sorted(glob.glob(os.path.join(AUDIT, "manifests", "*.json"))):
        with open(f) as fh:
            m = json.load(fh)
        out[m["zone"]] = m
    return out


class Dossier:
    def __init__(self, w):
        self.w = w

    def twin(self, f):
        """Note for a faction that no NPC has: changing it has no effect anyone notices."""
        name = re.sub(r"[^a-z]", "", w_name.lower()) if (w_name := self.w.factions.get(f, {}).get("name")) else ""
        near = [i for i, r in self.w.factions.items() if i != f and i in self.w.own_factions and name
                and (name in re.sub(r"[^a-z]", "", r["name"].lower()) or re.sub(r"[^a-z]", "", r["name"].lower()) in name)]
        return " (NO NPC HAS THIS FACTION%s)" % ("; used by NPCs: " + ", ".join("%d %s" % (i, self.w.factions[i]["name"]) for i in near[:3]) if near else "")

    def script_paths(self, q):
        if q["id"].startswith("repo:"):
            return [q["script"]]
        p = [s["path"] for s in q["scripts"]]
        for k in ("npc_scripts_without_this_quest", "same_npc_other_zones"):
            for x in q.get(k, []):
                x = x if isinstance(x, str) else x.get("path", "")
                if x in self.w.scripts and x not in p:
                    p.append(x)
        return p[:14]

    def quest(self, q):
        """(text, script paths, npc ids, item ids) for one quest."""
        w, paths = self.w, self.script_paths(q)
        npcs, items = [], []
        o = ["\n\n# QUEST %s" % q["id"], "title: %s | bucket: %s | era: %s%s" % (
            q["title"], q["bucket"], q["era"], " | chain: %s" % q["chain"] if q.get("chain") else "")]
        if q["id"].startswith("wiki:"):
            o.append("start: %s | other zones: %s | classes: %s | level: %s | faction: %s" % (
                ", ".join(q["start_zones"]), ", ".join(q["secondary_zones"]) or "-", q["classes"], q["min_level_text"], q["required_faction"]))
            if q.get("flags"):
                o.append("wiki category: " + ", ".join(q["flags"]))
            if q["items_in_no_matched_handin"]:
                o.append("wiki items that no matched hand-in uses (a hint, often harmless): " + ", ".join(q["items_in_no_matched_handin"]))
            if q.get("npcs_not_in_database"):
                o.append("wiki NPC names not in npc_types: " + ", ".join(map(str, q["npcs_not_in_database"])))
            t = lookup.wiki_text(w, q["wiki_page"]) or "(page not found)"
            o += ["", "## Wiki text", t[:MAX_WIKI] + ("\n[cut; the rest: q.py wiki %s]" % q["wiki_page"] if len(t) > MAX_WIKI else "")]
            for n in q["npcs"]:
                ids = w.find_npcs(n["name"])
                ids.sort(key=lambda i: (i not in w.alive, not any(r["zone"] in q["start_zones"] + q["secondary_zones"] for r in w.spawns.get(i, [])), i))
                npcs += ids[:3]
            for e in q["required_items"] + q["reward_items"]:
                items += sorted(e["db_ids"], key=lambda i: (i not in w.have, i))[:3]
            names = [e["name"] for e in q["required_items"] + q["reward_items"] if not e["db_ids"]]
            if names:
                o.append("\nwiki items with no item of that name in the database: " + ", ".join(names))
            if q["faction_hits"]:
                o.append("\nwiki factions: " + ", ".join("%s %s%s%s" % (f["name"], f["change"], " %s" % f["amount"] if f["amount"] else "",
                         " [%s]" % "/".join(map(str, f["db_ids"])) if f["db_ids"] else " [NOT IN faction_list]") for f in q["faction_hits"]))
        else:
            o.append("reason: %s | wiki page of the NPC: %s | wiki quests that cover its other hand-ins: %s%s" % (
                q["match"]["reason"], q["wiki_npc_page"], ", ".join(q["wiki_quests_for_other_handins"]) or "-",
                " | no reward is on the wiki (later era or custom?)" if q["maybe_post_velious"] else ""))
            if q["handins"]:
                o.append("hand-ins to judge (the rest of the script belongs to wiki quests): lines " + ", ".join(str(h["line"]) for h in q["handins"]))
        o.append("\nscripts: " + (", ".join(paths) or "NONE FOUND"))
        for p in paths:
            s = w.scripts[p]
            npcs += w.script_npcs(p)[:6] + s["refs"].get("npc_ids", [])[:20]
            for h in s["handins"]:
                items += [i["id"] for i in h["required_items"] + h["gives"]["items"]]
            items += s["refs"].get("item_ids", [])
        return "\n".join(o), paths, list(dict.fromkeys(npcs)), list(dict.fromkeys(items))

    def script(self, p):
        w, s = self.w, self.w.scripts[p]
        with open(os.path.join(evidence.QUESTS, p), "rb") as f:
            lines = f.read().decode("utf8", "replace").replace("\r\n", "\n").rstrip("\n").split("\n")
        body = "\n".join("%d\t%s" % (n, x[:1200]) for n, x in enumerate(lines, 1))
        if len(body) > MAX_SCRIPT:
            body = body[:MAX_SCRIPT] + "\n[cut; read content/quests/%s]" % p
        ids = w.script_npcs(p)
        out = ["\n### content/quests/%s (%s)" % (p, s["kind"]),
               "NPCs: " + (", ".join(w.npc_label(i) for i in ids[:8]) or "none in this zone uses this name") + (" ..." if len(ids) > 8 else "")]
        lint = w.lint(p)
        if lint:
            out.append("LINT: " + "; ".join(lint))
        fac = sorted(s["refs"].get("faction_ids", []))
        if fac:
            out.append("factions: " + ", ".join("%d %s%s" % (f, w.factions[f]["name"] if f in w.factions else "NOT IN faction_list",
                                                                  "" if f in w.own_factions else self.twin(f)) for f in fac))
        grids = [g for g in s["refs"].get("grid_ids", []) if g]
        if grids and s["folder"] in w.zones:
            z = w.zones[s["folder"]]["zoneidnumber"]
            for g in grids:
                n = w.con.execute("SELECT COUNT(*) FROM grid_entries WHERE zoneid = ? AND gridid = ?", (z, g)).fetchone()[0]
                out.append("grid %d: %s" % (g, "%d waypoints" % n if n else "NO ROWS in grid_entries for zone %d" % z))
        return "\n".join(out + ["```" + s["lang"], body, "```"])

    def zone_check(self, m):
        """What belongs to no quest: scripts with lint, keyed doors, quests of other zones that pass through."""
        w, used = self.w, {p for q in m["quests"] for p in self.script_paths(q)}
        o, full = ["\n\n# ZONE CHECK (for zone_issues)"], []
        for s in m["scripts"]:
            lint = [x for x in w.lint(s["path"]) if x not in ("generic_tome_handins", "npc_never_spawns", "file_name_case_differs")]
            real = [x for x in lint if not x.startswith(("can't run", "no NPC in this zone", "npc_not_in"))]
            if s["path"] in used or not lint and s["kind"] not in ("scripted_event", "encounter", "dialogue"):
                continue
            o.append("%s (%s): %s" % (s["path"], s["kind"], "; ".join(lint) or "no lint"))
            if real or not m["quests"] and s["kind"] in ("scripted_event", "encounter", "dialogue"):
                full.append(s["path"])
        o[1:] = o[1:90] + (["... %d more" % (len(o) - 90)] if len(o) > 90 else [])
        keyed = w.con.execute("SELECT id, name, keyitem, lockpick FROM doors WHERE zone = ? AND version = 0 AND keyitem > 0", (m["zone"],)).fetchall()
        for r in keyed[:25]:
            o.append("door %d %s needs key %s: %s" % (r["id"], r["name"], w.item_label(r["keyitem"]),
                                                      "obtainable" if r["keyitem"] in w.have else "KEY NOT OBTAINABLE"))
        if m["quests_from_other_zones"]:
            o.append("quests that start elsewhere and pass through (audited there): " + ", ".join(q["id"] for q in m["quests_from_other_zones"]))
        size = 0
        for p in full:
            t = self.script(p)
            size += len(t)
            if size > 60000:
                o.append("[%s and later ones left out; read content/quests]" % p)
                break
            o.append(t)
        return "\n".join(o)

    def part(self, zone, number, total, chosen):
        w = self.w
        o = ["# Dossier %s part %d of %d (%s)" % (zone, number, total, w.zones.get(zone, {}).get("long_name")),
             "Quests: " + (", ".join(c[0]["id"] for c in chosen) or "none start here; only zone_issues"), "Write: audit/results/%s.%d.json" % (zone, number)]
        o += [c[1] for c in chosen]
        paths = list(dict.fromkeys(p for c in chosen for p in c[2]))
        npcs = list(dict.fromkeys(n for c in chosen for n in c[3]))
        items = list(dict.fromkeys(i for c in chosen for i in c[4]))
        o.append("\n\n# SCRIPTS")
        o += [self.script(p) for p in paths]
        o.append("\n\n# NPC EVIDENCE")
        o += [w.npc_text(n, zone, 3) for n in npcs]
        o.append("\n\n# ITEM EVIDENCE ('+' a source that works, '-' one that can't)")
        for i in items:
            o.append(w.item_stats(i) if i in w.items else "item %d NOT IN items" % i)
            o.append(w.item_text(i, 3).split("\n", 1)[0].split(": ", 1)[-1] if i in w.items else "")
            o += ["    " + x for x in (w.sources(i, 3) or ["no source of any kind in the database or scripts"])] if i in w.items else []
            takers = [x for x in w.handin_by.get(i, []) if x[0] not in paths]
            if takers:
                o.append("    also handed in at: " + ", ".join("%s:%d x%d" % x for x in takers[:6]) + (" ... %d in all" % len(takers) if len(takers) > 6 else ""))
            page = lookup.wiki_text(w, w.items[i]["Name"]) if i in w.items and any(
                i == g["id"] for p in paths for h in w.scripts[p]["handins"] for g in h["gives"]["items"]) else None
            if page:
                o.append("    wiki: " + re.sub(r"\n+", " | ", page.split("\n## ")[0])[-420:])
        return "\n".join(x for x in o if x != "")

    def zone(self, m, keep):
        rows = [(q,) + self.quest(q) for q in m["quests"]]
        rows.sort(key=lambda r: (r[2] or ["~"])[0])
        size = lambda r: len(r[1]) + sum(min(MAX_SCRIPT, os.path.getsize(os.path.join(evidence.QUESTS, p))) for p in r[2]) + 260 * (len(r[3]) + len(r[4]))
        parts, at = [], 0
        for r in rows:
            n = size(r)
            if not parts or len(parts[-1]) >= MAX_QUESTS or at + n > MAX_CHARS:
                parts.append([])
                at = 0
            parts[-1].append(r)
            at += n
        by_id, old = {r[0]["id"]: r for r in rows}, {i for p in keep or [] for i in p}
        if keep and old <= set(by_id):
            # Same parts as before, so finished results stay valid; new quests get a part of their own.
            parts = [[by_id[i] for i in p] for p in keep] + [[r] for r in rows if r[0]["id"] not in old]
        parts, out = parts or [[]], []
        for k, p in enumerate(parts, 1):
            path = os.path.join(OUT, "%s.%d.md" % (m["zone"], k))
            with open(path, "w") as f:
                f.write(self.part(m["zone"], k, len(parts), p) + (self.zone_check(m) if k == 1 else ""))
            out.append({"zone": m["zone"], "part": k, "parts": len(parts), "quests": [r[0]["id"] for r in p], "chars": os.path.getsize(path)})
        return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--zone", action="append")
    g.add_argument("--all", action="store_true")
    ap.add_argument("--replan", action="store_true", help="cut the zones into parts again; results for old parts may stop matching")
    a = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    d, manifests, plan = Dossier(evidence.load()), load_manifests(), []
    path, kept = os.path.join(OUT, "plan.json"), {}
    if os.path.exists(path) and not a.replan:
        with open(path) as f:
            for p in json.load(f):
                kept.setdefault(p["zone"], []).append(p["quests"])
    for z in (manifests if a.all else a.zone):
        for old in glob.glob(os.path.join(OUT, z + ".*.md")) if a.all or a.zone else []:
            os.remove(old)
        plan += d.zone(manifests[z], kept.get(z))
    if not a.all and os.path.exists(path):
        with open(path) as f:
            plan = [p for p in json.load(f) if p["zone"] not in a.zone] + plan
    with open(path, "w") as f:
        json.dump(sorted(plan, key=lambda p: (p["zone"], p["part"])), f, indent=1)
    big = sorted(plan, key=lambda p: -p["chars"])
    print("%d parts, %d quests, %.1f M characters; largest %s" % (len(plan), sum(len(p["quests"]) for p in plan),
          sum(p["chars"] for p in plan) / 1e6, ", ".join("%s.%d %dk" % (p["zone"], p["part"], p["chars"] / 1000) for p in big[:5])))


if __name__ == "__main__":
    main()
