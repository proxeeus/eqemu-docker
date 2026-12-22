#!/usr/bin/env python3
"""Worn effects: items whose classic worn spell (P2002) our database lost, often flattened into stat columns.

    python3 tools/worn_effects/worn_effects.py               read P2002 and the live database, write audit/worn_effects/
    python3 tools/worn_effects/worn_effects.py --p2002 FILE  read this P2002 dump (default:
                                                             ~/Downloads/P2002_quests_DB/P2002_Final.sql)

Reads only (SELECT). Needs the db container running. The PEQ-derived item table stores many classic worn spells
(Aura of Battle, Haste, Flowing Thought) as plain stat columns (regen, attack, haste, manaregen) or drops them;
P2002's items table still has them. This compares the two, checks each column against what the spell gives, and
writes the SQL that puts the spell back and takes the matching columns away (the server would otherwise count
both: Mob::AddItemBonuses, zone/bonuses.cpp). The user applies the SQL by hand.

The client side: tools/spell_audit/client_spells.json (the filled records of the August 2001 spdat.eff) plus the
records ./eqctl patch-client adds (PATCH_SPELLS in tools/spdat/spdat.py), and the 2001 file itself
(backups/client/spdat.eff.2001-08-22, gitignored) for the records' values when it is there.
"""
import collections
import csv
import importlib.util
import io
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
OUT = REPO / "audit" / "worn_effects"
CACHE = HERE / ".cache"
P2002 = Path.home() / "Downloads" / "P2002_quests_DB" / "P2002_Final.sql"
BACKUP_TABLE = "bak_items_%s_worneffects" % time.strftime("%Y%m%d")
BACKUP_SPELLS = "bak_spells_new_%s_worneffects" % time.strftime("%Y%m%d")

# The user's answers to the README's decision blocks. "apply" puts a block in the main transaction; "leave" keeps
# it commented out at the end of the SQL.
DECISIONS = {
    "A": ("apply", "2026-12-22", "OK for the Flowing Thought fixes"),
    "B": ("leave", "2026-12-22", "out of era"),
    "C": ("leave", "2026-12-22", "out of era"),
    "D": ("apply", "2026-12-22", "OK for the nerf"),
}


def applied(letter):
    return DECISIONS.get(letter, ("leave",))[0] == "apply"


def mana_of(sp):
    return sum(i(sp["effect_base_value%d" % k]) for k in range(1, 13) if i(sp["effectid%d" % k]) == 15)

# Spell effect (SPA) -> the item column that gives the same bonus. SPA 10 (CHA) with base 0 is a spacer.
SPA_COL = {0: "regen", 1: "ac", 2: "attack", 4: "astr", 5: "adex", 6: "aagi", 7: "asta", 8: "aint", 9: "awis",
           10: "acha", 11: "haste", 15: "manaregen", 46: "fr", 47: "cr", 48: "pr", 49: "dr", 50: "mr",
           59: "damageshield", 69: "hp", 97: "mana"}
SPA_NAME = {0: "HP regen", 1: "AC", 2: "ATK", 3: "movement", 4: "STR", 5: "DEX", 6: "AGI", 7: "STA", 8: "INT",
            9: "WIS", 10: "CHA", 11: "haste", 13: "see invisible", 14: "water breathing", 15: "mana regen",
            24: "endurance loss", 46: "fire resist", 47: "cold resist", 48: "poison resist", 49: "disease resist",
            50: "magic resist", 59: "damage shield", 65: "infravision", 66: "ultravision", 69: "max HP",
            97: "max mana", 112: "casting level", 114: "hate"}
ITEM_COLS = ["id", "Name", "reqlevel", "reclevel", "clickeffect", "clicktype", "proceffect", "proctype",
             "scrolleffect", "worneffect", "worntype", "wornlevel", "wornlevel2"] + sorted(set(SPA_COL.values()))
SPELL_COLS = ["id", "name", "buffdurationformula"] + ["%s%d" % (c, k) for k in range(1, 13)
                                                     for c in ("effectid", "effect_base_value", "max", "formula")]


def module(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def data_root():
    """The checkout that holds .env, content/ and backups/: all gitignored, so a git worktree lacks them."""
    if (REPO / ".env").is_file():
        return REPO
    try:
        common = subprocess.run(["git", "rev-parse", "--git-common-dir"], cwd=REPO, capture_output=True,
                                text=True, check=True).stdout.strip()
        main = (REPO / common).resolve().parent
        if (main / ".env").is_file():
            return main
    except (OSError, subprocess.CalledProcessError):
        pass
    return REPO


DATA = data_root()
SA = module("spell_audit", REPO / "tools" / "spell_audit" / "spell_audit.py")
SA.ROOT = str(DATA)    # where docker compose finds .env
SA.QUESTS = str(DATA / "content" / "quests")
SA.WIKI = str(DATA / "tools" / "quest_audit" / ".cache")
SD = module("spdat", REPO / "tools" / "spdat" / "spdat.py")
i = SA.i


# ---------------------------------------------------------------- P2002

def sql_tuple(s):
    """The values of one '(...)' row of a mysqldump INSERT, as Python values."""
    vals, k, n = [], 1, len(s)
    while k < n:
        while s[k] in " \t":
            k += 1
        if s[k] == "'":
            j, buf = k + 1, []
            while True:
                ch = s[j]
                if ch == "\\":
                    buf.append({"n": "\n", "r": "\r", "t": "\t", "0": "\0"}.get(s[j + 1], s[j + 1]))
                    j += 2
                elif ch == "'" and s[j + 1:j + 2] == "'":
                    buf.append("'")
                    j += 2
                elif ch == "'":
                    break
                else:
                    buf.append(ch)
                    j += 1
            vals.append("".join(buf))
            k = j + 1
        else:
            j = k
            while s[j] not in ",)":
                j += 1
            tok = s[k:j].strip()
            vals.append(None if tok == "NULL" else int(tok) if re.fullmatch(r"-?\d+", tok) else float(tok))
            k = j
        while s[k] in " \t":
            k += 1
        if s[k] == ")":
            return vals
        k += 1
    raise ValueError("unterminated row")


def p2002_table(path, table, keep):
    """Rows of one table of the P2002 dump (one row per line, by the INSERT's column list), cached in .cache/."""
    st = os.stat(path)
    cache = CACHE / ("p2002_%s_%d_%d.json" % (table, st.st_size, int(st.st_mtime)))
    if cache.is_file():
        rows = json.load(open(cache))
        if rows and set(keep) <= set(rows[0]):
            return {r["id"]: r for r in rows}
    head = re.compile(r"^INSERT INTO `%s` \((.*)\) VALUES" % re.escape(table))
    rows, cols, inside = [], None, False
    for line in open(path, encoding="latin-1"):
        line = line.rstrip("\r\n")
        m = head.match(line)
        if m:
            cols, inside = [c.strip().strip("`") for c in m.group(1).split(",")], True
            continue
        if not inside:
            continue
        t = line.lstrip()
        if not t.startswith("("):
            inside = False
            continue
        r = dict(zip(cols, sql_tuple(t)))
        rows.append({c: (r[c] if not isinstance(r[c], (int, float)) or c == "Name" else int(r[c]))
                     for c in keep if c in r})
        inside = not t.endswith(";")
    CACHE.mkdir(exist_ok=True)
    json.dump(rows, open(cache, "w"))
    return {r["id"]: r for r in rows}


# ---------------------------------------------------------------- spells

def formula_value(f, base, mx, lvl):
    """Mob::CalcSpellEffectValue_formula (zone/spell_effects.cpp) for the formulas worn spells use; the client's
    0x42351a gives the same for these (102 = base + level, 101 = base + level / 2)."""
    ub = abs(base)
    sign = -1 if (mx < base and mx != 0) else 1
    if f in (0, 100):
        r = ub
    elif 101 <= f <= 105:
        r = sign * (ub + {101: lvl // 2, 102: lvl, 103: lvl * 2, 104: lvl * 3, 105: lvl * 4}[f])
    elif f < 100:
        r = ub + lvl * f
    else:
        return None
    if mx != 0:
        r = min(r, mx) if sign == 1 else max(r, mx)
    return -r if base < 0 and r > 0 else r


def spell_effects(sp, lvl):
    """(column bonuses the server applies for this worn spell at this level, other effects by name, level-scaled?)

    The server values a worn spell with ApplySpellsBonuses at Worn.Level (zone/bonuses.cpp): HP regen only when
    positive, haste as value - 100 (the highest counts), a damage shield's negative value as a positive column."""
    cols, other, scaled = collections.Counter(), [], False
    for k in range(1, 13):
        e = i(sp.get("effectid%d" % k))
        b = i(sp.get("effect_base_value%d" % k))
        if e == 254 or (e == 10 and b == 0):
            continue
        f = i(sp.get("formula%d" % k))
        scaled = scaled or f not in (0, 100)
        v = formula_value(f, b, i(sp.get("max%d" % k)), lvl)
        if v is None:
            other.append("%s (formula %d)" % (SPA_NAME.get(e, "SPA %d" % e), f))
        elif e == 11:
            cols["haste"] = max(cols["haste"], v - 100)
        elif e == 59:
            cols["damageshield"] -= v
        elif e == 0:
            cols["regen"] += max(v, 0)
        elif e in SPA_COL:
            cols[SPA_COL[e]] += v
        else:
            other.append(SPA_NAME.get(e, "SPA %d" % e))
    return dict(cols), other, scaled


COL_LABEL = {"regen": "HP regen", "manaregen": "mana regen", "attack": "ATK", "haste": "haste", "ac": "AC",
             "damageshield": "damage shield", "hp": "HP", "mana": "mana", "astr": "STR", "asta": "STA",
             "aagi": "AGI", "adex": "DEX", "awis": "WIS", "aint": "INT", "acha": "CHA", "fr": "FR", "cr": "CR",
             "pr": "PR", "dr": "DR", "mr": "MR"}


def fmt_cols(cols, other=()):
    words = ["%s %+d%s" % (COL_LABEL.get(c, c), v, "%" if c == "haste" else "") for c, v in sorted(cols.items()) if v]
    return ", ".join(words + list(other)) or "nothing"


FORMULA = {101: "base + level / 2", 102: "base + level", 103: "base + 2 x level", 104: "base + 3 x level",
           105: "base + 4 x level"}


def raw_text(sp):
    """A spell's effect slots as stored: '<effect> <base>', with max and formula when they matter."""
    out = []
    for k in range(1, 13):
        e, b = i(sp.get("effectid%d" % k)), i(sp.get("effect_base_value%d" % k))
        if e == 254 or (e == 10 and b == 0):
            continue
        f, mx = i(sp.get("formula%d" % k)), i(sp.get("max%d" % k))
        t = "%s %d" % (SPA_NAME.get(e, "SPA %d" % e), b)
        if f not in (0, 100):
            t += " (%s, max %d)" % (FORMULA.get(f, "formula %d" % f), mx)
        out.append(t)
    return ", ".join(out) or "nothing"


def effect_text(sp, lvl):
    cols, other, _ = spell_effects(sp, lvl)
    return fmt_cols(cols, other)


# ---------------------------------------------------------------- where items come from (the spell audit's rules)

def item_sources(d):
    """item id -> sources, by the spell audit's rules (tools/spell_audit/spell_audit.py main()): loot of NPCs that
    spawn in an era zone, their merchants, start items, ground spawns, forage, fishing, recipes whose every
    ingredient can be had, and item ids in quest scripts that run."""
    npcs = {i(r["id"]): r for r in d["npcs"]}
    era_zones = {f[:-5] for f in os.listdir(SA.MANIFESTS) if f.endswith(".json")}
    zones = collections.defaultdict(set)
    for r in d["spawning"]:
        if r["zone"] in era_zones:
            zones[i(r["npcID"])].add(r["zone"])
    _, qtokens = SA.scan_quests() if os.path.isdir(SA.QUESTS) else ([], {})
    qspawn = collections.defaultdict(set)
    for zone in os.listdir(SA.QUESTS) if os.path.isdir(SA.QUESTS) else []:
        zd = os.path.join(SA.QUESTS, zone)
        if zone not in era_zones or not os.path.isdir(zd):
            continue
        for root, _, files in os.walk(zd):
            for fn in files:
                if fn.endswith((".pl", ".lua")):
                    mark = "#" if fn.endswith(".pl") else "--"
                    for line in open(os.path.join(root, fn), errors="replace"):
                        for m in SA.QSPAWN.finditer(line.split(mark)[0]):
                            qspawn[int(m.group(1))].add(zone)
    where = collections.defaultdict(set)
    for n, zs in list(zones.items()) + list(qspawn.items()):
        where[n] |= zs
    spawned = {(z, SA.norm(npcs[n]["name"])) for n, zs in where.items() if n in npcs for z in zs}
    spawned |= {(z, str(n)) for n, zs in where.items() for z in zs}
    spawned_anywhere = {n for _, n in spawned}
    npc_names = {SA.norm(r["name"]) for r in npcs.values()}

    def script_live(rel):
        parts = rel.split(os.sep)
        if len(parts) == 2 and parts[0] == "global":
            base = SA.norm(os.path.splitext(parts[1])[0])
            return base not in npc_names or base in spawned_anywhere
        if len(parts) != 2 or parts[0] in ("plugins", "lua_modules"):
            return True
        zone, base = parts[0], os.path.splitext(parts[1])[0]
        if base.lower().startswith("player"):
            return True
        return (zone, base if base.isdigit() else SA.norm(base)) in spawned

    live_tokens = set().union(*[t for rel, t in qtokens.items() if script_live(rel)]) if qtokens else set()
    lt, mer = collections.defaultdict(set), collections.defaultdict(set)
    for n, r in npcs.items():
        if n in zones:
            lt[i(r["loottable_id"])].add(n)
            mer[i(r["merchant_id"])].add(n)
    src = collections.defaultdict(set)
    for r in d["loot"]:
        if lt.get(i(r["loottable_id"])):
            src[i(r["item_id"])].add("loot")
    for r in d["merchant"]:
        if mer.get(i(r["merchantid"])):
            src[i(r["item"])].add("merchant")
    for r in d["other"]:
        src[i(r["item"])].add(r["src"])
    recipes = collections.defaultdict(lambda: (set(), set()))
    for r in d["recipes"]:
        if i(r["iscontainer"]) != 1:
            if i(r["componentcount"]) > 0:
                recipes[i(r["recipe_id"])][0].add(i(r["item_id"]))
            if i(r["successcount"]) > 0:
                recipes[i(r["recipe_id"])][1].add(i(r["item_id"]))
    have, grew = set(src), True
    while grew:
        grew = False
        for need, make in recipes.values():
            if need and need <= have and not make <= have:
                for it in make - have:
                    src[it].add("tradeskill")
                have |= make
                grew = True
    for it in live_tokens:
        src[it].add("quest script")
    return src, bool(qtokens)


# ---------------------------------------------------------------- analysis

def known_kind(s, client, patch):
    if s in client:
        return "client"
    if s in patch:
        return "patch"
    return "empty" if s < 3000 else "past"


KNOWN_TEXT = {"client": "in the 2001 spdat.eff", "patch": "added by ./eqctl patch-client",
              "empty": "below 3000 but the client's record is empty: sent, shown blank",
              "past": "3000 or above: the server never sends it to the client"}


def analyse(p2002_path):
    p_items = p2002_table(p2002_path, "items", ITEM_COLS)
    p_spells = p2002_table(p2002_path, "spells_new", SPELL_COLS)
    ours = {i(r["id"]): {k: (v if k == "Name" else i(v)) for k, v in r.items()}
            for r in SA.sql("SELECT %s FROM items" % ",".join(ITEM_COLS))}
    spells = {i(r["id"]): r for r in SA.sql("SELECT %s FROM spells_new" % ",".join(SPELL_COLS))}
    client = {int(k): v for k, v in json.load(open(REPO / "tools" / "spell_audit" / "client_spells.json")).items()}
    patch = set(SD.PATCH_SPELLS)
    spdat_path = DATA / "backups" / "client" / "spdat.eff.2001-08-22"
    recs = SD.records(spdat_path.read_bytes()) if spdat_path.is_file() else None
    client_rec = {s: SD.decode(r) for s, r in recs.items()} if recs else {}
    sources, have_quests = item_sources(SA.load())
    rules = {r["rule_name"]: r["rule_value"] for r in SA.sql(
        "SELECT rule_name, rule_value FROM rule_values WHERE ruleset_id = 1 AND rule_name IN "
        "('Character:TrilogyEraRegen', 'Spells:AdditiveBonusWornType')")}
    wiki, _ = SA.wiki_pages()

    def era(name):
        return SA.era_tag(wiki.get(SA.norm(name), [])) if wiki else None

    def name_of(s):
        return spells[s]["name"] if s in spells else "(no such spell)"

    items, spell_notes = [], {}
    worn = {pid: p for pid, p in p_items.items() if i(p["worneffect"]) > 0}
    for pid, p in sorted(worn.items()):
        o = ours.get(pid)
        sid, lvl = i(p["worneffect"]), i(p["wornlevel"])
        it = {"id": pid, "name": (o or p)["Name"], "spell": sid, "spell_name": name_of(sid),
              "p2002_spell_name": p_spells.get(sid, {}).get("name"), "p2002_type": i(p["worntype"]),
              "p2002_level": lvl, "p2002_level2": i(p["wornlevel2"]), "known": known_kind(sid, client, patch)}
        items.append(it)
        if not o:
            it["status"] = "not in our database"
            continue
        it.update(ours_worn=o["worneffect"], ours_worn_name=name_of(o["worneffect"]) if o["worneffect"] > 0 else "",
                  reqlevel=o["reqlevel"], sources=sorted(sources.get(pid, ())), era=era(o["Name"]))
        if o["worneffect"] == sid:
            it["status"] = "same"
        elif o["worneffect"] > 0:
            it["status"] = "different"
            it["ours_worn_text"] = effect_text(spells[o["worneffect"]], o["wornlevel"]) \
                if o["worneffect"] in spells else "no such spell"
        else:
            it["status"] = "lost"
        sp = spells.get(sid)
        if not sp:
            it["kind"] = "no such spell"
            continue
        if sid not in spell_notes:
            pv = spell_effects(p_spells[sid], 0)[0] if sid in p_spells else None
            spell_notes[sid] = {
                "name": sp["name"], "known": it["known"], "ours": effect_text(sp, 0), "ours_raw": raw_text(sp),
                "p2002_raw": raw_text(p_spells[sid]) if sid in p_spells else None,
                "p2002": effect_text(p_spells[sid], 0) if sid in p_spells else None,
                "client": client_rec_text(client_rec.get(sid)),
                "differs": pv is not None and pv != spell_effects(sp, 0)[0],
                "slots": {k: i(sp["effect_base_value%d" % k]) for k in range(1, 13) if i(sp["effectid%d" % k]) == 15},
                "client_duration": i(client_rec[sid]["buffdurationformula"]) if sid in client_rec else None}
        delta = {c: o[c] - i(p[c]) for c in SPA_COL.values() if o[c] != i(p[c])}
        if it["status"] == "same":
            lvl = o["wornlevel"]
        exp, other, scaled = spell_effects(sp, lvl)
        pexp = spell_effects(p_spells[sid], lvl)[0] if sid in p_spells else {}
        level = lvl
        # A level-scaled spell (998 Haste: 101 + level, so level + 1 %) that gives another value than the column
        # holds, or with nothing in the columns, than P2002's own spell gives: take the level that gives that
        # value, so the bonus stays what it is now (or what P2002 gives).
        target = {c: delta.get(c, 0) for c in exp if delta.get(c, 0)} or {c: v for c, v in pexp.items() if v}
        if scaled and it["status"] == "lost" and target and {c: v for c, v in exp.items() if v} != target:
            for L in sorted(range(0, 128), key=lambda x: abs(x - lvl)):
                e2 = spell_effects(sp, L)[0]
                if {c: v for c, v in e2.items() if v} == target:
                    level, exp = L, e2
                    break
        nz = {c: v for c, v in exp.items() if v}
        pnz = {c: v for c, v in pexp.items() if v}
        it.update(level=level, gives=nz, p2002_gives=pnz, other_effects=other, delta=delta,
                  columns={c: o[c] for c in set(nz) | set(pnz)})
        if it["status"] == "same":
            dup = {c: v for c, v in nz.items() if delta.get(c) == v}
            it["kind"] = "duplicated" if dup else "fine"
            it["zero"] = dup
            continue
        if nz and all(delta.get(c, 0) == v for c, v in nz.items()):
            it["kind"], it["zero"] = "flattened", dict(nz)
        elif not nz and pnz and all(delta.get(c, 0) in (0, v) for c, v in pnz.items()):
            # Our spell (= the 2001 client's record) gives nothing where P2002's gives this; the column holds
            # P2002's number, or nothing. The column does nothing in game either (see the README), so it goes too.
            it["kind"] = "spell gives 0"
            it["zero"] = {c: v for c, v in pnz.items() if delta.get(c, 0) == v}
        elif not nz and not pnz:
            it["kind"], it["zero"] = "no column effect", {}
        elif all(delta.get(c, 0) == 0 for c in set(nz) | set(pnz)):
            it["kind"], it["zero"] = "nothing in its place", {}
        else:
            # Decision C: take from each column what our spell gives, at most the column.
            it["kind"] = "mismatch"
            it["zero"] = {c: min(v, o[c]) for c, v in nz.items() if o[c] > 0}
        notes = []
        if level != lvl:
            notes.append(("level", "level %d, not P2002's %d: our %s gives %s at %d" % (
                level, lvl, sp["name"], effect_text(sp, lvl), lvl)))
        o_click = 0 < o["clickeffect"] < 3000
        o_scroll = 0 < o["scrolleffect"] < 3000
        o_proc = 0 < o["proceffect"] < 3000
        if o_click or o_scroll or o_proc:
            what = "click %d %s" % (o["clickeffect"], name_of(o["clickeffect"])) if o_click else \
                "scroll %d" % o["scrolleffect"] if o_scroll else "proc %d %s" % (o["proceffect"], name_of(o["proceffect"]))
            notes.append(("shown", "the client shows the %s instead" % what))
            if o_proc and not o_click and not o_scroll:
                rec = client_rec.get(o["proceffect"])
                counted = bool(rec) and i(rec["buffdurationformula"]) != 0
                notes.append(("proc", "proc %d goes out with effect type 2; %s" % (o["proceffect"],
                              "the client would count it as a worn spell" if counted else
                              "it has no client record with a duration, so the client counts nothing")))
        if 50 < level < 128 and level > o["reqlevel"]:
            notes.append(("gate", "level %d is above reqlevel %d: the client won't equip it below %d" % (
                level, o["reqlevel"], level)))
        it["notes"] = notes
    return items, spell_notes, bool(client_rec), have_quests, bool(wiki), rules


def client_rec_text(d):
    if not d:
        return None
    return effect_text(d, 0)


# ---------------------------------------------------------------- output

def section(it):
    """Where an item goes: 'apply' (the main transaction) or the decision block it waits in."""
    if it.get("status") == "same":
        return "doubled" if it.get("kind") == "duplicated" else None
    if it.get("status") != "lost" or it.get("kind") in (None, "no such spell"):
        return None
    if it["kind"] == "mismatch":
        return "mismatch"
    if it["known"] in ("empty", "past"):
        return "later"
    return "apply"


def update_sql(it):
    sets = ["worneffect = %d" % it["spell"], "worntype = 2", "wornlevel = %d" % it["level"],
            "wornlevel2 = %d" % it["level"]]
    where = ["id = %d" % it["id"], "worneffect <= 0" if it["status"] == "lost" else "worneffect = %d" % it["spell"]]
    change = []
    for c, v in sorted(it["zero"].items()):
        now = it["columns"][c]
        sets.append("%s = %d" % (c, now - v))
        where.append("%s = %d" % (c, now))
        change.append("%s %d -> %d" % (c, now, now - v))
    if it["status"] == "same":
        sets = sets[4:]
    if it["status"] == "same":
        comment = "%s: has worn %d %s, as in P2002; %s" % (it["name"], it["spell"], it["spell_name"], ", ".join(change))
    else:
        lvl = "level %d" % it["p2002_level"] + ("" if it["level"] == it["p2002_level"] else ", here %d" % it["level"])
        comment = "%s: P2002 worn %d %s (type %d, %s)%s" % (
            it["name"], it["spell"], it["spell_name"], it["p2002_type"], lvl, ("; " + ", ".join(change)) if change else "")
    return "UPDATE items SET %s WHERE %s;  -- %s" % (", ".join(sets), " AND ".join(where), comment.replace("*/", "* /"))


def md(s):
    return str(s).replace("|", "\\|")


def gives(d):
    return ", ".join("%s %d" % (c, v) for c, v in sorted(d.items())) or "-"


def write(items, spell_notes, have_client_rec, have_quests, have_wiki, p2002_path, rules):
    OUT.mkdir(parents=True, exist_ok=True)
    by = collections.defaultdict(list)
    for it in items:
        by[section(it)].append(it)
    lost = [it for it in items if it.get("status") == "lost"]
    st = collections.Counter(it.get("status") for it in items)
    kinds = collections.Counter(it["kind"] for it in lost)
    apply_ = by["apply"]
    ft = sorted({it["spell"] for it in lost if it.get("kind") == "spell gives 0"})
    today = time.strftime("%Y-%m-%d")

    # SQL
    q = []
    w = q.append
    w("-- Worn effects: put back the classic worn spells our item table lost, from P2002's items table.")
    w("-- Generated by tools/worn_effects/worn_effects.py on %s. Not run: review audit/worn_effects/README.md first." % today)
    w("-- Apply by hand, in the eqemu-docker folder, then reload items and spells:")
    w("--   docker compose exec -T db sh -c 'mariadb -u\"$MARIADB_USER\" -p\"$MARIADB_PASSWORD\" \"$MARIADB_DATABASE\"' < audit/worn_effects/restore_worn_effects.sql")
    w("--   ./eqctl shared-memory")
    w("-- Each UPDATE names the values it was generated from, so it changes no row if the row was edited since,")
    w("-- and a second run changes nothing. Decisions (README): %s." % "; ".join(
        "%s %s on %s (%s)" % (k, "applied" if v[0] == "apply" else "left out", v[1], v[2]) for k, v in sorted(DECISIONS.items())))
    w("")
    ids = sorted(it["id"] for sec in ("apply", "later", "mismatch", "doubled") for it in by[sec])
    w("-- Backup of every row this file can touch (left-out blocks included); a second run keeps the first copy.")
    w("CREATE TABLE IF NOT EXISTS %s AS SELECT * FROM items WHERE id IN (%s);" % (BACKUP_TABLE, ", ".join(map(str, ids))))
    if ft and applied("A"):
        w("CREATE TABLE IF NOT EXISTS %s AS SELECT * FROM spells_new WHERE id IN (%s);" % (
            BACKUP_SPELLS, ", ".join(map(str, ft))))
    w("")
    w("START TRANSACTION;")
    groups = [("flattened", "1. The columns hold exactly what the worn spell gives: restore the spell, take the columns away."),
              ("spell gives 0", "2. Flowing Thought III, IV, VI and VII: the column holds P2002's value (or nothing), but our spell,\n"
               "--    like the 2001 client's record, gives 0 mana regen. Restore the spell, take the column away; %s" % (
                   "step 5 gives the spells P2002's values." if ft and applied("A") else
                   "the column does nothing in game (Character:TrilogyEraRegen), so nothing changes in game.")),
              ("no column effect", "3. The spell gives nothing a column can hold (see invisible, ultravision, water breathing...):\n"
               "--    restore the spell; the item gains that effect."),
              ("nothing in its place", "4. Nothing in its place: restore the spell; the item gains its bonus.")]
    for kind, title in groups:
        rows = [it for it in apply_ if it["kind"] == kind]
        if not rows:
            continue
        w("")
        w("-- %s (%d items)" % (title, len(rows)))
        for it in rows:
            w(update_sql(it))
    a_lines = []
    if ft:
        for s in ft:
            n = spell_notes[s]
            a_lines.append("-- %d %s: ours and the 2001 client: %s; P2002: %s" % (s, n["name"], n["ours"], n["p2002"]))
        a_lines += spells_fix_sql(ft, p2002_path, spell_notes)
    c_lines = []
    for it in by["mismatch"]:
        c_lines.append("-- %s: spell gives %s, columns %s (P2002 columns %s)" % (
            it["name"], gives(it["gives"]), gives(it["columns"]),
            gives({c: it["columns"][c] - it["delta"].get(c, 0) for c in it["columns"]})))
        c_lines.append(update_sql(it))
    blocks = [
        ("A", "give Flowing Thought III, IV, VI and VII P2002's mana regen in spells_new.\n"
              "   The server's era mana regen then counts it; the 2001 client's own record still says 0, so its\n"
              "   mana bar jumps on each server update.", a_lines),
        ("B", "items whose worn spell the Trilogy client lacks (%d items, %d of them can be obtained).\n"
              "   The server applies the spell as it applies the columns now; the client shows nothing for it." % (
                  len(by["later"]), sum(1 for it in by["later"] if it["sources"])),
         [update_sql(it) for it in by["later"]]),
        ("C", "the columns don't match the spell (%d items). This takes from each column what the spell\n"
              "   now gives, at most the column; the README gives the totals before and after." % len(by["mismatch"]),
         c_lines),
        ("D", "items that already have the worn spell and a column that repeats it (%d items).\n"
              "   ATK counts twice today; haste doesn't (the higher value wins), so its column is only clutter." %
         len(by["doubled"]), [update_sql(it) for it in by["doubled"]])]
    step = 5
    for letter, title, lines in blocks:
        if lines and applied(letter):
            w("")
            w("-- %d. Decision %s, approved %s (%s): %s" % (step, letter, DECISIONS[letter][1], DECISIONS[letter][2],
                                                           title.replace("\n   ", "\n--    ")))
            for ln in lines:
                w(ln)
            step += 1
    w("")
    w("COMMIT;")
    w("")
    w("-- Checks. Expect %d." % len(apply_))
    w("SELECT COUNT(*) AS restored FROM items WHERE (id, worneffect) IN (%s);" % ", ".join(
        "(%d, %d)" % (it["id"], it["spell"]) for it in apply_))
    if ft and applied("A"):
        pv = p2002_table(p2002_path, "spells_new", SPELL_COLS)
        w("-- Expect %s." % ", ".join("%d %s" % (s, mana_of(pv[s])) for s in ft))
        w("SELECT id, name, %s FROM spells_new WHERE id IN (%s);" % (
            ", ".join("effect_base_value%d" % k for k in sorted({k for s in ft for k in range(1, 13)
                                                                  if i(pv[s]["effectid%d" % k]) == 15})),
            ", ".join(map(str, ft))))
    if by["doubled"] and applied("D"):
        w("-- Expect %d." % len(by["doubled"]))
        w("SELECT COUNT(*) AS cleared FROM items WHERE %s;" % " OR ".join(
            "(id = %d AND %s)" % (it["id"], " AND ".join("%s = %d" % (c, it["columns"][c] - v)
                                                         for c, v in sorted(it["zero"].items())))
            for it in by["doubled"]))
    for letter, title, lines in blocks:
        if lines and not applied(letter):
            w("")
            w("/* DECISION %s, left out on %s (%s): %s" % (letter, DECISIONS[letter][1], DECISIONS[letter][2], title)
              if letter in DECISIONS else "/* DECISION %s: %s" % (letter, title))
            w("START TRANSACTION;")
            for ln in lines:
                w(ln)
            w("COMMIT;")
            w("*/")
    (OUT / "restore_worn_effects.sql").write_text("\n".join(q) + "\n")

    # findings
    json.dump({"generated": today, "items": items, "spells": {str(k): v for k, v in spell_notes.items()}},
              open(OUT / "findings.json", "w"), indent=1, sort_keys=True)

    # README
    r = []
    w = r.append
    n_src = sum(1 for it in lost if it["sources"])
    w("# Worn effects")
    w("")
    w("Items whose classic worn spell our item table lost. P2002's items table (`%s`, a 2002 database) has %d items "
      "with a worn spell. The PEQ-derived table we started from stored many of them as plain stat columns "
      "(Chestplate of Vindication: `regen 2`, `attack 10` instead of 1499 Aura of Battle), or dropped them. Neither "
      "the Trilogy client nor the botroster can name an effect it only sees as columns." % (
          p2002_path.name, len(items)))
    w("")
    w("Generated on %s by `python3 tools/worn_effects/worn_effects.py`, which reads only. "
      "[restore_worn_effects.sql](restore_worn_effects.sql) has not been run; `findings.json` holds every item." % today)
    w("")
    era_regen = rules.get("Character:TrilogyEraRegen", "true (not in rule_values: the default)")
    era_on = era_regen.startswith("true")
    touched = apply_ + by["later"] + by["mismatch"]

    def noted(it, kind):
        return [t for k, t in it.get("notes", []) if k == kind]

    def in_game(it, after):
        """ATK, haste, HP and mana regen the server gives a player or bot for this item, today or after its SQL:
        the attack column counts twice and a worn spell once (AddItemBonuses); haste takes the higher; with
        TrilogyEraRegen the regen columns count nothing and a worn spell below 3000 counts when the item has no
        click, scroll or proc (GetEraWornEffectValue)."""
        cols = {c: v - (it["zero"].get(c, 0) if after else 0) for c, v in it["columns"].items()}
        spell = it["gives"] if (after or it["status"] == "same") else {}
        era_worn = spell if it["spell"] < 3000 and not noted(it, "shown") else {}
        return {"ATK": 2 * cols.get("attack", 0) + spell.get("attack", 0),
                "haste": max(cols.get("haste", 0), spell.get("haste", 0)),
                "HP regen": era_worn.get("regen", 0) if era_on else cols.get("regen", 0) + spell.get("regen", 0),
                "mana regen": era_worn.get("manaregen", 0) if era_on else
                cols.get("manaregen", 0) + spell.get("manaregen", 0)}

    def today_after(it):
        a, b = in_game(it, False), in_game(it, True)
        return ", ".join("%s %d → %d" % (k, a[k], b[k]) for k in a if a[k] or b[k]) or "-"

    w("## Summary")
    w("")
    w("| P2002 items with a worn spell | %d |" % len(items))
    w("|---|--:|")
    w("| Not in our database | %d |" % st["not in our database"])
    w("| Same worn spell | %d |" % st["same"])
    w("| A different worn spell | %d |" % st["different"])
    w("| **No worn spell in ours** | **%d** |" % len(lost))
    for k, label in (("flattened", "the columns hold exactly what the spell gives"),
                     ("spell gives 0", "our spell gives 0, P2002's gives mana regen (Flowing Thought III, IV, VI, VII)"),
                     ("no column effect", "the spell has nothing a column can hold (vision, breathing)"),
                     ("nothing in its place", "nothing in its place"),
                     ("mismatch", "the columns don't match the spell")):
        w("| &nbsp;&nbsp;%s | %d |" % (label, kinds[k]))
    w("")
    kn = collections.Counter(it["known"] for it in lost)
    w("Of the %d, %d have a spell that is in the 2001 `spdat.eff`, %d one that `./eqctl patch-client` adds, %d one "
      "below 3000 with an empty client record and %d one of 3000 or above. %d can be obtained in game (the spell "
      "audit's rules: loot of NPCs that spawn in an era zone, their merchants, recipes whose ingredients can be had, "
      "quest scripts that run)%s." % (
          len(lost), kn["client"], kn["patch"], kn["empty"], kn["past"], n_src,
          "" if have_quests else "; quest scripts were not found, so they were not counted"))
    w("")
    def status(letter):
        if letter not in DECISIONS:
            return "to decide (commented out)"
        how, when, why = DECISIONS[letter]
        return ("in the main transaction (approved %s)" if how == "apply" else "left out, commented (%s, " + why + ")") % when

    w("| SQL | Items | Can be obtained | What it does | Status |")
    w("|---|--:|--:|---|---|")
    w("| Main transaction | %d | %d | Restores the spell where the client knows it and the columns match; takes the "
      "matching columns away | to apply |" % (len(apply_), sum(1 for it in apply_ if it["sources"])))
    if ft:
        w("| Decision A | %d spells | | Gives Flowing Thought III, IV, VI, VII P2002's mana regen in `spells_new` | %s |" % (
            len(ft), status("A")))
    for letter, rows, what in (
            ("B", by["later"], "The same, for items whose spell the client lacks"),
            ("C", by["mismatch"], "Columns that don't match the spell"),
            ("D", by["doubled"], "Items that already have the spell, and a column that repeats it")):
        w("| Decision %s | %d | %d | %s | %s |" % (letter, len(rows), sum(1 for it in rows if it["sources"]), what,
                                                  status(letter)))
    w("")
    w("Apply with the command at the top of the SQL, then `./eqctl shared-memory`. Every row the file can touch is "
      "copied first, to `%s`%s. The checks after the transaction say what to expect." % (
          BACKUP_TABLE, " and `%s`" % BACKUP_SPELLS if ft and applied("A") else ""))
    w("")
    w("## What the SQL changes in game")
    w("")
    counted = [it for it in apply_ if not noted(it, "shown")]
    regen = [it for it in counted if it["gives"].get("regen")]
    mana = [it for it in counted if it["gives"].get("manaregen")]
    atk = [it for it in apply_ if it["zero"].get("attack")]
    haste = [it for it in apply_ if it["zero"].get("haste")]
    zero_ft = [it for it in apply_ if it["kind"] == "spell gives 0"]
    gained = [it for it in apply_ if it["kind"] in ("no column effect", "nothing in its place")]
    w("For players and bots (the server's numbers; the client now also knows each effect, except where noted):")
    w("")
    if era_on:
        w("- **HP regen, %d items** (Aura of Battle, Regeneration, Fungal Regrowth...): starts to count. With "
          "`Character:TrilogyEraRegen` on, regen ignores the `regen` column today." % len(regen))
        w("- **Mana regen, %d items** (Flowing Thought I, II, V...): starts to count, the largest one only, as in the "
          "client." % len(mana))
    else:
        w("- **HP regen, %d items; mana regen, %d items**: unchanged (`Character:TrilogyEraRegen` is off, so the "
          "server counts the column today and the spell after)." % (len(regen), len(mana)))
    w("- **ATK, %d items**: the server gives the spell's ATK once, half of today's: today it adds the `attack` "
      "column twice (below). The 2001 client, which had no ATK at all for these, now counts the same." % len(atk))
    w("- **Haste, %d items**: unchanged; the higher value wins either way." % len(haste))
    if zero_ft and applied("A") and era_on:
        ft_counted = [it for it in zero_ft if not noted(it, "shown")]
        w("- **Flowing Thought III, IV, VI, VII, %d items** (decision A): mana regen starts to count, P2002's "
          "values, the largest one only. The client's own records still give 0, so its mana bar jumps on each server "
          "update%s." % (len(ft_counted), "" if len(ft_counted) == len(zero_ft) else
                         "; %s has a proc, so neither side counts it" % ", ".join(
                             md(it["name"]) for it in zero_ft if noted(it, "shown"))))
    elif zero_ft:
        w("- **Flowing Thought III, IV, VI, VII, %d items**: nothing changes: the spell gives 0 and the column is "
          "ignored (decision A)." % len(zero_ft))
    if by["doubled"] and applied("D"):
        w("- **Decision D, %d items**: %s." % (len(by["doubled"]), "; ".join(
            "%s %s" % (md(it["name"]), today_after(it)) for it in by["doubled"])))
    if gained:
        w("- **Gained, %d items**: %s." % (len(gained), "; ".join(
            "%d %s: %s" % (it["id"], md(it["name"]), fmt_cols(it["gives"], it["other_effects"])) for it in gained)))
    w("")
    w(EXPLAIN)
    with_rec = {s: n for s, n in spell_notes.items() if n["client"] is not None}
    if with_rec:
        off = [s for s, n in with_rec.items() if n["client"] != n["ours"]]
        nodur = [s for s, n in with_rec.items() if not n["client_duration"]]
        w("- **Checked** against `backups/client/spdat.eff.2001-08-22`: %s%s" % (
            "for the %d spells here that the client has, our `spells_new` gives what its record gives" % len(with_rec)
            if not off else "these spells differ from the client's record: %s" % ", ".join(
                "%s %s (ours %s, client %s)" % (s, with_rec[s]["name"], with_rec[s]["ours"], with_rec[s]["client"])
                for s in sorted(off)),
            ", and every record has a duration formula." if not nodur else
            "; no duration formula, so the client doesn't count them: %s." % ", ".join(map(str, sorted(nodur)))))
    else:
        w("- The 2001 `spdat.eff` was not found (`backups/client/spdat.eff.2001-08-22`), so the client's records "
          "were not compared.")
    w("")
    w("## Decisions")
    w("")
    if ft:
        w("### A. Flowing Thought III, IV, VI and VII give 0 mana regen")
        w("")
        w("**Status: %s.**" % status("A"))
        w("")
        w("| Spell | Ours | 2001 client | P2002 | Items |")
        w("|---|---|---|---|--:|")
        for s in ft:
            n = spell_notes[s]
            w("| %d %s | %s | %s | %s | %d |" % (s, md(n["name"]), md(n["ours"]), md(n["client"] or "(no file)"),
                                               md(n["p2002"]), sum(1 for it in lost if it["spell"] == s)))
        w("")
        others = sorted((s, n) for s, n in spell_notes.items() if n["name"].startswith("Flowing Thought") and s not in ft)
        w("Our `spells_new` and the August 2001 `spdat.eff` agree: these four have an empty mana regen slot, while "
          "%s. P2002 fills the gaps. The items' `manaregen` column holds P2002's number and does nothing in "
          "game today (`Character:TrilogyEraRegen` is %s: mana regen counts only worn spells, like the client, "
          "`Mob::CalcEraManaRegen` in `zone/client_mods.cpp`). Without block A, the main transaction restores the spell "
          "and clears the column, and nothing changes in game. Block A gives the four spells P2002's values in "
          "`spells_new`: the server then counts them, but the client's own mana tick (0x42731c) reads its "
          "record and still sees 0, so the mana bar jumps on every server update. Following the client would "
          "mean leaving block A out; making the client agree would mean rewriting those four records of its own "
          "file, which `./eqctl patch-client` doesn't do (it fills empty records)." % (
              ", ".join("%s gives %s" % (n["name"], n["ours"]) for _, n in others), era_regen))
        w("")
    w("### B. The client lacks the spell (%d items)" % len(by["later"]))
    w("")
    w("**Status: %s.**" % status("B"))
    w("")
    later_spells = collections.Counter((it["spell"], it["spell_name"], it["known"]) for it in by["later"])
    w("| Spell | Client | Items | Can be obtained |")
    w("|---|---|--:|--:|")
    for (s, nm, k), n in sorted(later_spells.items()):
        w("| %d %s | %s | %d | %d |" % (s, md(nm), KNOWN_TEXT[k], n,
                                        sum(1 for it in by["later"] if it["spell"] == s and it["sources"])))
    w("")
    w("Spells past the 2001 client: Vengeance, the Auras of Daring, Bravery and Valor and the like. The server "
      "would apply them as it applies the columns now (with the ATK column counted once instead of twice); the "
      "client can't name them: an id of 3000 or more never reaches it, a lower one arrives with no record. %s" % (
          "None of these items can be obtained, so the block only matters for the database and the botroster."
          if not any(it["sources"] for it in by["later"]) else
          "Restoring them adds them to the spell audit's findings for the items that can be obtained."))
    w("")
    w("### C. The columns don't match the spell (%d items)" % len(by["mismatch"]))
    w("")
    w("**Status: %s.** None can be obtained, none has a P99 wiki era tag, all need level 65 or more%s." % (
        status("C"), "" if all(it["reqlevel"] >= 65 for it in by["mismatch"]) else " (not all: check reqlevel)"))
    w("")
    if by["mismatch"]:
        w("| Item | Worn spell | Our spell gives | P2002's gives | Our columns | P2002 columns | Server today → after block C | Can be obtained |")
        w("|---|---|---|---|---|---|---|---|")
        for it in by["mismatch"]:
            w("| %d %s | %d %s | %s | %s | %s | %s | %s | %s |" % (
                it["id"], md(it["name"]), it["spell"], md(it["spell_name"]), fmt_cols(it["gives"]),
                fmt_cols(it["p2002_gives"]), gives(it["columns"]),
                gives({c: it["columns"][c] - it["delta"].get(c, 0) for c in it["columns"]}),
                today_after(it), ", ".join(it["sources"]) or "no"))
        w("")
        w("Block C restores the spell and takes from each column what our spell gives, at most the column. P2002 "
          "has none of these columns, so its items give only the spell; clearing the whole column instead would "
          "match P2002.")
        w("")
    w("### D. Already doubled (%d items)" % len(by["doubled"]))
    w("")
    w("**Status: %s.**" % status("D"))
    w("")
    if by["doubled"]:
        w("| Item | Worn spell | Spell gives | Column that repeats it | Server today → after block D | Can be obtained |")
        w("|---|---|---|---|---|---|")
        for it in by["doubled"]:
            w("| %d %s | %d %s | %s | %s | %s | %s |" % (
                it["id"], md(it["name"]), it["spell"], md(it["spell_name"]), fmt_cols(it["gives"]), gives(it["zero"]),
                today_after(it), ", ".join(it["sources"]) or "no"))
        w("")
        w("These already have their P2002 worn spell and a column that repeats part of it. ATK adds up: the "
          "column twice, the spell once. Haste doesn't, the higher value wins, so a haste column is only clutter. "
          "Block D takes the repeated columns away; the ATK left is the spell's, which is what the client counts.")
        w("")
    w("### Also noted")
    w("")
    clicks = [it for it in touched if noted(it, "shown")]
    procs = [it for it in touched if noted(it, "proc")]
    gates = [it for it in touched if noted(it, "gate")]
    diff = [it for it in items if it.get("status") == "different"]
    for it in diff:
        w("- %d %s: P2002 has %d %s (%s), ours %d %s (%s). Left alone." % (
            it["id"], md(it["name"]), it["spell"], md(it["spell_name"]), md(fmt_cols(it["gives"], it["other_effects"])),
            it["ours_worn"], md(it["ours_worn_name"]), md(it["ours_worn_text"])))
    for it in items:
        if it.get("status") == "not in our database":
            w("- %d %s (worn %d %s): not in our item table." % (it["id"], md(it["name"]), it["spell"],
                                                              md(it["p2002_spell_name"] or "")))
    haste_lvl = [it for it in apply_ if it["spell"] == 998 and it["level"] != it["p2002_level"]]
    odd = [it for it in haste_lvl if it["level"] != it["p2002_level"] - 1]
    if haste_lvl:
        w("- Haste (998) is `101 + level`, capped at 150, so it gives level + 1 percent, in our `spells_new` and in "
          "the 2001 client's record (formula 102, 0x42351a); P2002 changed the base to 100. P2002's item levels "
          "follow the 2001 rule for some items (Flowing Black Silk Sash: level 20, 21%%) and its own for others "
          "(Swirlspine Belt: level 16, 16%%). The SQL gives every haste item the level that keeps its haste column's "
          "percentage (with no column, P2002's), so no haste changes: %d of the %d get a level one below P2002's%s." % (
              len(haste_lvl) - len(odd), sum(1 for it in apply_ if it["spell"] == 998),
              "".join("; %d %s has level %d in P2002 and gets %d for its %d%%" % (
                  it["id"], md(it["name"]), it["p2002_level"], it["level"], it["gives"]["haste"]) for it in odd)))
    w("- The server takes `wornlevel` as the spell's caster level and the client as its effect level; the client "
      "also refuses to equip an item whose effect level is 51 to 127 and above the player's (`CanUseItem`, "
      "0x41ba72). %s" % ("Every restored level above 50 is at most the item's `reqlevel`, so that adds no new limit."
                          if not gates else "See the items below."))
    if clicks:
        w("- The Trilogy item carries one effect, click before scroll before proc before worn "
          "(`BuildClassicItemFromInst`, `zone/trilogy_client.cpp`), so the client neither shows nor counts the worn "
          "spell of %s. The server still applies it." % "; ".join(
              "%d %s (%s)" % (it["id"], md(it["name"]), noted(it, "shown")[0][len("the client shows the "):-len(" instead")])
              for it in clicks))
    if procs:
        w("- Odd, not changed: for an item with a proc, `BuildClassicItemFromInst` sends the proc spell with "
          "`Worn.Type` as its effect type when that is set, and `click_effect_type` 2. Once an item with a proc has a "
          "worn spell, the client's worn sums (0x4238a2, 0x425c48) read its proc spell as a worn effect if the "
          "proc's record has a duration formula. Here: %s." % "; ".join(
              "%d %s: %s" % (it["id"], md(it["name"]), noted(it, "proc")[0]) for it in procs))
    if gates:
        w("- The client would refuse to equip these below their effect level: %s." % "; ".join(
            "%d %s: %s" % (it["id"], md(it["name"]), noted(it, "gate")[0]) for it in gates))
    w("- The 2001 client counts only the largest worn mana regen (0x425c48), so Flowing Thoughts don't stack. "
      "`Mob::GetEraWornEffectValue` does the same.")
    w("")
    w("## The items")
    w("")
    w("The level column gives the level the SQL sets, with P2002's in brackets where they differ. "
      "Columns are what the SQL changes.")
    for title, rows in (("Main transaction", apply_), ("Decision B: the client lacks the spell", by["later"])):
        w("")
        w("### %s (%d)" % (title, len(rows)))
        w("")
        w("| Item | Worn spell | Level | Gives | Columns | Can be obtained | P99 wiki | Notes |")
        w("|---|---|--:|---|---|---|---|---|")
        for it in sorted(rows, key=lambda x: (x["spell"], x["name"])):
            chg = ", ".join("%s %d → %d" % (c, it["columns"][c], it["columns"][c] - v) for c, v in sorted(it["zero"].items()))
            lv = "%d" % it["level"] + ("" if it["level"] == it["p2002_level"] else " (%d)" % it["p2002_level"])
            w("| %d %s | %d %s | %s | %s | %s | %s | %s | %s |" % (
                it["id"], md(it["name"]), it["spell"], md(it["spell_name"]), lv,
                md(fmt_cols(it["gives"], it["other_effects"])), chg or "-", ", ".join(it["sources"]) or "no",
                md(it["era"] or "-"),
                md("; ".join(t for k, t in it["notes"] if k != "level"))))
    w("")
    w("## The spells")
    w("")
    w("The worn spells of the %d items, as `spells_new` stores them (HP regen is effect 0, ATK 2, haste 11 as "
      "100 + percent, mana regen 15)." % len(lost))
    w("")
    w("| Spell | Client | Ours | P2002, where it differs | Items |")
    w("|---|---|---|---|--:|")
    label = {"client": "2001 file", "patch": "patch-client", "empty": "empty record", "past": "3000 or above"}
    for s, n in sorted(spell_notes.items()):
        cnt = sum(1 for it in lost if it["spell"] == s)
        if not cnt:
            continue
        w("| %d %s | %s | %s | %s | %d |" % (s, md(n["name"]), label[n["known"]], md(n["ours_raw"]),
                                           md(n["p2002_raw"] if n["p2002_raw"] != n["ours_raw"] else "same"), cnt))
    if not have_wiki:
        w("")
        w("The P99 wiki cache (`tools/quest_audit/.cache`) was not found, so the era column is empty.")
    (OUT / "README.md").write_text("\n".join(r) + "\n")
    return by


def spells_fix_sql(ids, p2002_path, spell_notes):
    """P2002's mana regen values for these spells, guarded by the values ours holds now (same slots)."""
    p = p2002_table(p2002_path, "spells_new", SPELL_COLS)
    out = []
    for s in ids:
        ours = spell_notes[s]["slots"]
        theirs = {k: i(p[s]["effect_base_value%d" % k]) for k in range(1, 13) if i(p[s]["effectid%d" % k]) == 15}
        if set(ours) != set(theirs):
            out.append("-- %d %s: P2002 has mana regen in other effect slots (%s, ours %s); not written" % (
                s, spell_notes[s]["name"], sorted(theirs), sorted(ours)))
            continue
        out.append("UPDATE spells_new SET %s WHERE id = %d AND name = '%s' AND %s;" % (
            ", ".join("effect_base_value%d = %d" % (k, v) for k, v in sorted(theirs.items())), s,
            p[s]["name"].replace("\\", "\\\\").replace("'", "''"),
            " AND ".join("effectid%d = 15 AND effect_base_value%d = %d" % (k, k, v) for k, v in sorted(ours.items()))))
    return out


EXPLAIN = """## How the server and the client use a worn spell

- **Server.** `Mob::AddItemBonuses` (`zone/bonuses.cpp`) adds the item's stat columns and then, when `worntype` is
  2, the worn spell through `ApplySpellsBonuses` at `wornlevel`. A spell and a column that give the same bonus
  both count: ATK adds up; haste takes the higher of the two, so it doesn't double.
- **The ATK column counts twice.** Not changed here: `AddItemBonuses` adds `item->Attack` in the level block
  (`b->ATK += item->Attack`, about line 293) and again in the ATK cap block below it (about line 419), both from
  the 2023 refactor. An Aura of Battle item gives 20 ATK today from its `attack 10`; with the spell back and the
  column cleared it gives 10, the spell's value, which the client counts too. Items that keep an `attack` column
  still get it twice until the server is fixed.
- **Regen.** With `Character:TrilogyEraRegen` on, players' and bots' HP and mana regen follow the 2001 client's
  own tick (`Mob::CalcEraHPRegen`, `Mob::CalcEraManaRegen`, `zone/client_mods.cpp`): it counts worn spells
  (`Mob::GetEraWornEffectValue`, the largest one for mana) and ignores the `regen` and `manaregen` columns. So the
  flattened regen of these items gives nothing in game today; restoring the spell turns it on.
- **Client.** The Trilogy item (`ClassicItem_Struct`) has no regen, ATK or haste field: the client knows a worn
  bonus only through `effect1`. It adds the worn spells of the 21 equipment slots itself (0x4238a2 and 0x425c48)
  when the effect type is 2, the spell id is below 3000 and its record exists with a duration formula.
  `zone/trilogy_client.cpp` sends a worn spell only below 3000, and only when the
  item has no click, scroll or proc.
- **The fix.** Set `worneffect`, `worntype` 2 and `wornlevel` (`wornlevel2` too) to P2002's values, and take away
  exactly the columns the spell repeats. The spell's values are read from our `spells_new`, which is what the
  server applies."""


def main():
    path = Path(sys.argv[sys.argv.index("--p2002") + 1]) if "--p2002" in sys.argv else P2002
    if not path.is_file():
        sys.exit("P2002 dump not found: %s (give it with --p2002)" % path)
    items, spell_notes, have_rec, have_quests, have_wiki, rules = analyse(path)
    by = write(items, spell_notes, have_rec, have_quests, have_wiki, path, rules)
    print("wrote %s: %d to apply, %d later spells, %d mismatches, %d doubled" % (
        OUT.relative_to(REPO), len(by["apply"]), len(by["later"]), len(by["mismatch"]), len(by["doubled"])))


if __name__ == "__main__":
    main()
