"""Answers "does this NPC spawn?" and "can a player get this item?" from the snapshot and the scripts.

The rules follow the server source of this fork:
  spawns   zone/spawn2.cpp and zone/spawngroup.cpp: spawn2_disabled, spawn conditions, entry chance
  loot     zone/loot.cpp: loottable -> lootdrop -> entry, chance above 0
  others   merchant lists, ground spawns, forage, fishing, recipes, summon spells, starting items, scripts

Items and NPCs depend on each other (a hand-in gives an item that another hand-in needs, a script spawns
an NPC that drops one), so World works out what can exist by repeating the rules until nothing changes.
It is optimistic where a script decides: "spawned by script" means that a reachable script has the call,
not that its trigger works. The auditor reads the script to settle that.
"""
import collections
import os
import pickle
import re
import subprocess
import sys

import script_index
import snapshot
from build_manifest import CACHE, ROOT, Builder
from common import norm

QUESTS = os.path.join(ROOT, "content", "quests")
# zone.expansion says Classic for these, but the 2001 client has no zone files for them.
NOT_IN_CLIENT = {"hateplaneb", "jaggedpine", "nedaria", "shadowrest", "tutoriala", "tutorialb"}
SPAWN_CALLS = {"spawn", "spawn2", "unique_spawn", "uniquespawn", "spawn_from_spawn2", "spawnfromspawn2"}
GIVE_CALLS = {"summonitem": 0, "summoncursoritem": 0, "addloot": 0, "additem": 0, "creategroundobject": 0,
              "create_ground_object": 0, "createground_object": 0, "summonfixeditem": 0}
DEPOP = re.compile(r"(?:quest::|eq\.)depop\s*\(\s*\)|(?:quest::)depop\s*;|e\.self:Depop\s*\(\s*(?:false)?\s*\)|\$npc->Depop\s*\(\s*0?\s*\)")
CLASSES = "WAR CLR PAL RNG SHD DRU MNK BRD ROG SHM NEC WIZ MAG ENC BST BER".split()
RACES = "HUM BAR ERU ELF HIE DEF HEF DWF TRL OGR HFL GNM IKS VAH FRG DRK".split()
SLOTS = ("CHARM EAR HEAD FACE EAR NECK SHOULDERS ARMS BACK WRIST WRIST RANGE HANDS PRIMARY SECONDARY FINGER FINGER "
         "CHEST LEGS FEET WAIST POWER AMMO").split()


def bits(mask, names, every):
    if mask & every == every:
        return "ALL"
    out = [n for k, n in enumerate(names) if mask >> k & 1]
    return " ".join(dict.fromkeys(out)) or "NONE"


def grouped(rows, key):
    out = collections.defaultdict(list)
    for r in rows:
        out[r[key]].append(r)
    return out


class World:
    def __init__(self):
        self.con = snapshot.connect()
        q = lambda sql: [dict(r) for r in self.con.execute(sql)]
        self.b = Builder()
        self.zones = {r["short_name"].lower(): r for r in q("SELECT * FROM zone WHERE version = 0")}
        self.by_zone_id = {r["zoneidnumber"]: k for k, r in self.zones.items()}
        self.open_zones = {k for k, r in self.zones.items() if r["expansion"] <= 2 and k not in NOT_IN_CLIENT
                           and not r["min_status"]}
        self.items = {r["id"]: r for r in q("SELECT * FROM items")}
        self.npcs = {r["id"]: r for r in q(
            "SELECT id, name, level, race, class, loottable_id, merchant_id, npc_faction_id, qglobal, emoteid, bodytype, "
            "special_abilities, untargetable FROM npc_types")}
        self.primary = {r["id"]: r["primaryfaction"] for r in q("SELECT id, primaryfaction FROM npc_faction")}
        self.factions = {r["id"]: r for r in q("SELECT * FROM faction_list")}
        self.own_factions = {r["primaryfaction"] for r in q("SELECT DISTINCT f.primaryfaction FROM npc_faction f JOIN npc_types n ON n.npc_faction_id = f.id")}
        self.books = {r["name"].lower() for r in q("SELECT name FROM books WHERE txtfile <> ''")}
        self._spawns(q)
        self._items(q)
        self.scripts = {s["path"]: s for s in self.b.scripts}
        self.syntax = syntax_errors(list(self.scripts))
        self.known = known = known_methods()
        self._scripts()
        self._solve()
        self.unknown = {p: u for p, s in self.scripts.items() for u in [unknown_calls(p, s["lang"], known)] if u}

    # ---- static tables ----

    def _spawns(self, q):
        value = {(r["zone"].lower(), r["id"]): r["value"] for r in q("SELECT * FROM spawn_conditions")}
        for r in q("SELECT * FROM spawn_condition_values WHERE instance_id = 0"):
            if (r["zone"].lower(), r["id"]) in value:
                value[r["zone"].lower(), r["id"]] = r["value"]
        self.condition = value
        self.events = grouped(q("SELECT *, LOWER(zone) || ':' || cond_id AS k FROM spawn_events"), "k")
        off = {r["spawn2_id"] for r in q("SELECT * FROM spawn2_disabled WHERE disabled = 1 AND instance_id = 0")}
        self.spawns = collections.defaultdict(list)
        for r in q("""SELECT s.id, s.spawngroupID AS sg, LOWER(s.zone) AS zone, s.x, s.y, s.z, s.respawntime, s.pathgrid,
                      s._condition AS cond, s.cond_value, e.npcID AS npc, e.chance, e.condition_value_filter AS filter,
                      e.min_time, e.max_time FROM spawn2 s JOIN spawnentry e ON e.spawngroupID = s.spawngroupID
                      WHERE s.version = 0"""):
            why, note = None, ""
            if r["zone"] not in self.open_zones:
                why = "zone is not in the Trilogy world"
            elif r["id"] in off:
                why = "spawn2_disabled"
            elif not r["chance"]:
                why = "spawnentry.chance is 0"
            elif r["cond"]:
                key = (r["zone"], r["cond"])
                now = value.get(key)
                if now is None:
                    why = "spawn condition %d does not exist in spawn_conditions" % r["cond"]
                else:
                    # spawn2 needs value >= cond_value, the group then picks entries whose filter equals the value
                    ev = [e for e in self.events.get("%s:%d" % key, []) if e["enabled"] and e["period"]]
                    reach = {now} | {e["argument"] for e in ev if e["action"] == 0}
                    if any(e["action"] in (1, 2) for e in ev):  # add, subtract
                        reach |= set(range(now - 3, now + 4))
                    if any(v >= r["cond_value"] and v == r["filter"] for v in reach):
                        note = "condition %d (now %s, needs %s%s)" % (r["cond"], now, r["cond_value"], ", timed events" if ev else "")
                    else:
                        why = "condition %d is %s, needs %s; only a script can set it" % (r["cond"], now, r["cond_value"])
            elif r["filter"] != 1:
                why = "condition_value_filter is %s without a condition" % r["filter"]
            r["blocked"], r["note"] = why, note
            self.spawns[r["npc"]].append(r)

    def _items(self, q):
        self.drops_of = collections.defaultdict(list)  # item -> [(loottable, lootdrop, chance, probability)]
        for r in q("""SELECT e.item_id, e.chance, t.loottable_id, t.lootdrop_id, t.probability, t.multiplier, t.mindrop, t.droplimit,
                      (SELECT SUM(chance) FROM lootdrop_entries x WHERE x.lootdrop_id = e.lootdrop_id) AS total
                      FROM lootdrop_entries e JOIN loottable_entries t ON t.lootdrop_id = e.lootdrop_id
                      WHERE e.chance > 0 AND t.probability > 0 AND t.multiplier > 0"""):
            self.drops_of[r["item_id"]].append(r)
        self.npcs_with_table = grouped([n for n in self.npcs.values() if n["loottable_id"]], "loottable_id")
        self.npcs_with_merchant = grouped([n for n in self.npcs.values() if n["merchant_id"]], "merchant_id")
        self.sold = grouped(q("SELECT * FROM merchantlist WHERE probability > 0"), "item")
        here = lambda r: r["zoneid"] == 0 or self.by_zone_id.get(r["zoneid"]) in self.open_zones
        self.ground = grouped([r for r in q("SELECT * FROM ground_spawns WHERE max_allowed > 0") if here(r)], "item")
        self.forage = grouped([r for r in q("SELECT * FROM forage WHERE chance > 0") if here(r)], "Itemid")
        self.fishing = grouped([r for r in q("SELECT * FROM fishing WHERE chance > 0") if here(r)], "Itemid")
        self.starting = grouped(q("SELECT * FROM starting_items"), "item_id")
        parts = grouped(q("SELECT * FROM tradeskill_recipe_entries"), "recipe_id")
        self.recipes = {}
        self.made_by = collections.defaultdict(list)
        for r in q("SELECT id, name, tradeskill, skillneeded, trivial, nofail, enabled, must_learn, quest FROM tradeskill_recipe"):
            e = parts.get(r["id"], [])
            r["needs"] = [(x["item_id"], x["componentcount"]) for x in e if x["componentcount"] > 0 and not x["iscontainer"]]
            r["makes"] = [(x["item_id"], x["successcount"]) for x in e if x["successcount"] > 0]
            r["containers"] = [x["item_id"] for x in e if x["iscontainer"]]
            r["gives_on_fail"] = [x["item_id"] for x in e if x["failcount"] > 0]
            self.recipes[r["id"]] = r
            for i, _ in r["makes"]:
                self.made_by[i].append(r)
        self.summoned, makes = collections.defaultdict(list), collections.defaultdict(list)
        for r in q("SELECT * FROM spells_new"):
            for k in range(1, 13):
                if r["effectid%d" % k] in (32, 109) and r["effect_base_value%d" % k] > 0:
                    makes[r["id"]].append(r["effect_base_value%d" % k])
                    lv = {CLASSES[c - 1]: r["classes%d" % c] for c in range(1, 15) if 0 < r["classes%d" % c] <= 60}
                    if lv:
                        self.summoned[r["effect_base_value%d" % k]].append((r["id"], r["name"], lv))

        self.by_item = collections.defaultdict(list)  # item -> [(item whose click or proc summons it, spell)]
        for i, r in self.items.items():
            for k in ("clickeffect", "proceffect"):
                for x in makes.get(r[k], []):
                    self.by_item[x].append((i, r[k]))

    # ---- what the scripts spawn and give ----

    def _scripts(self):
        self.scripts = {s["path"]: s for s in self.b.scripts}
        self.spawned_by, self.given_by = collections.defaultdict(list), collections.defaultdict(list)
        self.handin_by = collections.defaultdict(list)
        for s in self.b.scripts:
            if s["kind"] == "unreachable" or s["path"] in self.syntax:
                continue
            with open(os.path.join(QUESTS, s["path"]), "rb") as f:
                src = f.read().decode("utf8", "replace").replace("\r\n", "\n")
            code, shape, _ = script_index.mask(src, s["lang"] == "lua")
            in_handin = [(h["line"], h) for h in s["handins"]]
            for h in s["handins"]:
                for i in h["required_items"]:
                    self.handin_by[i["id"]].append((s["path"], h["line"], i["qty"]))
                for i in h["gives"]["items"]:
                    self.given_by[i["id"]].append({"path": s["path"], "line": h["line"], "how": "hand-in",
                                                   "needs": [x["id"] for x in h["required_items"]]})
            claimed = {i["id"] for _, h in in_handin for i in h["gives"]["items"]}
            for c in script_index.Calls(code, shape).list:
                n, line = c["name"].lower(), code.count("\n", 0, c["pos"]) + 1
                if n in SPAWN_CALLS and c["args"]:
                    ids = script_index.choices(c["args"][0], code)[0]
                    for i in ids:
                        self.spawned_by[i].append((s["path"], line))
                if n in GIVE_CALLS and (c["ns"] or c["name"] in self.known[s["lang"]]) and len(c["args"]) > GIVE_CALLS[n]:
                    for i in script_index.choices(c["args"][GIVE_CALLS[n]], code)[0]:
                        if not (n.startswith("summon") and i in claimed):
                            self.given_by[i].append({"path": s["path"], "line": line, "how": c["name"], "needs": []})

    def script_npcs(self, path):
        s = self.scripts[path]
        return [n["id"] for n in s["npcs"]]

    # ---- fixed point ----

    def _script_runs(self, path):
        s = self.scripts[path]
        folder = s["folder"]
        if path in self.syntax:
            return False
        if folder != "global" and folder not in self.open_zones:
            return False
        return not s["npcs"] if s["stem"] in ("player", "default", "global_player", "zone_controller") \
            or s["kind"] in ("encounter", "item_or_spell") else any(n["id"] in self.alive for n in s["npcs"])

    def _solve(self):
        self.alive = {i for i, rows in self.spawns.items() if any(not r["blocked"] for r in rows)}
        self.have = set(self.ground) | set(self.forage) | set(self.fishing) | set(self.starting) | set(self.summoned)
        self.have.add(9963)  # Essence Emerald: the necromancer spell Sacrifice gives it (zone/client.cpp:4613)
        runs = {}
        while True:
            before = (len(self.alive), len(self.have))
            runs = {p: self._script_runs(p) for p in self.scripts if self.scripts[p]["kind"] != "unreachable"}
            for i, calls in self.spawned_by.items():
                if i in self.npcs and any(runs.get(p) for p, _ in calls):
                    self.alive.add(i)
            for i, rows in self.drops_of.items():
                if i not in self.have and any(n["id"] in self.alive for r in rows for n in self.npcs_with_table.get(r["loottable_id"], [])):
                    self.have.add(i)
            for i, rows in self.sold.items():
                if i not in self.have and any(n["id"] in self.alive for r in rows for n in self.npcs_with_merchant.get(r["merchantid"], [])):
                    self.have.add(i)
            for i, gives in self.given_by.items():
                if i not in self.have and any(runs.get(g["path"]) and all(x in self.have for x in g["needs"]) for g in gives):
                    self.have.add(i)
            for i, rows in self.by_item.items():
                if any(x in self.have for x, _ in rows):
                    self.have.add(i)
            for r in self.recipes.values():
                if r["enabled"] and r["needs"] and all(i in self.have for i, _ in r["needs"]):
                    self.have.update(i for i, _ in r["makes"])
            if (len(self.alive), len(self.have)) == before:
                break
        self.runs = runs

    # ---- text answers ----

    def lint(self, path):
        s = self.scripts[path]
        out = list(s["flags"])
        if path in self.syntax:
            out.append("SYNTAX ERROR, the server can't load it: " + self.syntax[path])
        if path in self.unknown:
            out.append("calls nothing defines: " + "; ".join(self.unknown[path][:6]))
        gone = [i for i in s["refs"].get("item_ids", []) if i not in self.items]
        if gone:
            out.append("uses items that don't exist: " + ", ".join(map(str, gone)))
        gone = [i for i in s["refs"].get("npc_ids", []) if i not in self.npcs]
        if gone:
            out.append("uses NPC ids that don't exist: " + ", ".join(map(str, gone)))
        if not s["npcs"] and not s["stem"].startswith("#") and s["path"].count("/") == 1:
            alt = self.b.npcs_by_file.get("#" + s["stem"].lower(), [])
            if alt:
                out.append("the NPC is called #%s (npc %s), so this file is not loaded for it" % (s["stem"], ", ".join(map(str, alt[:4]))))
        with open(os.path.join(QUESTS, path), "rb") as f:
            code = script_index.mask(f.read().decode("utf8", "replace").replace("\r\n", "\n"), s["lang"] == "lua")[0]
        line = lambda m: str(code.count("\n", 0, m.start()) + 1)
        natural = [i for i in self.script_npcs(path) if any(not r["blocked"] for r in self.spawns.get(i, []))]
        hits = [line(m) for m in DEPOP.finditer(code)]
        if natural and hits and "/" + "items" not in path:
            out.append("depop without timer at line %s: npc %d is placed by spawn2 and stays away until the zone restarts" % (", ".join(hits[:6]), natural[0]))
        if s["lang"] == "perl" and "qglobals" in code and natural and not any(self.npcs[i]["qglobal"] for i in natural):
            out.append("reads %%qglobals, but npc_types.qglobal is 0 for npc %d: they are always empty" % natural[0])
        gates = [line(m) for m in re.finditer(r"(?:\$faction|GetFaction\([^)]*\))\s*(?:<|<=|==)\s*[1-4]\b", code)]
        if gates and self.script_npcs(path) and not any(self.primary.get(self.npcs[i]["npc_faction_id"], 0) for i in self.script_npcs(path)):
            out.append("faction gate at line %s can never be met: its NPC has no primary faction" % ", ".join(gates[:6]))
        bad = [line(m) for m in re.finditer(r"quest::echo\s*\(\s*\"(?:[^\"\\]|\\.)*\"\s*\)", code)]
        if bad:
            out.append("quest::echo without a colour stops the handler at line " + ", ".join(bad))
        if not self.runs.get(path) and path not in self.syntax:
            out.append("can't run: none of its NPCs spawn" if s["npcs"] else "no NPC in this zone uses this file name")
        return out

    def npc_label(self, i):
        n = self.npcs.get(i)
        return "%s (npc %d, L%d)" % (n["name"], i, n["level"]) if n else "npc %d NOT IN npc_types" % i

    def npc_text(self, i, zone=None, limit=6):
        n = self.npcs.get(i)
        if not n:
            return "npc %d: NOT IN npc_types" % i
        rows = self.spawns.get(i, [])
        good = [r for r in rows if not r["blocked"]]
        calls = [(p, l) for p, l in self.spawned_by.get(i, [])]
        live = [c for c in calls if self.runs.get(c[0])]
        verdict = "SPAWNS" if good else "SCRIPT-SPAWNED (check the trigger)" if live else "NEVER SPAWNS"
        out = ["%s: %s | race %s class %s faction %s%s%s" % (
            self.npc_label(i), verdict, n["race"], n["class"], n["npc_faction_id"],
            " loottable %d" % n["loottable_id"] if n["loottable_id"] else "",
            " merchant %d" % n["merchant_id"] if n["merchant_id"] else "")]
        if not self.primary.get(n["npc_faction_id"], 0):
            out[0] += " | no primary faction: $faction / GetFaction is always 5"
        good.sort(key=lambda r: (r["zone"] != zone, r["id"]))
        for r in good[:limit]:
            total = sum(x["chance"] for x in self.con.execute(
                "SELECT chance FROM spawnentry WHERE spawngroupID = ?", (r["sg"],)))
            out.append("    spawn2 %d %s (%.0f, %.0f, %.0f) group %d chance %d/%d respawn %ds%s%s%s" % (
                r["id"], r["zone"], r["x"], r["y"], r["z"], r["sg"], r["chance"], total, r["respawntime"],
                " grid %d" % r["pathgrid"] if r["pathgrid"] else "", " hours %d-%d" % (r["min_time"], r["max_time"])
                if r["min_time"] and r["max_time"] else "", " " + r["note"] if r["note"] else ""))
        if len(good) > limit:
            out.append("    ... %d more spawn points in %s" % (len(good) - limit, ", ".join(sorted({r["zone"] for r in good}))))
        for r in [r for r in rows if r["blocked"]][:3]:
            out.append("    BLOCKED spawn2 %d %s: %s" % (r["id"], r["zone"], r["blocked"]))
        for p, l in calls[:6]:
            out.append("    spawned by %s:%d%s" % (p, l, "" if self.runs.get(p) else " (that script can't run: none of its NPCs spawn)"))
        return "\n".join(out)

    def item_stats(self, i):
        r = self.items.get(i)
        if not r:
            return "item %d NOT IN items" % i
        f = ["LORE"] if (r["lore"] or "").startswith("*") or r["loregroup"] == -1 else []
        f += ["NODROP"] if r["nodrop"] == 0 else []
        f += ["NORENT"] if r["norent"] == 0 else []
        f += ["MAGIC"] if r["magic"] else []
        f += ["STACK%d" % r["stacksize"]] if r["stackable"] == 1 else []
        for k, label in (("ac", "AC"), ("damage", "DMG"), ("delay", "DLY"), ("astr", "STR"), ("asta", "STA"), ("aagi", "AGI"),
                         ("adex", "DEX"), ("awis", "WIS"), ("aint", "INT"), ("acha", "CHA"), ("hp", "HP"), ("mana", "MANA"),
                         ("mr", "MR"), ("fr", "FR"), ("cr", "CR"), ("dr", "DR"), ("pr", "PR"), ("haste", "HASTE"), ("reqlevel", "REQ"),
                         ("reclevel", "REC"), ("bagslots", "BAG"), ("bagwr", "WR"), ("maxcharges", "CHARGES")):
            if r[k]:
                f.append("%s %s" % (label, r[k]))
        for k in ("clickeffect", "proceffect", "worneffect", "focuseffect", "scrolleffect"):
            if r[k] and 0 < r[k] < 65535:
                s = self.con.execute("SELECT name FROM spells_new WHERE id = ?", (r[k],)).fetchone()
                f.append("%s %d %s%s" % (k, r[k], s["name"] if s else "(SPELL NOT IN spells_new)",
                                         " (THE CLIENT'S SPELLS END AT 2010)" if r[k] > 2010 else ""))
        if r["slots"]:
            f.append("SLOT " + bits(r["slots"], SLOTS, 0xffffffff))
        f.append("WT %.1f" % (r["weight"] / 10))
        if r["filename"] and r["filename"].lower() not in self.books:
            f.append("TEXT FILE %s HAS NO ROW IN books: OPENS BLANK" % r["filename"])
        if i > 65535:
            f.append("ID ABOVE 65535: THE TRILOGY CLIENT NEVER SEES IT")
        f.append("CLASS " + bits(r["classes"], CLASSES, 0x7fff))
        f.append("RACE " + bits(r["races"], RACES, 0x3fff))
        return "%s (item %d): %s" % (r["Name"], i, ", ".join(f))

    def sources(self, i, limit=5):
        """Every way to get an item, as lines; '+' works, '-' is there but can't work."""
        out = []
        def add(ok, text):
            out.append(("+ " if ok else "- ") + text)
        seen, shown = set(), 0
        # With mindrop the server always picks an entry, chances are only weights (zone/loot.cpp:198).
        rate = lambda r: min(100, (100 * r["chance"] / r["total"] if r["mindrop"] and r["total"] else r["chance"]) * r["probability"] / 100)
        rows = sorted(((n["id"] in self.alive, rate(r), n, r) for r in self.drops_of.get(i, [])
                       for n in self.npcs_with_table.get(r["loottable_id"], [])), key=lambda x: (not x[0], -x[1], x[2]["id"]))
        for ok, pct, n, r in rows:
            if n["id"] in seen:
                continue
            seen.add(n["id"])
            shown += 1
            if shown <= limit:
                zones = sorted({s["zone"] for s in self.spawns.get(n["id"], []) if not s["blocked"]})
                add(ok, "drop ~%.3g%% from %s [loottable %d lootdrop %d] %s" % (
                    pct, self.npc_label(n["id"]), r["loottable_id"], r["lootdrop_id"],
                    "in " + ", ".join(zones[:4]) if zones else "script-spawned" if ok else "but it NEVER SPAWNS"))
        idle = sorted({(r["loottable_id"], r["lootdrop_id"]) for r in self.drops_of.get(i, []) if not self.npcs_with_table.get(r["loottable_id"])})
        for t, d in idle[:4]:
            name = self.con.execute("SELECT name FROM lootdrop WHERE id = ?", (d,)).fetchone()
            add(False, "in lootdrop %d '%s' on loottable %d, which no NPC uses" % (d, name["name"] if name else "?", t))
        if len(seen) > limit:
            out.append("  ... %d NPCs drop it, %d of them spawn" % (len(seen), sum(n in self.alive for n in seen)))
        if not self.drops_of.get(i):
            dead = self.con.execute("SELECT COUNT(*) FROM lootdrop_entries WHERE item_id = ?", (i,)).fetchone()[0]
            if dead:
                add(False, "in %d lootdrop(s), but none is on a loottable with a chance above 0" % dead)
        sellers = [(n["id"] in self.alive, n, r) for r in self.sold.get(i, []) for n in self.npcs_with_merchant.get(r["merchantid"], [])]
        sellers.sort(key=lambda x: (not x[0], x[1]["id"]))
        for ok, n, r in sellers[:3]:
            zones = sorted({s["zone"] for s in self.spawns.get(n["id"], []) if not s["blocked"]})
            gate = [t for c, t in ((r["faction_required"] > -100, "faction >= %s" % r["faction_required"]),
                                   (r["level_required"], "level %s" % r["level_required"]), (r["min_status"], "GM only")) if c]
            add(ok and not r["min_status"], "sold by %s [merchantlist %d slot %d] %s%s" % (
                self.npc_label(n["id"]), r["merchantid"], r["slot"], "in " + ", ".join(zones[:3]) if zones else "which NEVER SPAWNS" if not ok else "",
                " (%s)" % ", ".join(gate) if gate else ""))
        if len(sellers) > 3:
            out.append("  ... %d merchants in all, %d spawn" % (len(sellers), sum(x[0] for x in sellers)))
        for r in self.ground.get(i, [])[:3]:
            add(True, "ground spawn %d in %s" % (r["id"], self.by_zone_id.get(r["zoneid"])))
        for label, table in (("forage", self.forage), ("fishing", self.fishing)):
            z = sorted({self.by_zone_id.get(r["zoneid"], "any zone") for r in table.get(i, [])})
            if z:
                add(True, "%s in %s [ids %s]" % (label, ", ".join(z[:8]), ", ".join(str(r["id"]) for r in table[i][:5])))
        for sid, name, lv in self.summoned.get(i, [])[:3]:
            add(True, "summoned by spell %d %s (%s)" % (sid, name, ", ".join("%s %d" % kv for kv in lv.items())))
        if i == 9963:
            add(True, "the necromancer spell Sacrifice gives it (server/zone/client.cpp:4613)")
        for x, sp in self.by_item.get(i, [])[:3]:
            add(x in self.have, "summoned by the click or proc (spell %d) of %s" % (sp, self.item_label(x)))
        if i in self.starting:
            add(True, "starting item [%s]" % ", ".join(str(r["id"]) for r in self.starting[i][:5]))
        for r in self.made_by.get(i, [])[:3]:
            missing = [x for x, _ in r["needs"] if x not in self.have]
            ok = r["enabled"] and r["needs"] and not missing
            add(ok, "recipe %d '%s' (tradeskill %s, trivial %s%s) from %s in container %s%s" % (
                r["id"], r["name"], r["tradeskill"], r["trivial"], "" if r["enabled"] else ", DISABLED",
                ", ".join("%dx %s" % (c, self.item_label(x)) for x, c in r["needs"]) or "NOTHING",
                "/".join(self.item_label(x) if x in self.items else "world type %d" % x for x in r["containers"][:4]) or "NONE",
                "; UNOBTAINABLE: " + ", ".join(self.item_label(x) for x in missing) if missing else ""))
        for g in self.given_by.get(i, [])[:8]:
            missing = [x for x in g["needs"] if x not in self.have]
            ok = self.runs.get(g["path"]) and not missing
            add(ok, "script %s:%d (%s)%s%s" % (g["path"], g["line"], g["how"],
                " for " + ", ".join(self.item_label(x) for x in g["needs"]) if g["needs"] else "",
                "" if ok else "; UNOBTAINABLE: " + ", ".join(self.item_label(x) for x in missing) if missing else "; its NPC never spawns"))
        return list(dict.fromkeys(out))

    def item_label(self, i):
        return "%s (%d)" % (self.items[i]["Name"], i) if i in self.items else "item %d NOT IN items" % i

    def item_text(self, i, limit=5):
        if i not in self.items:
            return "item %d: NOT IN items" % i
        s = self.sources(i, limit)
        head = "%s: %s" % (self.item_label(i), "OBTAINABLE" if i in self.have else "NOT OBTAINABLE")
        if i > 65535:
            head += " | ID above 65535: the Trilogy client never sees it"
        return "\n".join([head] + ["    " + x for x in s or ["no source of any kind in the database or scripts"]])

    def find_items(self, text):
        return [int(text)] if text.isdigit() else sorted(self.b.items_by_name.get(norm(text), []))

    def find_npcs(self, text):
        return [int(text)] if text.isdigit() else sorted(self.b.npcs_by_norm.get(norm(text), []))


def load(refresh=False):
    """World, from the cache. It is only worked out again on request (evidence.py --refresh), so that auditors
    running side by side all see the same answers."""
    path = os.path.join(CACHE, "world_model.pickle")
    if not refresh and os.path.exists(path):
        with open(path, "rb") as f:
            w = pickle.load(f)
        w.con = snapshot.connect()
        return w
    w = World()
    con, w.con = w.con, None
    with open(path + ".tmp", "wb") as f:
        pickle.dump(w, f)
    os.replace(path + ".tmp", path)
    w.con = con
    return w


def known_methods():
    """{language: names} of every method the server, the plugins or lua_modules define, on any object."""
    def read(p):
        with open(p, encoding="utf8", errors="replace") as f:
            return f.read()
    zone, perl, lua = os.path.join(ROOT, "server", "zone"), set(), set()
    for f in os.listdir(zone):
        if re.match(r"(perl_|embparser_api).*\.cpp$", f):
            perl |= set(re.findall(r'package\.add\("(\w+)"', read(os.path.join(zone, f))))
        elif re.match(r"lua_.*\.cpp$", f):
            for m in re.findall(r'\.def\("(\w+)"|luabind::def\("(\w+)"|\.property\("(\w+)"', read(os.path.join(zone, f))):
                lua |= set(m) - {""}
    for d, ext, pat, names in (("lua_modules", ".lua", r"function\s+[\w.]+[:.](\w+)", lua),
                               ("plugins", ".pl", r"(?m)^\s*sub\s+(\w+)", perl)):
        for f in os.listdir(os.path.join(ROOT, "content", d)):
            if f.endswith(ext):
                names |= set(re.findall(pat, read(os.path.join(ROOT, "content", d, f))))
    return {"perl": perl, "lua": lua}


def unknown_calls(path, lang, known):
    """Method and plugin calls in a script that nothing defines: they stop the event handler when reached."""
    with open(os.path.join(QUESTS, path), "rb") as f:
        src = f.read().decode("utf8", "replace").replace("\r\n", "\n")
    code, shape, _ = script_index.mask(src, lang == "lua")
    own = set(re.findall(r"\bsub\s+(\w+)", shape)) | set(re.findall(r"function\s+(?:[\w.]+[:.])?(\w+)", shape))
    return ["%s%s at line %d" % (c["ns"] or c["obj"] + ("->" if lang == "perl" else ":"), c["name"], code.count("\n", 0, c["pos"]) + 1)
            for c in script_index.Calls(code, shape).list
            if c["ns"] not in ("quest::", "eq.") and c["name"] not in known[lang] and c["name"] not in own]


def syntax_errors(paths):
    """{path: message} for scripts that perl -c or luac -p refuse. Lua is checked with the local luac."""
    bad = {}
    for p in paths:
        full = os.path.join(QUESTS, p)
        cmd = ["luac", "-p", full] if p.endswith(".lua") else ["perl", "-c", full]
        r = subprocess.run(cmd, capture_output=True, text=True, errors="replace", cwd=CACHE)
        if r.returncode:
            bad[p] = " | ".join(x for x in r.stderr.replace(full, p).strip().split("\n")[:3])
    return bad


if __name__ == "__main__":
    import evidence  # so that the cached World is pickled under this module's real name
    w = evidence.load("--refresh" in sys.argv)
    print("%d NPCs can exist, %d items obtainable of %d, %d scripts can run of %d" % (
        len(w.alive), len(w.have), len(w.items), sum(map(bool, w.runs.values())), len(w.scripts)))
