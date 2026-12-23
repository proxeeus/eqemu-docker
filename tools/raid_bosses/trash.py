"""Trash and minor named of the raid zones, level 45 and up (called by raid_bosses.py; reads only).

P2002 is only asked for HP and yes/no abilities: it ran older hit and AC formulas, so its AC, delay and
damage say nothing about how hard a mob hits here."""
import glob
import pickle
import re
from collections import defaultdict
from pathlib import Path

import raid_bosses as R

ZONES = {"airplane": "Plane of Sky", "fearplane": "Plane of Fear", "hateplane": "Plane of Hate", "veeshan": "Veeshan's Peak",
         "kael": "Kael Drakkel", "thurgadinb": "Icewell Keep", "skyshrine": "Skyshrine", "necropolis": "Dragon Necropolis",
         "westwastes": "Western Wastes", "growthplane": "Plane of Growth", "mischiefplane": "Plane of Mischief",
         "templeveeshan": "Temple of Veeshan", "sleeper": "Sleeper's Tomb"}
# Mobs a script or a quest spawns, so the spawn tables do not lead to them
SCRIPTED = {72012: "fearplane", 71040: "airplane", 71056: "airplane", 71058: "airplane", 126612: "mischiefplane",
            32038: "soldungb", 32084: "soldungb", 118120: "greatdivide", 118130: "greatdivide", 118138: "greatdivide",
            118150: "greatdivide", 118156: "greatdivide", 118158: "greatdivide", 118160: "greatdivide", 118209: "greatdivide",
            118210: "greatdivide"}
NAMES = {**ZONES, "soldungb": "Nagafen's Lair", "greatdivide": "Great Divide"}
# HP of an ordinary mob per level: the commonest P2002 value, which the wiki repeats on most of its pages
CURVE = {46: 6000, 47: 6500, 48: 7000, 49: 7500, 50: 8750, 51: 9750, 52: 10750, 53: 11750, 54: 12750, 55: 13750,
         56: 14750, 57: 15750, 58: 16750, 59: 17750, 60: 19000, 61: 20000, 62: 21000}
WIKI = Path(__file__).resolve().parent.parent / "quest_audit" / ".cache"


def key(s):
    return re.sub(r"[^a-z0-9]", "", re.sub(r"_?\(.*?\)", "", str(s)).lower())


def load():
    rows = R.sql("SELECT DISTINCT s.zone, nt.d_melee_texture2, %s FROM spawn2 s JOIN spawnentry se ON se.spawngroupID = s.spawngroupID "
                 "JOIN npc_types nt ON nt.id = se.npcID WHERE nt.level >= 45 AND nt.merchant_id = 0 AND nt.maxdmg > 0 "
                 "AND nt.hp < 9000000 AND s.zone IN (%s)" % (
                     ", ".join("nt." + c for c in R.COLS), ", ".join("'%s'" % z for z in ZONES)))
    extra = R.sql("SELECT d_melee_texture2, %s FROM npc_types WHERE id IN (%s)" % (", ".join(R.COLS), ", ".join(map(str, SCRIPTED))))
    for r in extra:
        r["zone"] = SCRIPTED[int(r["id"])]
    rows += extra
    pages, alias = pickle.load(open(sorted(glob.glob(str(WIKI / "wiki_*.pickle")))[-1], "rb"))
    idx = defaultdict(set)
    for name, page in [(p, p) for p in pages] + [(a, t) for a, t in alias.items() if t in pages]:
        if "Damage per hit" in pages[page].get("body", ""):
            idx[key(name)].add(page)
    fetch, R.fetch = R.fetch, lambda p: pages[p]["body"]
    parsed = {}
    old = defaultdict(list)
    for o in R.WE.p2002_table(R.P2002, "npc_types", R.COLS + ["raid_target"]).values():
        old[o["id"] // 1000, key(o["name"])].append(o)
    boss, out, seen = {b[0] for b in R.BOSSES}, [], {127001}  # 127001: the stand-in Tunare; her page is the boss's
    for r in rows:
        for c in R.COLS + ["d_melee_texture2"]:
            if c not in ("name", "special_abilities"):
                r[c] = int(float(r[c]))
        if r["id"] in boss or r["id"] in seen:
            continue
        seen.add(r["id"])
        if r["special_abilities"] == "NULL":
            r["special_abilities"] = ""
        for p in idx.get(key(r["name"]), ()):
            if p not in parsed:
                parsed[p] = R.wiki(p)
        w = [parsed[p] for p in sorted(idx.get(key(r["name"]), ()))
             if key(NAMES[r["zone"]]) in key(re.sub("<[^>]+>", " ", pages[p]["body"])[:3000])]
        same = old.get((r["id"] // 1000, key(r["name"])), [])
        ex = sorted((o for o in same if o["level"] == r["level"] and o["hp"] > 100), key=lambda o: o["id"] != r["id"])
        out.append({"id": r["id"], "zone": r["zone"], "live": r, "wiki": w[0] if w else None, "old": ex[0] if ex else None, "same": same})
    R.fetch = fetch
    return out


def outside(known):
    """Mobs with triple attack (6) and no 7 or 8 that are not in the audit: the setting is server wide, so it reaches them too.
    The wiki page is only used when its name matches and its level is within 5 of ours."""
    zones = defaultdict(set)
    for r in R.sql("SELECT DISTINCT se.npcID id, s.zone FROM spawnentry se JOIN spawn2 s ON s.spawngroupID = se.spawngroupID"):
        zones[int(r["id"])].add(r["zone"])
    pages, alias = pickle.load(open(sorted(glob.glob(str(WIKI / "wiki_*.pickle")))[-1], "rb"))
    idx = defaultdict(set)
    for name, page in [(p, p) for p in pages] + [(a, t) for a, t in alias.items() if t in pages]:
        if "Damage per hit" in pages[page].get("body", ""):
            idx[key(name)].add(page)
    fetch, R.fetch, out = R.fetch, lambda p: pages[p]["body"], []
    for r in R.sql("SELECT %s FROM npc_types WHERE CONCAT('^', special_abilities, '^') LIKE '%%^6,1^%%'" % ", ".join(R.COLS)):
        r["id"], r["level"] = int(r["id"]), int(r["level"])
        if r["id"] in known or {7, 8} & set(R.abilities(r["special_abilities"])):
            continue
        w = [R.wiki(p) for p in sorted(idx.get(key(r["name"]), ()))]
        w = [x for x in w if any(abs(int(n) - r["level"]) <= 5 for n in re.findall(r"\d+", x["level"])[:2])]
        out.append({"id": r["id"], "zone": "/".join(sorted(zones[r["id"]])) or "no spawn point", "live": r, "wiki": w[0] if w else None})
    R.fetch = fetch
    return out


def propose(t):
    """p_hp: (new, grade, why). A: the same name and level in P2002, and the wiki within 12%.
    C: the ordinary HP for the level, where only other levels of the mob are documented and those are ordinary."""
    r, w, o, near = t["live"], t["wiki"], t["old"], R.near
    t["p_hp"], t["note"] = None, ""
    wh = w["hp"] if w and not w["hp_unsure"] else None
    std = CURVE.get(r["level"])
    if o and wh and near(o["hp"], wh, 12):
        if not near(r["hp"], o["hp"], 15):
            t["p_hp"] = (o["hp"], "A", "P2002 same level, wiki %d" % wh)
    elif not o and wh and std and r["hp"] > 1.4 * std and t["same"]:
        plain = all(near(x["hp"], CURVE.get(x["level"]), 12) for x in t["same"])
        if plain and any(near(wh, CURVE.get(l), 3) for l in range(r["level"] - 3, r["level"] + 4)):
            t["p_hp"] = (std, "C", "ordinary HP for level %d; wiki %d" % (r["level"], wh))
    elif wh and not near(r["hp"], wh, 25):
        t["note"] = "HP: wiki %d, P2002 %s" % (wh, o["hp"] if o else "has no such level")
    ab = R.abilities(r["special_abilities"])
    oa = R.abilities(str(o["special_abilities"])) if o else {}
    t["p_abil"] = {k: ("A" if k in oa else "B") for k in (w["abil"] if w else []) if k not in ab}
    # hits: only told apart where the wiki is far off, since its numbers were seen under P99's formulas
    t["hits"] = None
    lv = [int(x) for x in re.findall(r"\d+", w["level"])] if w else []
    if w and w["min"] is not None and not w["dmg_unsure"] and lv and min(lv) <= r["level"] <= max(lv):
        x = (w["min"] + w["max"]) / max(1, r["mindmg"] + r["maxdmg"])
        if (x >= 1.5 or x <= 0.67) and w["max"] < 3000:
            t["hits"] = x
    t["triple"] = 6 in ab and not (7 in ab or 8 in ab)
    t["wiki3"] = bool(w and (w["attacks"] or 0) >= 3 and not (7 in ab or 8 in ab))


def families(T):
    """A mob changes at all its levels or at none: when only some levels are documented, the whole family goes to block 5
    (grade C), and its undocumented doubled levels get the share of the nearest documented one, never below ordinary."""
    fam = defaultdict(list)
    for t in T:
        fam[t["zone"], key(t["live"]["name"])].append(t)
    for v in fam.values():
        done = [t for t in v if t["p_hp"] and t["p_hp"][0] < t["live"]["hp"]]
        rest = [t for t in v if not t["p_hp"] and 47 <= t["live"]["level"] <= 55
                and t["live"]["hp"] > 1.4 * CURVE[t["live"]["level"]]
                and not (t["old"] and R.near(t["old"]["hp"], t["live"]["hp"], 15))]
        if not done or not (rest or any(t["p_hp"][1] == "C" for t in done)):
            continue
        for t in rest:
            r = t["live"]
            if t["old"] and t["old"]["hp"] < r["hp"]:
                t["scaled"] = (t["old"]["hp"], "C", "P2002 same level; the wiki has another level")
                continue
            n = min(done, key=lambda d: abs(d["live"]["level"] - r["level"]))
            hp = max(CURVE[r["level"]], int(round(r["hp"] * n["p_hp"][0] / n["live"]["hp"], -1)))
            t["scaled"] = (hp, "C", "scaled like its level %d, %d -> %d" % (n["live"]["level"], n["live"]["hp"], n["p_hp"][0]))
        for t in rest:
            t["p_hp"], t["note"] = t["scaled"], ""
        for t in done:
            t["p_hp"] = (t["p_hp"][0], "C", t["p_hp"][2])


def wiki_only(T):
    """t["p_wiki"]: (new, why) for mobs with twice the wiki's HP or more that no other block touches (block 13, the wiki alone).
    t["wiki_no"]: why such a mob is left out."""
    for t in T:
        r, w, o = t["live"], t["wiki"], t["old"]
        t["p_wiki"], t["wiki_no"] = None, ""
        wh = w["hp"] if w else None
        if t["p_hp"] or not wh or r["hp"] < 2 * wh:
            continue
        if w["hp_unsure"]:
            t["wiki_no"] = "the wiki marks its HP as a guess"
            t["note"] = "HP: wiki %d; left, %s" % (wh, t["wiki_no"])
            continue
        lv = [int(x) for x in re.findall(r"\d+", w["level"])[:2]]
        std = CURVE.get(r["level"])
        plain = any(R.near(wh, CURVE.get(n), 12) for n in range(min(lv), max(lv) + 1)) if lv else False
        if any(wh == n * (n + 10) for n in range(30, 60)):
            t["wiki_no"] = "the wiki's HP is level x (level + 10), a formula and not a sighting"
        elif o and R.near(o["hp"], r["hp"], 15):
            t["wiki_no"] = "P2002 has our HP at this level"
        elif std and wh < 0.6 * std:
            t["wiki_no"] = "the wiki's HP is under 60% of an ordinary mob of our level"
        elif lv and min(lv) <= r["level"] <= max(lv):
            t["p_wiki"] = (wh, "wiki, same level")
        elif plain and std:
            t["p_wiki"] = (std, "ordinary HP for level %d; the wiki has %d at level %s" % (r["level"], wh, w["level"]))
        elif lv and min(abs(n - r["level"]) for n in lv) <= 1:
            t["p_wiki"] = (wh, "wiki, level %s" % w["level"])
        else:
            t["wiki_no"] = "the wiki only has level %s" % w["level"]
        if t["p_wiki"] and o:
            t["p_wiki"] = (t["p_wiki"][0], t["p_wiki"][1] + "; P2002 has %d" % o["hp"])
        if t["wiki_no"]:
            t["note"] = "HP: wiki %d; left, %s" % (wh, t["wiki_no"])
    # all levels of a mob change together, never below an ordinary mob of the level; or none does
    fam = defaultdict(list)
    for t in T:
        fam[t["zone"], key(t["live"]["name"])].append(t)
    for v in fam.values():
        if not any(t["p_wiki"] for t in v) or len({t["live"]["level"] for t in v}) == 1:
            continue
        bad = next((t["wiki_no"] for t in v if t["wiki_no"]), "")
        for t in v:
            r, o, std = t["live"], t["old"], CURVE.get(t["live"]["level"])
            wh, lv = t["wiki"]["hp"], [int(x) for x in re.findall(r"\d+", t["wiki"]["level"])[:2]]
            if bad:
                if t["p_wiki"]:
                    t["p_wiki"], t["wiki_no"] = None, bad
                    t["note"] = "HP: wiki %d; left with its other levels, %s" % (wh, bad)
            elif t["p_wiki"] or (not t["p_hp"] and 47 <= r["level"] <= 55 and r["hp"] > 1.4 * std
                                 and not (o and R.near(o["hp"], r["hp"], 15))):
                inside = lv and min(lv) <= r["level"] <= max(lv) and wh >= std
                above = lv and r["level"] > max(lv) and wh >= std
                t["p_wiki"] = (wh if inside or above else std, ("wiki, same level" if inside else "wiki, level %s" % t["wiki"]["level"] if above else "ordinary HP for level %d; the wiki has %d at level %s"
                               % (r["level"], wh, t["wiki"]["level"])) + ("; P2002 has %d" % o["hp"] if o else ""))
                t["note"] = ""
