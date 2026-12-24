#!/usr/bin/env python3
"""Spell audit: every spell id the database and the quests use, checked against the Trilogy client's spdat.eff.

    python3 tools/spell_audit/spell_audit.py              read the live database, write audit/spells/
    python3 tools/spell_audit/spell_audit.py --spdat FILE  re-read the 2001 client file into client_spells.json first
    python3 tools/spell_audit/spell_audit.py --p2002 FILE  read era item spells from this P2002 dump (default:
                                                           ~/Downloads/P2002_quests_DB/P2002_Final.sql if there)

Reads only. Needs the db container running (docker compose exec db). The client side is client_spells.json,
the id and name of every filled record of the August 2001 spdat.eff (eqgame.exe 0x48760d reads record id at
id * 0x260), plus the records ./eqctl patch-client adds (PATCH_SPELLS in tools/spdat/spdat.py): the audit checks
against the patched file players are told to install.
"""
import collections
import csv
import io
import json
import os
import pickle
import re
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "audit", "spells")
QUESTS = os.path.join(ROOT, "content", "quests")
WIKI = os.path.join(ROOT, "tools", "quest_audit", ".cache")
CLIENT = os.path.join(HERE, "client_spells.json")
CACHE = os.path.join(HERE, ".cache")
# Project 2002's database dump: a 2002-era item table, read for the spell each era item had then.
P2002 = os.path.expanduser("~/Downloads/P2002_quests_DB/P2002_Final.sql")
ITEM_SPELL_COLS = ("clickeffect", "proceffect", "worneffect", "focuseffect", "scrolleffect", "bardeffect")
# The zones of this era: the quest audit's manifests (classic, Kunark, Velious). NPCs elsewhere can't be met.
MANIFESTS = os.path.join(ROOT, "audit", "manifests")
RECORD = 0x260
LEVEL_CAP = 60
# Effects whose base value is the id of another spell the server casts.
CHAIN = {85: "weapon proc buff", 201: "ranged proc buff", 289: "cast on fade", 323: "defensive proc buff",
         373: "cast on fade", 374: "apply effect", 377: "cast on fade", 386: "cast on curer", 387: "cast on cure",
         406: "cast on numhits fade"}
# Bot spell lists of classes the 2001 client doesn't have.
SKIP_BOT_LISTS = {3015: "Beastlord bot (no Beastlord in this client)"}
# Later-expansion spells, left out of the audit (decided 2026-12-20). Each uses an effect or target type no spell of the
# 2001 spdat.eff uses (tools/spdat/spdat.py fit), and none belongs to this era.
OUT_OF_ERA_SPELLS = {
    2049: "Bind Affinity", 2522: "Grow", 2553: "Minor Familiar", 2555: "Lesser Familiar",
    2602: "Song of Sustenance", 2603: "Amplification", 2605: "Selo`s Accelerating Chorus",
    2609: "Chorus of Replenishment", 2626: "Spirit of Zehkes", 2631: "Spirit of Khati Sha",
    3681: "Aria of Innocence", 4074: "Guard of Alendar", 4159: "Sonic Blast",
    6897: "Bristlebane's Surprise", 7189: "Wave of Fire",
}


def patch_spells():
    """PATCH_SPELLS from tools/spdat/spdat.py: the records ./eqctl patch-client adds to the 2001 file."""
    import importlib.util
    spec = importlib.util.spec_from_file_location("spdat", os.path.join(ROOT, "tools", "spdat", "spdat.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return list(mod.PATCH_SPELLS), dict(mod.COPIES)


def read_spdat(path):
    data = open(path, "rb").read()
    out = {}
    for i in range(len(data) // RECORD):
        rec = data[i * RECORD:(i + 1) * RECORD]
        if any(rec):
            out[str(i)] = rec[:64].split(b"\0")[0].decode("latin1")
    json.dump(out, open(CLIENT, "w"), indent=0, ensure_ascii=False)


def sql(query):
    p = subprocess.run(["docker", "compose", "exec", "-T", "db", "sh", "-c",
                        'exec mariadb -uroot -p"$MARIADB_ROOT_PASSWORD" -B "$MARIADB_DATABASE"'],
                       input=query, capture_output=True, text=True, cwd=ROOT, check=True)
    return list(csv.DictReader(io.StringIO(p.stdout), delimiter="\t", quoting=csv.QUOTE_NONE))


def i(v):
    try:
        return int(v)
    except (TypeError, ValueError):
        return 0


def load():
    eff = ",".join("effectid%d,effect_base_value%d" % (n, n) for n in range(1, 13))
    d = {
        "spells": sql("SELECT id,name,RecourseLink,targettype,%s FROM spells_new" % eff),
        "spawning": sql("SELECT DISTINCT se.npcID, s.zone FROM spawnentry se JOIN spawn2 s ON s.spawngroupID=se.spawngroupID "
                        "WHERE se.chance>0 AND s.id NOT IN (SELECT spawn2_id FROM spawn2_disabled WHERE disabled=1)"),
        "npcs": sql("SELECT id,name,level,npc_spells_id,loottable_id,merchant_id FROM npc_types"),
        "lists": sql("SELECT id,name,parent_list,attack_proc,range_proc,defensive_proc FROM npc_spells"),
        "entries": sql("SELECT id,npc_spells_id,spellid,type,minlevel,maxlevel FROM npc_spells_entries"),
        "bot_entries": sql("SELECT id,npc_spells_id,spell_id AS spellid,type,minlevel,maxlevel FROM bot_spells_entries"),
        "playerbot_classes": sql("SELECT class,npc_spells_id FROM playerbot_classes"),
        "items": sql("SELECT id,Name,clickeffect,proceffect,worneffect,focuseffect,scrolleffect,bardeffect FROM items "
                     "WHERE clickeffect>0 OR proceffect>0 OR worneffect>0 OR focuseffect>0 OR scrolleffect>0 OR bardeffect>0"),
        "loot": sql("SELECT DISTINCT le.item_id, lt.loottable_id FROM lootdrop_entries le JOIN loottable_entries lt "
                    "ON lt.lootdrop_id=le.lootdrop_id WHERE le.chance>0 AND lt.probability>0"),
        "merchant": sql("SELECT DISTINCT item, merchantid FROM merchantlist"),
        "other": sql("SELECT item_id AS item, 'start' AS src FROM starting_items UNION SELECT item, 'ground' FROM ground_spawns "
                     "UNION SELECT Itemid, 'forage' FROM forage UNION SELECT Itemid, 'fishing' FROM fishing"),
        "recipes": sql("SELECT e.recipe_id, e.item_id, e.componentcount, e.successcount, e.iscontainer "
                       "FROM tradeskill_recipe_entries e JOIN tradeskill_recipe r ON r.id=e.recipe_id WHERE r.enabled=1"),
        "traps": sql("SELECT id,zone,effect,effectvalue FROM traps"),
    }
    return d


NO_ITEMS = re.compile(r"\b(?:moveto|move_to|movepc|MovePC|spawn2|unique_spawn|creategroundobject|crosszone\w*|"
                      r"signalwith|depopall|set_timer|settimer|setglobal|set_global|SetPosition|GMMove)\b", re.I)
NPC_ID = re.compile(r"(?:spawn2|unique_spawn|spawn|signalwith|signal|depopall|isnpcspawned|GetMobByNpcTypeID|"
                    r"GetNPCByNPCTypeID|CountByNPCTypeID|GetNPCTypeID\(\)\s*==)\s*\(?\s*(\d{4,6})")
QSPAWN = re.compile(r"(?:quest::|eq\.)(?:spawn2|unique_spawn|spawn)\s*\(\s*(\d+)")
CALL = re.compile(r"\b(CastSpell|SpellFinished|castspell|selfcast|self_cast|cast_spell|ScribeSpell|scribespell|"
                  r"ApplySpell\w*|AddBuff|BuffFadeBySpellID|FindBuff|MemSpell|CastToClient|SpellEffect)\s*\(\s*([^,)]+)(?:,\s*([^,)]+))?", re.I)


def scan_quests():
    calls, tokens = [], collections.defaultdict(set)
    for d, _, files in os.walk(QUESTS):
        for f in files:
            if not f.endswith((".pl", ".lua")):
                continue
            path = os.path.join(d, f)
            rel = os.path.relpath(path, QUESTS)
            text = open(path, encoding="latin1").read()
            for ln, line in enumerate(text.split("\n"), 1):
                code = line.split("#")[0] if f.endswith(".pl") else line.split("--")[0]
                # Item ids a script may give or take: numbers outside comments, minus the NPC ids it spawns,
                # signals or looks up (those share the item ids' range and made Lake Rathetear look full of items).
                # Lines that move, spawn or signal carry coordinates and NPC ids, never an item; negative numbers
                # are coordinates too.
                if NO_ITEMS.search(code):
                    continue
                npc_ids = {m.group(1) for m in NPC_ID.finditer(code)}
                tokens[rel].update(int(n) for n in re.findall(r"(?<![\w.\-])(\d{4,6})(?![\w.])", code) if n not in npc_ids)
                for m in CALL.finditer(code):
                    a = m.group(2).strip().strip("\"'")
                    b = (m.group(3) or "").strip().strip("\"'")
                    if a.isdigit():
                        calls.append((rel, ln, m.group(1), int(a), line.strip()[:140]))
                    elif m.group(1) == "castspell" and b.isdigit() and "userid" in a.lower():
                        # quest::castspell(spell_id, target_id) (zone/embparser_api.cpp:319): with the
                        # arguments swapped it casts the spell whose id is the player's entity id.
                        calls.append((rel, ln, "castspell arguments swapped", int(b), line.strip()[:140]))
    return calls, tokens


def wiki_pages():
    """norm(title) -> categories of every P99 wiki page (aliases included), or None without the wiki cache.

    The wiki tags its pages by era: "Classic Era", "Velious Era", "Chardok Revamp Era" and so on, every one of
    them P99 content, or "Non-P99 Content". The tag, not having a page, says whether something is in this era."""
    for f in sorted(os.listdir(WIKI)) if os.path.isdir(WIKI) else []:
        if f.startswith("wiki_") and f.endswith(".pickle"):
            pages, alias = pickle.load(open(os.path.join(WIKI, f), "rb"))
            out = {norm(k): (p.get("cats") or []) if isinstance(p, dict) else [] for k, p in pages.items()}
            for a, t in alias.items():
                out.setdefault(norm(a), out.get(norm(t), []))
            effects = {}
            for k, p in pages.items():
                if isinstance(p, dict) and "Items" in (p.get("cats") or []):
                    m = WIKI_EFFECT.search(re.sub(r"<[^>]+>", " ", p.get("body", "")))
                    if m:
                        effects[norm(k)] = re.sub(r"\s+", " ", m.group(1)).strip()
            for a, t in alias.items():
                if norm(t) in effects:
                    effects.setdefault(norm(a), effects[norm(t)])
            return out, effects
    return None, {}


# The item box on a P99 wiki item page: "Effect: Force Shock (Combat, Casting Time: Instant) at Level 40".
WIKI_EFFECT = re.compile(r"Effect:\s*([^(<\n]+?)\s*\(")


def p2002_items(path):
    """item id -> {column: spell id} for the spell columns of P2002's items table, cached in .cache/."""
    if not path or not os.path.isfile(path):
        return None
    st = os.stat(path)
    cache = os.path.join(CACHE, "p2002_items_%d_%d.json" % (st.st_size, int(st.st_mtime)))
    if os.path.isfile(cache):
        return {int(k): v for k, v in json.load(open(cache)).items()}
    cols, out, inside = [], {}, False
    for line in open(path, encoding="latin1"):
        if line.startswith("CREATE TABLE IF NOT EXISTS `items` ("):
            inside, cols = True, []
            continue
        if not inside:
            continue
        if line.startswith("CREATE TABLE"):
            break
        m = re.match(r"\s*`(\w+)`", line)
        if m and not line.lstrip().startswith("("):
            cols.append(m.group(1))
            continue
        row = line.strip()
        if row.startswith("("):
            vals = next(csv.reader([row.strip("(),;")], quotechar="'", escapechar="\\", skipinitialspace=True))
            d = dict(zip(cols, vals))
            try:
                out[int(d["id"])] = {c: int(d[c]) for c in ITEM_SPELL_COLS if c in d}
            except (KeyError, ValueError):
                pass
    os.makedirs(CACHE, exist_ok=True)
    json.dump(out, open(cache, "w"))
    return out


def era_tag(cats):
    return next((c for c in cats if c.endswith(" Era")), None)


def item_era(wiki, item, kind, spell):
    """Why an item is era content, or "" if it isn't: its own wiki page has an era tag, or, for a spell scroll
    without a page, the spell's page has one (the wiki has one page per spell, not per scroll)."""
    tag = era_tag(wiki.get(norm(item), []))
    if tag:
        return "item page, %s" % tag
    if kind == "scroll":
        cats = wiki.get(norm(spell), [])
        tag = era_tag(cats) if "Spells" in cats else None
        if tag:
            return "spell page, %s" % tag
    return ""


def norm(s):
    return re.sub(r"[^a-z0-9]", "", s.lower().replace("`", "'"))


def main():
    if "--spdat" in sys.argv:
        read_spdat(sys.argv[sys.argv.index("--spdat") + 1])
    client = {int(k): v for k, v in json.load(open(CLIENT)).items()}
    d = load()
    SP = {i(r["id"]): r for r in d["spells"]}
    patch, copies = patch_spells()
    added = {s: SP[copies.get(s, s)]["name"] for s in patch if copies.get(s, s) in SP and s not in client}
    client.update(added)
    # COPIES the server doesn't have yet: repoint.sql starts with the INSERT that makes them.
    # A copy may replace a later spell's row (no empty slot left), so it is pending until the row holds the source.
    pending_copies = {s: c for s, c in copies.items() if c in SP and (s not in SP or SP[s]["name"] != SP[c]["name"])}
    replaced = {s: SP[s]["name"] for s in pending_copies if s in SP}
    wiki, wiki_effect = wiki_pages()
    p2002 = p2002_items(sys.argv[sys.argv.index("--p2002") + 1] if "--p2002" in sys.argv else P2002)

    def era_sources(iid, item, col, s):
        """What the era sources say this item column should cast, when it isn't s: P2002's item table (a 2002-era
        database, so evidence, not the truth) and the Effect line of the item's P99 wiki page. Returns
        ({source: (id or None, name)}, agreed id or None); agreed only when both name the same client spell."""
        out = {}
        if p2002 and iid in p2002:
            v = p2002[iid].get(col, 0)
            if v > 0 and v != s:
                out["P2002"] = (v if known(v) else None, name(v))
        w = wiki_effect.get(norm(item)) if col != "focuseffect" else None
        if w and norm(w) == norm(name(s)):
            if out:
                out["P99 wiki"] = (None, w + " (as now)")
        elif w:
            hit = byname.get(w.strip().lower())
            out["P99 wiki"] = (min(hit) if hit else None, w)
        ids = {v[0] for v in out.values()}
        agreed = ids.pop() if len(out) == 2 and len(ids) == 1 and None not in ids else None
        return out, agreed

    def known(s):
        return s in client

    def name(s):
        return SP[s]["name"] if s in SP else "(no such spell)"

    def effects(s):
        r = SP.get(s)
        return [(i(r["effectid%d" % n]), i(r["effect_base_value%d" % n])) for n in range(1, 13)
                if r and i(r["effectid%d" % n]) not in (254, 0)] if r else []

    def chained(s):
        """Unknown spells a known spell makes the server cast (not recourse: the server translates those)."""
        return [(CHAIN[e], b) for e, b in effects(s) if e in CHAIN and b > 0 and not known(b)]

    byname = collections.defaultdict(list)
    for s in client:
        byname[client[s].strip().lower()].append(s)

    def twin(s):
        hit = byname.get(name(s).strip().lower())
        return min(hit) if hit else None

    def candidate(s):
        """Nearest client spell with the same effect types and target type: a hint, never applied."""
        e = dict(effects(s))
        if not e or s not in SP:
            return None
        best = None
        for c in client:
            if c not in SP or set(dict(effects(c))) != set(e) or SP[c]["targettype"] != SP[s]["targettype"]:
                continue
            ce = dict(effects(c))
            dist = sum(abs(abs(ce[k]) - abs(v)) / (abs(v) + 1) for k, v in e.items())
            if best is None or dist < best[0]:
                best = (dist, c)
        return {"id": best[1], "name": client[best[1]], "distance": round(best[0], 2)} if best else None

    npcs = {i(r["id"]): r for r in d["npcs"]}
    zones = collections.defaultdict(set)
    era_zones = {f[:-5] for f in os.listdir(MANIFESTS) if f.endswith(".json")}
    for r in d["spawning"]:
        if r["zone"] in era_zones:
            zones[i(r["npcID"])].add(r["zone"])
    calls, qtokens = scan_quests()
    # A zone's NPC script (zone/<npc name>.pl or .lua, or zone/<npc id>.pl) runs only when that NPC spawns there,
    # so a script for an NPC that doesn't spawn, or doesn't exist, is dormant. Names are compared normalised: script
    # files spell the NPC's name with "-" for "`" and with spaces or underscores. Player scripts and anything outside
    # a zone folder's top level (global, encounters, plugins) count as live.
    # NPCs that scripts spawn (quest::spawn2, eq.spawn2, unique_spawn) appear there too, without a spawn row.
    qspawn = collections.defaultdict(set)
    for zone in os.listdir(QUESTS) if os.path.isdir(QUESTS) else []:
        zd = os.path.join(QUESTS, zone)
        if zone not in era_zones or not os.path.isdir(zd):
            continue
        for root, _, files in os.walk(zd):
            for fn_ in files:
                if fn_.endswith((".pl", ".lua")):
                    mark = "#" if fn_.endswith(".pl") else "--"   # a commented-out spawn spawns nothing
                    for line in open(os.path.join(root, fn_), errors="replace"):
                        for m in QSPAWN.finditer(line.split(mark)[0]):
                            qspawn[int(m.group(1))].add(zone)
    where = collections.defaultdict(set)
    for n, zs in list(zones.items()) + list(qspawn.items()):
        where[n] |= zs
    spawned = {(z, norm(npcs[n]["name"])) for n, zs in where.items() if n in npcs for z in zs}
    spawned |= {(z, str(n)) for n, zs in where.items() for z in zs}

    spawned_anywhere = {n for _, n in spawned}
    npc_names = {norm(r["name"]) for r in npcs.values()}

    def script_live(rel):
        parts = rel.split(os.sep)
        if len(parts) == 2 and parts[0] == "global":
            # global/<npc name>.pl runs for that NPC in any zone: live only if it spawns somewhere in the era.
            base = norm(os.path.splitext(parts[1])[0])
            return base not in npc_names or base in spawned_anywhere
        if len(parts) != 2 or parts[0] in ("plugins", "lua_modules"):
            return True
        zone, base = parts[0], os.path.splitext(parts[1])[0]
        if base.lower().startswith("player"):
            return True
        return (zone, base if base.isdigit() else norm(base)) in spawned

    # Item ids only count from scripts that run (their NPC spawns in an era zone, or player/global scripts).
    qtokens = set().union(*[t for rel, t in qtokens.items() if script_live(rel)]) if qtokens else set()


    # where items come from
    lt, mer = collections.defaultdict(set), collections.defaultdict(set)
    # An NPC a script spawns drops its loot like any other: the Avatar of War (Blade of Carnage) has no spawn row.
    for n, r in npcs.items():
        if n in where:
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
    # A recipe's product counts only if every ingredient can be had (looted, bought, found or crafted in turn);
    # the container is not checked. Most recipes behind later items need later ingredients.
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

    F = []

    def add(**k):
        s = k["spell"]
        k.setdefault("via", None)
        k["spell_name"] = name(s)
        k["in_spells_new"] = s in SP
        k["below_2010"] = s <= 2010
        k["twin"] = twin(s)
        k["twin_name"] = client.get(k["twin"])
        k["candidate"] = None if k["twin"] else candidate(s)
        F.append(k)

    def check(s, **k):
        if s <= 0 or s == 65535:
            return
        if not known(s):
            add(spell=s, **k)
        else:
            for how, b in chained(s):
                add(spell=b, via="%s of %d %s" % (how, s, client[s]), **k)

    # items
    for r in d["items"]:
        iid = i(r["id"])
        s_ = set(src.get(iid, ()))
        if iid in qtokens:
            s_.add("quest script")
        for col, kind in (("clickeffect", "click"), ("proceffect", "proc"), ("worneffect", "worn"),
                          ("focuseffect", "focus"), ("scrolleffect", "scroll"), ("bardeffect", "bard")):
            check(i(r[col]), source="item", kind=kind, ref=iid, ref_name=r["Name"], sources=sorted(s_),
                  live=iid <= 65535 and bool(s_), in_p2002=not p2002 or iid in p2002,
                  era=item_era(wiki, r["Name"], kind, name(i(r[col]))) if wiki else None,
                  era_from=era_sources(iid, r["Name"], col, i(r[col])),
                  fix_sql="UPDATE items SET %s = {twin} WHERE id = %d;" % (col, iid))

    # NPC spell lists, with parents, and playerbot class lists
    lists = {i(r["id"]): r for r in d["lists"]}
    users = collections.defaultdict(list)
    for n, r in npcs.items():
        if i(r["npc_spells_id"]):
            users[i(r["npc_spells_id"])].append(n)
    pbot = {i(r["npc_spells_id"]): r["class"] for r in d["playerbot_classes"] if i(r["npc_spells_id"])}

    def chain_of(l, seen=()):
        if l not in lists or l in seen:
            return []
        p = i(lists[l]["parent_list"])
        return [l] + (chain_of(p, seen + (l,)) if p else [])

    reach = collections.defaultdict(set)  # list id -> live npc ids that cast from it
    pbot_reach = collections.defaultdict(set)
    for l in lists:
        for li in chain_of(l):
            reach[li].update(n for n in users[l] if n in zones)
            if l in pbot:
                pbot_reach[li].add(pbot[l])
    by_list = collections.defaultdict(list)
    for e in d["entries"]:
        by_list[i(e["npc_spells_id"])].append(e)

    def target(s):
        return SP[s]["targettype"] if s in SP else None

    def covered(entries, e):
        """Client-known spells of the same type and target type in the same list cover every level of the entry.
        The target type matters: ZonersLevitate (the boat zoners) has 769 Levitate Test, an area levitate on the
        players around the dock, and 970 Levitation, which only levitates the zoner itself."""
        lo, hi = i(e["minlevel"]), min(i(e["maxlevel"]), 65)
        spans = sorted((i(o["minlevel"]), i(o["maxlevel"])) for o in entries
                       if o is not e and o["type"] == e["type"] and known(i(o["spellid"]))
                       and target(i(o["spellid"])) == target(i(e["spellid"])))
        for a, b in spans:  # every level of the entry must be covered
            if a <= lo <= b:
                lo = b + 1
        return lo > hi

    for li, L in lists.items():
        live = sorted(reach[li])
        info = dict(ref=li, ref_name=L["name"], playerbot_classes=sorted(pbot_reach[li]),
                    npcs=["%d %s" % (n, npcs[n]["name"]) for n in live[:12]],
                    zones=sorted({z for n in live for z in zones[n]}), live=bool(live) or bool(pbot_reach[li]))
        for col in ("attack_proc", "range_proc", "defensive_proc"):
            check(i(L[col]), source="npc_spells", kind=col.replace("_", " "),
                  fix_sql="UPDATE npc_spells SET %s = {twin} WHERE id = %d;" % (col, li), **info)
        for e in by_list[li]:
            lo, hi = i(e["minlevel"]), i(e["maxlevel"])
            lv = [n for n in live if lo <= i(npcs[n]["level"]) <= hi]
            k = dict(info, npcs=["%d %s" % (n, npcs[n]["name"]) for n in lv[:12]],
                     zones=sorted({z for n in lv for z in zones[n]}),
                     live=bool(lv) or (bool(pbot_reach[li]) and lo <= LEVEL_CAP))
            check(i(e["spellid"]), source="npc_spells", kind="cast, type %s, levels %d-%d" % (e["type"], lo, hi),
                  entry=i(e["id"]), covered=covered(by_list[li], e),
                  fix_sql="UPDATE npc_spells_entries SET spellid = {twin} WHERE id = %s;" % e["id"], **k)

    bots = collections.defaultdict(list)
    for e in d["bot_entries"]:
        bots[i(e["npc_spells_id"])].append(e)
    for li, es in bots.items():
        for e in es:
            lo, hi = i(e["minlevel"]), i(e["maxlevel"])
            check(i(e["spellid"]), source="bot_spells", kind="type %s, levels %d-%d" % (e["type"], lo, hi),
                  ref=li, ref_name=SKIP_BOT_LISTS.get(li) or (lists[li]["name"] if li in lists else "bot list %d" % li),
                  entry=i(e["id"]), covered=covered(es, e), live=lo <= LEVEL_CAP and li not in SKIP_BOT_LISTS,
                  fix_sql="UPDATE bot_spells_entries SET spell_id = {twin} WHERE id = %s;" % e["id"])

    for r in d["traps"]:
        if r["effect"] == "0":
            check(i(r["effectvalue"]), source="trap", kind="spell trap", ref=i(r["id"]), ref_name=r["zone"], live=r["zone"] in era_zones,
                  fix_sql="UPDATE traps SET effectvalue = {twin} WHERE id = %s;" % r["id"])

    for rel, ln, fn, s, line in calls:
        k = dict(source="quest", kind=fn, ref="%s:%d" % (rel, ln), ref_name=line, live=script_live(rel), fix_sql=None)
        if "swapped" in fn:
            add(spell=s, **k)  # a bug whether or not the client knows the spell
        else:
            check(s, **k)

    for f in F:
        src, agreed = f.pop("era_from", ({}, None))
        if src:
            f["era_hint"] = "; ".join("%s: %s%s" % (k, "%d " % v[0] if v[0] else "", v[1]) for k, v in sorted(src.items()))
        if agreed:
            f["era_spell"] = {"id": agreed, "name": client[agreed], "from": " and ".join(sorted(src))}
        to = (f.get("era_spell") or {}).get("id") if f.get("era") else None
        to = to or f["twin"]
        f["fix_sql"] = f["fix_sql"].format(twin=to) if f.get("fix_sql") and to else None
        f["bucket"] = bucket(f)
    os.makedirs(OUT, exist_ok=True)
    keep = [f for f in F if f["bucket"] not in ("dormant", "not_a_spell", "out_of_era", "focus")]
    json.dump(keep, open(os.path.join(OUT, "findings.json"), "w"), indent=1, ensure_ascii=False)
    write_sql(F, pending_copies, replaced)
    write_report(F, client, SP, added)
    write_dashboard(keep)
    print(collections.Counter(f["bucket"] for f in F))


def bucket(f):
    if not f["in_spells_new"]:
        return "not_a_spell"
    if not f["live"]:
        # An item the wiki tags with an era is not hidden for lack of a source: the source may be one this script
        # can't follow (an NPC id a quest script computes, a GM event). P2002 not having the item means a later
        # item that only shares the era item's name.
        if f["source"] == "item" and f.get("era") and f.get("in_p2002") and f["kind"] != "focus":
            return "repoint" if f["twin"] else "era_no_source"
        return "dormant"
    if f["spell"] in OUT_OF_ERA_SPELLS:
        return "out_of_era"
    if f["source"] == "quest":
        return "choose"
    if f["source"] == "item" and f.get("era") and f.get("era_spell"):
        return "era_repoint"     # before the same-name rule: the era sources' spell wins over a later namesake
    if f["twin"]:
        return "repoint"
    if f["source"] == "item":
        if f["kind"] == "focus":
            return "focus"   # not a finding: the Trilogy item has no focus field (see names["focus"])
        return "era_item_choose" if f.get("era") else "later_item"
    if f["source"] in ("npc_spells", "bot_spells") and f.get("covered"):
        return "delete_entry"
    return "choose"


def write_sql(F, pending_copies=None, replaced=None):
    rows = [f for f in F if f["bucket"] == "repoint"]
    with open(os.path.join(OUT, "repoint.sql"), "w") as o:
        o.write("-- Spell audit: point these at the spell of the same name that the Trilogy client has.\n"
                "-- Generated by tools/spell_audit/spell_audit.py. Not run. Review, then apply with ./eqctl or the db container.\n\n")
        for new, src in sorted((pending_copies or {}).items()):
            o.write("-- The patched spdat.eff has spell %d under id %d (COPIES in tools/spdat/spdat.py); give the server the\n"
                    "-- same row first, then reload spells (./eqctl shared-memory).\n" % (src, new))
            if new in (replaced or {}):
                o.write("-- Row %d now holds %s, a later spell nothing uses; it is replaced.\n" % (new, replaced[new]))
                o.write("DELETE FROM spells_new WHERE id = %d;\n" % new)
            o.write("CREATE TEMPORARY TABLE spell_copy AS SELECT * FROM spells_new WHERE id = %d;\n"
                    "UPDATE spell_copy SET id = %d;\n"
                    "INSERT INTO spells_new SELECT * FROM spell_copy;\n"
                    "DROP TEMPORARY TABLE spell_copy;\n\n" % (src, new))
        for f in sorted(rows, key=lambda f: (f["source"], str(f["ref"]))):
            if f["fix_sql"]:
                o.write("%s  -- %s %s: %s %d -> %d\n" % (f["fix_sql"], f["source"], f["ref_name"][:40].replace("\n", " "),
                                                         f["spell_name"], f["spell"], f["twin"]))
    era = [f for f in F if f["bucket"] == "era_repoint"]
    with open(os.path.join(OUT, "era_repoint.sql"), "w") as o:
        o.write("-- Spell audit: era items whose spell the client lacks, where P2002's item table and the item's P99 wiki\n"
                "-- page both name the same spell the client has. Not run.\n\n")
        for f in sorted(era, key=lambda f: f["ref"]):
            e = f["era_spell"]
            o.write("%s  -- %s: %d %s -> %d %s (%s)\n" % (f["fix_sql"], f["ref_name"], f["spell"], f["spell_name"],
                                                         e["id"], e["name"], e["from"]))
    dels = [f for f in F if f["bucket"] == "delete_entry"]
    with open(os.path.join(OUT, "delete_entries.sql"), "w") as o:
        o.write("-- Spell audit: list entries whose spell the client lacks, where the same list already has a client\n"
                "-- spell of the same type for those levels. Deleting them changes nothing the player can see except that\n"
                "-- the cast becomes visible. Not run.\n\n")
        for f in sorted(dels, key=lambda f: (f["source"], f["ref"])):
            t = "npc_spells_entries" if f["source"] == "npc_spells" else "bot_spells_entries"
            o.write("DELETE FROM %s WHERE id = %d;  -- %s: %d %s (%s)\n" % (t, f["entry"], f["ref_name"], f["spell"],
                                                                           f["spell_name"], f["kind"]))


FIX_ORDER = """## How to fix, in order

1. **`repoint.sql`.** The same spell under its 2001 id, so there is nothing to choose. The later copies (68xx and so on)
   sometimes carry different values; the client's own record is the 2001 one, so the repoint also restores the era
   numbers.
   **`era_repoint.sql`.** Era items whose later spell P2002 and the P99 wiki both replace with the same client spell.
2. **`delete_entries.sql`.** NPC and bot list entries whose levels the same list already covers with a client spell
   of the same type.
3. **Quest scripts.** Teleports and binds don't need a spell: the Translocators and the two Magi can move the player
   with `quest::movepc` / `e.other:MovePC` to the spell's own target (`spells_new.teleport_zone` and its first four
   effect values), and the Soulbinders can call `SetBindPoint` instead of casting 2049 Bind Affinity. That keeps
   the result and drops the unknown spell. The Soulbinders in firiona and neriaka also pass `quest::castspell`
   its arguments in the wrong order (`(spell_id, target_id)`, `zone/embparser_api.cpp:319`), so they cast the
   spell whose id is the player's entity id. All of these NPCs are later than 2001 themselves (boat
   replacements, Luclin soulbinders), so they also belong to the keep/remove decision; Teleport: Nedaria needs a
   zone this client doesn't have.
4. **Bot lists.** The spells and songs are all later than the client, and a bot without them simply doesn't cast
   that kind of spell: delete them rather than repoint.
5. **NPC lists and procs left to choose.** The candidate column is the nearest client spell with the same effect
   types and target type: a hint to check, not a fix. The Velious dragons' 2080 Call of the Zero has an exact match
   in 1771 Call of the Hero.
6. **Era items.** The P99 wiki tags the item (or, for a spell scroll, its spell) with an era. The wiki page gives
   the 2001 effect; a spell of that era is a candidate for the patched `spdat.eff` (`tools/spdat`).
7. **Later-era items.** Wait for the keep/remove decision.
"""


BUCKETS = [  # dashboard order: key, label, short label, colour variable
    ("repoint", "Repoint to the same-name client spell", "Repoint", "--good"),
    ("era_repoint", "Era item: repoint to the spell P2002 and the P99 wiki both give", "Era repoint", "--good"),
    ("delete_entry", "Delete the list entry: the list already covers those levels", "Delete entry", "--extra"),
    ("choose", "Era content: choose a client spell or remove", "Choose", "--crit"),
    ("era_item_choose", "Era item (P99 wiki era tag): choose a client spell", "Era item", "--serious"),
    ("era_no_source", "Era item (P99 wiki era tag) with no known source here: check it", "No source", "--warn"),
    ("later_item", "Later-era item: part of the keep/remove decision", "Later-era item", "--warn"),
]


def write_dashboard(F):
    """audit/spells/dashboard.html: one self-contained, read-only page over findings.json."""
    rows = []
    for n, f in enumerate(F):
        r = {k: f.get(k) for k in ("bucket", "source", "kind", "ref", "ref_name", "spell", "spell_name", "via", "twin",
                                   "twin_name", "candidate", "zones", "npcs", "sources", "playerbot_classes", "era", "entry",
                                   "era_spell", "era_hint")}
        r["i"] = n
        r["sql"] = f.get("fix_sql") if f["bucket"] in ("repoint", "era_repoint") else (
            "DELETE FROM %s WHERE id = %d;" % ("npc_spells_entries" if f["source"] == "npc_spells" else "bot_spells_entries", f["entry"])
            if f["bucket"] == "delete_entry" else None)
        rows.append({k: v for k, v in r.items() if v not in (None, [], "")})
    data = {"generated": time.strftime("%Y-%m-%d %H:%M"), "findings": rows,
            "buckets": [{"key": k, "label": l, "short": sh, "color": c} for k, l, sh, c in BUCKETS]}
    blob = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    page = open(os.path.join(HERE, "dashboard.template.html")).read().replace("/*DATA*/", blob, 1)
    open(os.path.join(OUT, "dashboard.html"), "w").write(page)


def md(s):
    return str(s).replace("|", "\\|").replace("\n", " ")


def write_report(F, client, SP, added):
    C = collections.Counter
    live = [f for f in F if f["bucket"] in ("repoint", "era_no_source") or f["live"] and f["in_spells_new"]]
    L = []
    w = L.append
    holes = [s for s in range(1, 2011) if s not in client]
    w("# Spell audit\n")
    w("Every spell id that items, NPC and bot spell lists, traps and quest scripts use, checked against the client's own "
      "`spdat.eff`. Generated by `tools/spell_audit/spell_audit.py` from the live database. The SQL files hold only what is still to do and have not been run; what was applied is in `applied/`. "
      "To search and filter the findings, open [dashboard.html](dashboard.html).\n")
    w("## The client's limit\n")
    w("- `spdat.eff` is 3000 records of 608 bytes; the client seeks record `id * 0x260` (eqgame.exe `0x48760d`).")
    w("- The audit checks against the patched file that `./eqctl patch-client` installs: the August 2001 file's %d "
      "records plus %d it adds (`PATCH_SPELLS` in `tools/spdat/spdat.py`: %s)." % (
          len(client) - len(added), len(added), ", ".join("%d %s" % (k, v) for k, v in sorted(added.items()))))
    w("- %d records are filled: ids %d to %d, with **%d empty ids below 2010** (%s ...). An id is known only if its record "
      "is filled, so `id <= 2010` is not the test." % (len(client), min(client), max(client), len(holes), ", ".join(map(str, holes[:12]))))
    w("- Every filled record has the same name as `spells_new` at that id: Sony never renumbered, so the server's table is "
      "a superset and a spell with the same name in the client is the era original.")
    w("- With an unknown id the server still applies damage, heals, stats and teleports, but the client shows no name, "
      "message, cast or buff icon, and skips what it applies itself from its own record (`0x420505`: knockback, gate and "
      "bind messages, illusions and others). The server logs each one once as `[TrilogyUnknownSpell]` "
      "(`zone/trilogy_client.cpp`), using the same list (`ClientLacksSpell` in `common/patches/trilogy_structs.h`).\n")
    w("## Summary\n")
    names = {"repoint": "Repoint to the same-name client spell (`repoint.sql`)",
             "era_repoint": "Era item: repoint to the spell P2002 and the P99 wiki both give (`era_repoint.sql`)",
             "delete_entry": "Delete the list entry: the list already covers those levels (`delete_entries.sql`)",
             "choose": "Era content: choose a client spell or remove",
             "era_item_choose": "Era item (the P99 wiki tags it, or its spell, with an era): choose a client spell",
             "era_no_source": "Era item (the P99 wiki tags its name with an era) that nothing here seems to give: check it",
             "later_item": "Later-era item that can be obtained: part of the keep/remove decision",
             "focus": "Focus effect: left out. The Trilogy item (`ClassicItem_Struct`) has no focus field, so the client "
                      "shows none; the server applies it. The 8 era items with one (the Temple Era pet-focus weapons, the "
                      "Staves of Elemental Mastery) were checked against the P99 wiki on 2026-12-20: same focus names",
             "out_of_era": "Later-expansion spell, left out (`OUT_OF_ERA_SPELLS` in the script)",
             "dormant": "Nothing uses it (item has no source, NPC or quest NPC never spawns in a classic, Kunark or Velious zone, bot level above 60)",
             "not_a_spell": "Value is not a spell id (instrument modifiers and the like)"}
    cnt = C((f["bucket"], f["source"]) for f in F)
    srcs = ["item", "npc_spells", "bot_spells", "quest", "trap"]
    w("| What to do | " + " | ".join(srcs) + " |")
    w("|---|" + "--:|" * len(srcs))
    for b in names:
        w("| %s | %s |" % (names[b], " | ".join(str(cnt.get((b, s), "")) for s in srcs)))
    w("\nRecourse spells (`RecourseLink`) are left out: the server already turns them back into the parent spell for "
      "this client (`FindParentSpellForRecourse`). The ids hard-coded in the server (`SPELL_*` in `common/spdat.h`) are "
      "only compared against, never cast, and AAs (`aa_ranks`) are Luclin content this client has no window for.\n")

    w(FIX_ORDER)

    def table(rows, cols, title, note=""):
        if not rows:
            return
        w("## %s (%d)\n" % (title, len(rows)))
        if note:
            w(note + "\n")
        w("| " + " | ".join(c for c, _ in cols) + " |")
        w("|" + "---|" * len(cols))
        for f in rows:
            w("| " + " | ".join(md(fn(f)) for _, fn in cols) + " |")
        w("")

    sp = ("Spell", lambda f: "%d %s" % (f["spell"], f["spell_name"]))
    via = ("Via", lambda f: f["via"] or "")
    where = ("Where", lambda f: ", ".join(f.get("zones") or [])[:120] or ("playerbots: classes " + ", ".join(f.get("playerbot_classes") or []) if f.get("playerbot_classes") else ""))
    cand = ("Candidate (hint, check it)", lambda f: "%d %s (distance %s)" % (f["candidate"]["id"], f["candidate"]["name"], f["candidate"]["distance"]) if f["candidate"] else "none")
    ref = ("Ref", lambda f: "%s %s" % (f["ref"], f["ref_name"][:60]))
    srcol = ("From", lambda f: ", ".join(f.get("sources") or []))
    order = lambda f: (f["source"], str(f["ref"]), f["spell"])

    table(sorted([f for f in live if f["bucket"] == "repoint"], key=order),
          [("Source", lambda f: f["source"] + " " + f["kind"]), ref, sp, ("Client twin", lambda f: "%d %s" % (f["twin"], f["twin_name"])), via],
          "Repoint: the client has the same spell under its original id",
          "Mostly classic weapons whose proc was moved to a later copy (68xx) of the same spell. `repoint.sql` has one statement each.")
    table(sorted([f for f in live if f["bucket"] == "era_repoint"], key=order),
          [("Item", lambda f: "%d %s" % (f["ref"], f["ref_name"])), ("Effect", lambda f: f["kind"]), sp,
           ("Era spell", lambda f: "%d %s" % (f["era_spell"]["id"], f["era_spell"]["name"])), ("Source", lambda f: f["era_spell"]["from"])],
          "Era repoint: P2002 and the P99 wiki agree on a spell the client has",
          "P2002 is a 2002-era database and the wiki shows P99's server, so neither alone is the truth; only their agreement "
          "is proposed here. Where they disagree, the era item below shows both. `era_repoint.sql` has one statement each.")
    table(sorted([f for f in live if f["source"] == "quest" and f["bucket"] == "choose"], key=order),
          [("Script", lambda f: f["ref"]), ("Call", lambda f: f["kind"]), sp, via, ("Line", lambda f: f["ref_name"][:90])], "Quest scripts")
    table(sorted([f for f in live if f["source"] == "trap" and f["bucket"] == "choose"], key=order),
          [("Trap", lambda f: f["ref"]), ("Zone", lambda f: f["ref_name"]), sp, cand], "Traps")
    table(sorted([f for f in live if f["source"] == "npc_spells" and f["bucket"] == "choose"], key=order),
          [("List", lambda f: "%s %s" % (f["ref"], f["ref_name"])), ("Kind", lambda f: f["kind"]), sp, via, where,
           ("NPCs", lambda f: ", ".join(f.get("npcs") or [])[:120]), cand],
          "NPC spell lists and procs: choose",
          "No client spell of that type covers those levels in the list, so deleting the entry leaves a gap.")
    table(sorted([f for f in live if f["source"] == "bot_spells" and f["bucket"] == "choose"], key=order),
          [("List", lambda f: "%s %s" % (f["ref"], f["ref_name"])), ("Entry", lambda f: f["entry"]), ("Kind", lambda f: f["kind"]), sp, cand],
          "Bot spell lists: choose",
          "Bots cast these at level 60 or below, unseen by the players next to them.")
    table(sorted([f for f in live if f["bucket"] == "era_item_choose"], key=order),
          [("Item", lambda f: "%d %s" % (f["ref"], f["ref_name"])), ("Effect", lambda f: f["kind"]), sp,
           ("P99 wiki", lambda f: f["era"]), ("Era sources", lambda f: f.get("era_hint", "")), via, srcol, cand],
          "Era items (P99 wiki era tag) with a later spell",
          "The wiki page shows the 2001 effect; use it to pick the replacement, or add the spell to the patched "
          "`spdat.eff` (`tools/spdat`).")
    table(sorted([f for f in live if f["bucket"] == "era_no_source"], key=order),
          [("Item", lambda f: "%d %s" % (f["ref"], f["ref_name"])), ("Effect", lambda f: f["kind"]), sp,
           ("P99 wiki", lambda f: f["era"]), ("Era sources", lambda f: f.get("era_hint", ""))],
          "Era items with a later spell and no known source here",
          "No loot, merchant, recipe or script this audit can follow gives them. Check that the item is the era one and "
          "not a later item of the same name.")
    table(sorted([f for f in live if f["bucket"] == "delete_entry"], key=order),
          [("Source", lambda f: f["source"]), ("List", lambda f: "%s %s" % (f["ref"], f["ref_name"])), ("Entry", lambda f: f["entry"]), ("Kind", lambda f: f["kind"]), sp],
          "List entries to delete")
    later = [f for f in live if f["bucket"] == "later_item"]
    w("## Later-era items that can be obtained (%d)\n" % len(later))
    w("Items whose spell the client lacks and that the P99 wiki doesn't tag with an era: no page, a page tagged "
      "Non-P99 Content, or a page without an era tag (for a scroll, the same goes for its spell's page). They are later-era content, so they go with the open "
      "keep/remove decision in `audit/DECISIONS.md` rather than being fixed one by one. By effect and source:\n")
    w("| Effect | " + " | ".join(["loot", "merchant", "tradeskill", "quest script", "other"]) + " |")
    w("|---|--:|--:|--:|--:|--:|")
    for k in ("scroll", "click", "proc", "worn", "bard"):
        rows = [f for f in later if f["kind"] == k]
        def n(s):
            return sum(1 for f in rows if s in f["sources"])
        oth = sum(1 for f in rows if set(f["sources"]) & {"start", "ground", "forage", "fishing"})
        w("| %s | %d | %d | %d | %d | %d |" % (k, n("loot"), n("merchant"), n("tradeskill"), n("quest script"), oth))
    w("\nThe full list is in `later_items.md`.\n")
    open(os.path.join(OUT, "README.md"), "w").write("\n".join(L))
    with open(os.path.join(OUT, "later_items.md"), "w") as o:
        o.write("# Later-era items with a spell the client lacks\n\n| Item | Effect | Spell | From |\n|---|---|---|---|\n")
        for f in sorted(later, key=lambda f: (f["kind"], f["ref"])):
            o.write("| %d %s | %s | %d %s | %s |\n" % (f["ref"], md(f["ref_name"]), f["kind"], f["spell"], md(f["spell_name"]), ", ".join(f["sources"])))


if __name__ == "__main__":
    main()
