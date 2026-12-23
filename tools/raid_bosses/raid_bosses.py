#!/usr/bin/env python3
"""Raid boss audit: AC, HP, melee, resists, special abilities and spells of the Classic, Kunark and Velious bosses.

    python3 tools/raid_bosses/raid_bosses.py               read the database, the wiki and P2002, write audit/raid_bosses/
    python3 tools/raid_bosses/raid_bosses.py --table       only print the comparison
    python3 tools/raid_bosses/raid_bosses.py --p2002 FILE  read this P2002 dump

Reads only (SELECT). Needs the db, web and wiki containers running. Sources:
  - the live npc_types row
  - the offline P99 wiki (the "wiki" container), one page per boss, cached in .cache/
  - P2002's npc_types (~/Downloads/P2002_quests_DB/P2002_Final.sql)
  - the TAKP database editor guideline for AC (GUIDE below), which follows Torven's parses
The user applies the SQL by hand.
"""
import html
import json
import re
import subprocess
import sys
import time
import urllib.parse
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
OUT = REPO / "audit" / "raid_bosses"
CACHE = HERE / ".cache"
sys.path.insert(0, str(HERE.parent / "worn_effects"))
import worn_effects as WE  # noqa: E402  (p2002_table, sql)

sql = WE.SA.sql
P2002 = WE.P2002

# id, wiki page, expansion, AC tier. The tiers' numbers are the guideline's; which Velious boss is easy or mid is
# this audit's reading, since the guideline names none.
GUIDE = {"old": 300, "easy": 300, "mid": 400, "tov": 700, "kael": 700, "aow": 900, "st": None}
C, K, V = "Classic", "Kunark", "Velious"
BOSSES = [
    (64001, "Phinigel_Autropos", C, "old"), (73057, "Lady_Vox", C, "old"), (32040, "Lord_Nagafen", C, "old"),
    (72000, "Dread", C, "old"), (72004, "Fright", C, "old"), (72002, "Terror", C, "old"),
    (72090, "Dracoliche", C, "old"), (72003, "Cazic_Thule_(God)", C, "old"),
    (76015, "Hand_of_the_Maestro_(Mob)", C, "old"), (76011, "Maestro_of_Rancor", C, "old"),
    (76007, "Innoruuk_(God)", C, "old"),
    (71059, "Protector_of_Sky", C, "old"), (71057, "Noble_Dojorn", C, "old"), (71021, "Gorgalosk", C, "old"),
    (71075, "Keeper_of_Souls", C, "old"), (71034, "Overseer_of_Air", C, "old"), (71012, "The_Spiroc_Lord", C, "old"),
    (71076, "Sister_of_the_Spire", C, "old"), (71060, "The_Hand_of_Veeshan", C, "old"),
    (71065, "Eye_of_Veeshan", C, "old"),
    (39159, "Dartain_the_Lost", C, "old"), (39138, "Master_Yael", C, "old"),
    (102112, "Venril_Sathir", K, "old"), (102126, "Venril_Sathir_(Triggered)", K, "old"),
    (103080, "Prince_Selrach_Di'zok", K, "old"), (103055, "Queen_Velazul_Di'zok", K, "old"),
    (103056, "Overking_Bathezid", K, "old"), (96073, "Faydedar", K, "old"), (96363, "Faydedar", K, "old"),
    (94009, "Severilous", K, "old"), (91093, "Talendor", K, "old"), (86014, "Gorenaire", K, "old"),
    (87151, "Ixiblat_Fer", K, "old"), (89154, "Trakanon", K, "old"), (89181, "Trakanon_(triggered)", K, "old"),
    (108509, "Silverwing", K, "old"), (108517, "Hoshkar", K, "old"), (108511, "Xygoz", K, "old"),
    (108512, "Druushk", K, "old"), (108513, "Nexona", K, "old"), (108510, "Phara_Dar", K, "old"),
    (110099, "Lodizal", V, "easy"), (112049, "Lord_Doljonijiarnimorinar", V, "easy"),
    (112025, "Velketor_the_Sorcerer", V, "mid"), (117073, "Kelorek`Dar", V, "easy"), (119112, "Wuoshi", V, "easy"),
    (120084, "Klandicar", V, "mid"), (120005, "Sontalak", V, "mid"), (123115, "Zlandicar", V, "mid"),
    (114106, "Lord_Yelinak", V, "mid"), (129003, "Dain_Frostreaver_IV", V, "mid"), (127098, "Tunare_(God)", V, "mid"),
    (113118, "Derakor_the_Vindicator", V, "kael"), (113071, "Statue_of_Rallos_Zek", V, "kael"),
    (113457, "Avatar_of_War", V, "aow"), (113215, "King_Tormax", V, "kael"),
    (124073, "Zlexak", V, "tov"), (124105, "Gozzrem", V, "tov"), (124072, "Jorlleag", V, "tov"),
    (124104, "Telkorenar", V, "tov"), (124020, "Lendiniara_the_Keeper", V, "tov"),
    (124001, "Ikatiar_the_Venom", V, "tov"), (124004, "Eashen_of_the_Sky", V, "tov"),
    (124103, "Lord_Koi`Doken", V, "tov"), (124077, "Lady_Mirenilla", V, "tov"), (124008, "Lord_Feshlak", V, "tov"),
    (124011, "Dagarn_the_Destroyer", V, "tov"), (124071, "Cekenar", V, "tov"), (124075, "Sevalak", V, "tov"),
    (124037, "Dozekar_the_Cursed", V, "tov"), (124076, "Lady_Nevederia", V, "tov"), (124010, "Aaryonar", V, "tov"),
    (124074, "Lord_Kreizenn", V, "tov"), (124017, "Lord_Vyemm", V, "tov"), (124155, "Vulak`Aerr", V, "tov"),
    (128120, "Master_of_the_Guard", V, "st"), (128090, "Nanzata_the_Warder", V, "st"),
    (128091, "Ventani_the_Warder", V, "st"), (128092, "Tukaarak_the_Warder", V, "st"),
    (128093, "Hraashna_the_Warder", V, "st"), (128125, "The_Progenitor", V, "st"),
    (128132, "The_Final_Arbiter", V, "st"), (128136, "Kerafyrm", V, "st"),
    # spawned by a script or a quest; "" = no wiki page
    (72106, "An_enraged_golem", C, "old"), (32085, "Zordakalicus_Ragefire", K, "old"),
    (118145, "Narandi_the_Wretched", V, "easy"), (123247, "Garzicor's_Wraith", V, "easy"),
    (126160, "Bristlebane_(God)", V, "easy"), (113341, "", V, "kael"),
]
HOLD = {
    113341: ("B", "No wiki page. It swings every 2.7 s, as its twin the Statue does today; block 7a speeds the Statue up to 1.2 s, and P2002 has 1.2 s for both. Left for the user"),
    76007: ("leave", "The wiki page mixes the Innoruuk before and after his revamp (level 55, 32,000 HP or level 70, 277,000 HP); left"),
    128136: ("leave", "Kerafyrm: his 350,000,000 HP looks deliberate (not meant to be killed); left"),
}
COLS = ["id", "name", "level", "class", "hp", "mindmg", "maxdmg", "attack_delay", "AC", "ATK", "Accuracy", "MR", "CR",
        "DR", "FR", "PR", "hp_regen_rate", "see_invis", "see_hide", "npc_spells_id", "special_abilities"]
RES = ["MR", "CR", "DR", "FR", "PR"]
ABIL = {1: "Summon", 2: "Enrage", 3: "Rampage", 4: "Area rampage", 5: "Flurry", 6: "Triple attack", 7: "Quad attack",
        8: "Dual wield", 12: "Unslowable", 13: "Unmezzable", 14: "Uncharmable", 15: "Unstunnable", 16: "Unsnareable",
        17: "Unfearable", 21: "Does not flee", 26: "Belly caster"}
WIKI_ABIL = {1: r"\bSummons?\b", 2: r"\bEnrages?\b", 3: r"\bRampage\b", 5: r"\bFlurr(?:y|ies)\b",
             12: r"\bUnslowable\b|Immunity.*\bSlow\b", 13: r"\bUnmezzable\b|Immunity.*\bMesmerize\b",
             14: r"\bUncharmable\b|Immunity.*\bCharm\b", 15: r"\bUnstunn?able\b|Immunity.*\bStun\b",
             16: r"\bUnsnareable\b|Immunity.*\bSnare\b", 17: r"\bUnfearable\b|Immunity.*\bFear\b",
             21: r"Immune to Flee|Immunity.*\bFlee\b", 26: r"\bBelly ?caster\b"}


def fetch(page):
    if not page:
        return ""
    CACHE.mkdir(exist_ok=True)
    f = CACHE / (urllib.parse.quote(page, safe="") + ".html")
    if not f.is_file():
        url = "http://wiki:8080/wiki/content/p99/p99.funcamp.net/" + urllib.parse.quote(page)
        t = subprocess.run(["docker", "compose", "exec", "-T", "web", "curl", "-sfL", url], cwd=WE.SA.ROOT,
                           capture_output=True, check=True).stdout.decode("utf-8", "replace")
        f.write_text(t)
    return f.read_text()


def text(h):
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", h))).strip()


def number(s):
    """'~180k (as of' -> (180000, unsure)."""
    m = re.search(r"([\d,.]+)\s*(k?)", s, re.I)
    if not m or not re.search(r"\d", m[1]):
        return None, True
    n = float(m[1].replace(",", "")) * (1000 if m[2] else 1)
    return int(n), bool(re.search(r"[?~]", s))


def wiki(page):
    t = fetch(page)
    w = {"page": page}

    def field(name):
        m = re.search(r"<b>%s:</b>(.*?)</td>" % re.escape(name), t, re.S)
        return m[1] if m else ""
    w["level"] = text(field("Level"))
    w["respawn"] = text(field("Respawn Time"))
    w["AC"] = number(text(field("AC")))[0]
    hp = re.split(r'<span class="ddb">', field("HP"))[0]
    w["hp"], w["hp_unsure"] = number(text(hp))
    d = text(field("Damage per hit"))
    m = re.search(r"([\d,]+)\s*-\s*([\d,]+)", d)
    w["dmg_text"], w["dmg_unsure"] = d, "?" in d
    w["min"], w["max"] = (int(m[1].replace(",", "")), int(m[2].replace(",", ""))) if m else (None, None)
    if not m and re.search(r"\d", d) and " or " not in d:
        w["max"] = number(d)[0]
    a = text(field("Attacks per round"))
    w["att_text"] = a
    m = re.search(r"(\d+)\s*Delay", a)
    w["delay"] = int(m[1]) if m else None
    # "4 (75%)": not a speed. The percentage follows the mob's level (84% at 51, 81% at 60, 75% at 70), so it is not used.
    m = re.match(r"(\d+)(?:\s*-\s*(\d+))?", a)
    w["attacks"] = int(m[2] or m[1]) if m else None
    sp = field("Special")
    st = text(sp)
    w["special"] = st
    w["abil"] = [k for k, rx in WIKI_ABIL.items() if re.search(rx, st, re.I)]
    if "Pre Revamp" in st:
        st = st.split("Pre Revamp")[0]
    body = text(re.split(r'id="Known_Loot"', t)[0])
    w["res"] = {}
    for r in RES:
        m = re.search(r"\b%s \(?(\d+)\)?" % r, st) or re.search(r"\b%s \((\d+)\)" % r, body)
        if m:
            w["res"][r] = int(m[1])
    if len(w["res"]) < 4:
        w["res"] = {}
    desc = re.split(r'id="Description"', t)[-1].split('id="Known_Loot"')[0]
    links = re.findall(r'<a [^>]*>(.*?)</a>', sp) + re.findall(r'<a [^>]*>(.*?)</a>', desc)
    w["triple"] = bool(re.search(r"Triple Attack", w["special"], re.I))
    w["links"] = sorted({text(x) for x in links if text(x)})
    return w


def abilities(s):
    out = {}
    for part in (s or "").split("^"):
        f = part.split(",")
        if f[0].strip().isdigit() and (len(f) < 2 or f[1] != "0"):
            out[int(f[0])] = part
    return out


def attacks(ab):
    """Most attacks in a round, without flurry or rampage: Mob::DoMainHandAttackRounds / DoOffHandAttackRounds
    with Combat:UseLiveCombatRounds on. Triple attack (6) gives nothing there; only 7 or 8 opens the off hand."""
    return 4 if 7 in ab or 8 in ab else 2


def load(p2002_path):
    ids = ",".join(str(b[0]) for b in BOSSES)
    live = {int(r["id"]): r for r in sql("SELECT %s FROM npc_types WHERE id IN (%s)" % (
        ", ".join(COLS + ["d_melee_texture2"]), ids))}
    for r in live.values():
        for c in COLS + ["d_melee_texture2"]:
            if c not in ("name", "special_abilities"):
                r[c] = int(float(r[c]))
        if r["special_abilities"] == "NULL":
            r["special_abilities"] = ""
    keep = [c for c in COLS] + ["raid_target"]
    old = WE.p2002_table(p2002_path, "npc_types", keep)
    out = []
    for i, page, exp, tier in BOSSES:
        r = live[i]
        nm = re.sub(r"^#+_?", "", r["name"]).lower().replace("`", "'")
        cand = [o for o in old.values() if re.sub(r"^#+_?", "", str(o["name"])).lower().replace("`", "'") == nm
                and o["id"] // 1000 == i // 1000]
        cand.sort(key=lambda o: (o["id"] != i, -o["hp"]))
        out.append({"id": i, "exp": exp, "tier": tier, "live": r, "wiki": wiki(page), "old": cand[0] if cand else None,
                    "old_other": [(o["id"], o["hp"], o["mindmg"], o["maxdmg"]) for o in cand[1:]]})
    return out


def table(B):
    for b in B:
        r, w, o = b["live"], b["wiki"], b["old"]
        f = lambda *x: "/".join("-" if v is None else str(v) for v in x)
        print("%-26s L%-3s w%-9s| AC %4s w%-5s o%-5s| HP %9s w%-9s%s o%-8s| dmg %s@%s x%d w[%s @%s x%s] o[%s]| res %s w%s o%s" % (
            r["name"].strip("#_"), r["level"], w["level"], r["AC"], w["AC"], o and o["AC"], r["hp"], w["hp"],
            "?" if w["hp_unsure"] else " ", o and o["hp"], f(r["mindmg"], r["maxdmg"]), r["attack_delay"],
            attacks(abilities(r["special_abilities"])), w["dmg_text"], w["delay"], w["attacks"],
            f(o["mindmg"], o["maxdmg"], o["attack_delay"]) if o else "-", f(*[r[k] for k in RES]),
            f(*[w["res"].get(k) for k in RES]) if w["res"] else "-", f(*[o[k] for k in RES]) if o else "-"))


def norm(s):
    return re.sub(r"[^a-z0-9]", "", s.lower().replace("(npc ability)", "").replace("(spell)", ""))


def spells(B):
    """Our casts per boss (npc_spells with its parent, procs, quest scripts) against the spells the wiki links."""
    names = {}
    by_id = {}
    for r in sql("SELECT id, name FROM spells_new"):
        by_id[int(r["id"])] = r["name"]
        names.setdefault(norm(r["name"]), []).append(int(r["id"]))
    lists = {int(r["id"]): r for r in sql("SELECT id, name, parent_list, attack_proc, range_proc, defensive_proc FROM npc_spells")}
    ent = {}
    for r in sql("SELECT npc_spells_id, spellid, minlevel, maxlevel FROM npc_spells_entries"):
        ent.setdefault(int(r["npc_spells_id"]), []).append((int(r["spellid"]), int(r["minlevel"]), int(r["maxlevel"])))
    zones = {int(r["zoneidnumber"]): r["short_name"] for r in sql("SELECT zoneidnumber, short_name FROM zone WHERE version = 0")}
    spawn = {int(r["npcID"]): int(r["t"]) for r in sql(
        "SELECT se.npcID, MIN(s.respawntime) t FROM spawnentry se JOIN spawn2 s ON s.spawngroupID = se.spawngroupID "
        "WHERE se.npcID IN (%s) GROUP BY se.npcID" % ",".join(str(b["id"]) for b in B))}
    for b in B:
        b["respawn"] = spawn.get(b["id"])
        lv, mine, seen, k = b["live"]["level"], set(), set(), b["live"]["npc_spells_id"]
        own = True
        while k and k in lists and k not in seen:
            seen.add(k)
            mine |= {s for s, a, z in ent.get(k, []) if a <= lv <= z}
            mine |= {int(lists[k][c]) for c in ("attack_proc", "range_proc", "defensive_proc") if int(lists[k][c]) > 0}
            k = int(lists[k]["parent_list"])
        zone = zones.get(b["id"] // 1000, "")
        b["zone"], b["scripts"] = zone, []
        base = b["live"]["name"].lstrip("#")
        for d in (zone, "global"):
            for f in sorted((WE.DATA / "content" / "quests" / d).glob("*")) if zone else []:
                if f.suffix in (".pl", ".lua") and (f.stem.lstrip("#").lower() == base.lower() or f.stem == str(b["id"])):
                    t = f.read_text(errors="replace")
                    b["scripts"].append(f.name)
                    b["script_stats"] = b.get("script_stats") or bool(re.search(r"ModifyNPCStat|modifynpcstat|SetSpecialAbilit|ProcessSpecialAbilities", t))
                    for m in re.finditer(r"(?:[Cc]ast_?[Ss]pell|SpellFinished|spell_finished|selfcast)\s*\(([^)]*)\)", t):
                        mine |= {int(n) for n in re.findall(r"\b\d{2,5}\b", m[1]) if int(n) in by_id}
        have = {norm(by_id[s]) for s in mine if s in by_id}
        b["spells"] = sorted({by_id[s] for s in mine if s in by_id})
        skip = {norm(x) for x in ("Summon", "Enrage", "Rampage", "Flurry", "Banish", "See Invisible", "Gate", "Triggered")}
        b["spells_missing"] = [x for x in b["wiki"]["links"] if norm(x) in names and norm(x) not in have and norm(x) not in skip]


def near(a, b, pct):
    return a is not None and b is not None and abs(a - b) <= pct / 100 * max(a, b, 1)


def most(x):
    """The wiki's most attacks a round, None when it is missing or marked with a question mark."""
    m = re.match(r"(\d+)(?:\s*-\s*(\d+))?\s*(\(\?\))?", x["wiki"]["att_text"] if x["wiki"] else "")
    return None if not m or m[3] or not 0 < int(m[2] or m[1]) <= 12 else int(m[2] or m[1])


def rounds(x):
    """x["p_triple"], for the day Combat:NPCTripleAttackInLiveRounds is on: "add" ability 6 where the wiki's most is 3 attacks a round and
    nothing gives them here, "remove" it where the wiki's most is 2. x["p_quad"], after that: "add" 7 where the wiki's most is 4 and
    block 7b does not do it already, "remove" 7 and 8 where it is 2, "triple" (6 in their place) where it is 3. Only from clear wiki
    numbers, and never against a page that names the ability."""
    x["p_triple"] = x["p_quad"] = None
    n, ab = most(x), abilities(x["live"]["special_abilities"])
    if n is None:
        return
    if 7 in ab or 8 in ab:
        if n <= 3 and not re.search(r"Quad|Dual Wield", x["wiki"]["special"], re.I):
            x["p_quad"] = "triple" if n == 3 else "remove"
    elif n == 3 and 6 not in ab:
        x["p_triple"] = "add"
    elif n <= 2 and 6 in ab and not x["wiki"]["triple"]:
        x["p_triple"] = "remove"
    elif n == 4 and x["gear"][0] < 0.9 and not (x.get("p_melee") or {}).get("add7"):
        x["p_quad"] = "add"


def pressure(lo, hi, delay, quad):
    """Melee per second before misses and AC: mean hit x mean attacks / delay. Double attack (250+66)/500, dual wield
    (250+66)/375 at level 66, the skills NPC::NPC gives every NPC above 50."""
    da, dw = 0.632, 0.843
    return (lo + hi) / 2 * (1 + da) * ((1 + dw) if quad else 1) * 10 / delay


# The user's word, 2026-12-23: Cazic Thule follows the wiki, level included. Never touch HP regeneration, on any mob
EXACT = {72003}


def propose(b):
    """b["ac"], b["hp"], b["melee"], b["abil"]: (new, grade, why). A: the wiki and P2002 agree. B: the wiki is clear,
    P2002 disagrees on the amount but not on the direction, or has nothing. Anything else goes to b["notes"]."""
    r, w, o = b["live"], b["wiki"], b["old"]
    ab = abilities(r["special_abilities"])
    b["notes"] = []
    g = GUIDE[b["tier"]]
    b["p_ac"] = g if g and r["AC"] < g else None
    b["p_self"] = None
    if b["id"] in EXACT:
        b["p_ac"] = w["AC"]
        b["p_self"] = {"level": int(w["level"])}

    b["p_hp"] = None
    if b["tier"] == "st":
        if w["hp"] and not near(w["hp"], r["hp"], 10):
            b["notes"].append("HP: wiki %s, P2002 the same as ours; left" % f"{w['hp']:,}")
    elif w["hp"] and not near(w["hp"], r["hp"], 8):
        oh = o["hp"] if o else None
        if near(w["hp"], oh, 12):
            b["p_hp"] = (w["hp"], "A", "wiki and P2002 agree")
        elif w["hp_unsure"]:
            b["notes"].append("HP: wiki unsure (~%s), P2002 %s; left" % (f"{w['hp']:,}", f"{oh:,}" if oh else "none"))
        elif oh is None or (oh - r["hp"]) * (w["hp"] - r["hp"]) > 0 and not near(oh, r["hp"], 8):
            b["p_hp"] = (w["hp"], "B", "wiki; P2002 has %s" % (f"{oh:,}" if oh else "no such NPC"))
        else:
            b["notes"].append("HP: wiki %s, but P2002 %s; left" % (f"{w['hp']:,}", f"{oh:,}"))

    # melee: hits, delay and the off hand move together, from the wiki alone and always for the user to decide (grade B).
    # P2002 has no say: it ran older formulas (NPC hit chance capped at 75%, NPCACFactor, other AC softcaps).
    lo, hi, dl, why = r["mindmg"], r["maxdmg"], r["attack_delay"], []
    if b["tier"] != "st" and w["max"]:
        wl, wh = w["min"], w["max"]
        if wl is None:
            if not near(wh, hi, 8):
                b["notes"].append("Hits: wiki only gives a maximum of %d; left" % wh)
        elif not (near(wl + wh, lo + hi, 8) and near(wh, hi, 8)):
            if w["dmg_unsure"]:
                b["notes"].append("Hits: wiki unsure (%s); left" % w["dmg_text"])
            else:
                lo, hi = wl, wh
                why.append("hits")
        if b["id"] in EXACT:
            lo, hi, why = wl, wh, ["hits"]
        if w["delay"] and w["delay"] != dl:
            dl = w["delay"]
            why.append("delay")
        elif not w["delay"] and dl > 20 and o and 10 <= o["attack_delay"] <= 20:
            # raid mobs swing at 10 to 20 (the user's word, and every delay the wiki gives); P2002 only picks the number
            dl = o["attack_delay"]
            why.append("delay (raid mobs have 10 to 20; the wiki gives none, the number is P2002's)")
    quad = 7 in ab or 8 in ab
    add7 = b["tier"] != "st" and (w["attacks"] or 0) >= 4 and not quad
    if add7:
        why.append("attacks a round (wiki: %s)" % w["att_text"])
    b["p_melee"] = None
    if (lo, hi, dl) != (r["mindmg"], r["maxdmg"], r["attack_delay"]) or add7:
        b["p_melee"] = {"min": lo, "max": hi, "delay": dl, "add7": add7, "grade": "B", "why": why}
    b["press"] = (pressure(r["mindmg"], r["maxdmg"], r["attack_delay"], quad), pressure(lo, hi, dl, quad or add7))

    if b["id"] in HOLD:
        if b["p_hp"]:
            b["p_hp"] = (b["p_hp"][0], "B", b["p_hp"][2])
        if b["p_melee"]:
            b["p_melee"]["grade"] = "B"
        b["notes"].append(HOLD[b["id"]][1])
        if HOLD[b["id"]][0] == "leave":
            b["p_hp"] = b["p_melee"] = None
            b["press"] = (b["press"][0], b["press"][0])

    # special abilities the wiki names and ours lacks
    oa = abilities(o["special_abilities"]) if o else {}
    b["wiki_see"] = [t for t, rx, c in (("see invisible", r"See Invis", "see_invis"), ("see hide", r"See.?Hide", "see_hide"))
                     if re.search(rx, w["special"], re.I) and not r[c]]
    b["p_abil"] = {} if b["id"] == 128136 else {k: ("A" if k in oa else "B") for k in w["abil"] if k not in ab}
    if not b["p_self"] and w["level"].split(" ")[0].isdigit() and int(w["level"].split(" ")[0]) != r["level"]:
        b["notes"].append("Level: %d here, %s on the wiki%s" % (r["level"], w["level"], ", %s in P2002" % o["level"] if o else ""))


if __name__ == "__main__":
    sys.modules["raid_bosses"] = sys.modules["__main__"]
    p = Path(sys.argv[sys.argv.index("--p2002") + 1]) if "--p2002" in sys.argv else P2002
    B = load(p)
    spells(B)
    for b in B:
        propose(b)
    if "--table" in sys.argv:
        table(B)
    else:
        import gear
        import report
        import trash
        T = trash.load()
        for t in T:
            trash.propose(t)
        trash.families(T)
        trash.wiki_only(T)
        O = trash.outside({x["id"] for x in B + T})
        gear.load(B + T + O)
        for x in B + T + O:
            rounds(x)
        report.write(B, T, O, OUT, ABIL, GUIDE)
