"""Writes audit/raid_bosses/: README.md, raid_bosses.sql, undo.sql, bosses.csv (called by raid_bosses.py)."""
import csv
import re
import time

import gear
import raid_bosses

DAY = time.strftime("%Y-%m-%d")
BAK = "bak_npc_types_%s_raidbosses" % time.strftime("%Y%m%d")
APPLY = ("docker compose exec -T db sh -c 'mariadb -u\"$MARIADB_USER\" -p\"$MARIADB_PASSWORD\" \"$MARIADB_DATABASE\"'"
         " < audit/raid_bosses/%s")
COLS = ["level", "AC", "hp", "mindmg", "maxdmg", "attack_delay", "special_abilities"]


def nm(b):
    return b["live"]["name"].strip("#_").replace("_", " ")


def ab_of(x):
    return {int(p.split(",")[0]) for p in (x["live"]["special_abilities"] or "").split("^") if p.split(",")[0].strip().isdigit()}


def roll(offense, mitigation):
    """Mean of Mob::RollD20 (zone/attack.cpp)."""
    a, d = offense + 5, mitigation + 5
    avg, tot = max(1, (offense + mitigation + 10) // 2), 0
    for diff in range(-(d - 1), a):
        n = min(a - 1, diff + d - 1) - max(0, diff) + 1
        tot += n * (min(19, max(0, max(0, diff + avg // 2) * 20 // avg)) + 1) * 0.1
    return tot / (a * d)


def ac_factor(old, new, offense=300):
    """Melee per hit at the new AC against the old one. +50: an NPC's Defense skill / 5 (Mob::ACSum)."""
    return roll(offense, new + 50) / roll(offense, old + 50)


def abil_sql(ids, npc, comment):
    add = "".join("^%d,1" % k for k in ids)
    cond = " AND ".join("CONCAT('^', IFNULL(special_abilities, ''), '^') NOT LIKE '%%^%d,%%'" % k for k in ids)
    return ("UPDATE npc_types SET special_abilities = TRIM(LEADING '^' FROM CONCAT(IFNULL(special_abilities, ''), '%s')) "
            "WHERE id = %d AND %s;  -- %s" % (add, npc, cond, comment))


def boss_hp(B, grade):
    return ["UPDATE npc_types SET hp = %d WHERE id = %d AND hp = %d;  -- %s: %s" % (
        b["p_hp"][0], b["id"], b["live"]["hp"], nm(b), b["p_hp"][2]) for b in B if b["p_hp"] and b["p_hp"][1] == grade]


def self_sql(B):
    out = []
    for b in B:
        if b["p_self"]:
            s, r = b["p_self"], b["live"]
            out.append("UPDATE npc_types SET %s WHERE id = %d AND %s;  -- %s: level, from the wiki" % (
                ", ".join("%s = %d" % x for x in s.items()), b["id"], " AND ".join("%s = %d" % (k, r[k]) for k in s), nm(b)))
    return out


def hits_sql(npc, r, lo, hi, dl, comment):
    new = [(c, r[c], v) for c, v in (("mindmg", lo), ("maxdmg", hi), ("attack_delay", dl)) if r[c] != v]
    return "UPDATE npc_types SET %s WHERE id = %d AND %s;  -- %s" % (
        ", ".join("%s = %d" % (c, v) for c, _, v in new), npc, " AND ".join("%s = %d" % (c, v) for c, v, _ in new), comment) if new else None


# The six bosses that swing slower than the 10 to 20 of raid mobs: the user took their hits and delay on 2026-12-23.
# Not the 4 attacks a round: Velketor with both would do 3.6 times his melee of today.
SIX = {129003, 113215, 113071, 112025, 39138, 39159}


def boss_melee(B, on):
    """on: hits and delay of SIX. Otherwise the rest, with every change to the attacks a round."""
    out = []
    for b in B:
        m = b["p_melee"]
        if m and on and b["id"] in SIX:
            out.append(hits_sql(b["id"], b["live"], m["min"], m["max"], m["delay"], "%s: %s" % (
                nm(b), "; ".join(x for x in m["why"] if not x.startswith("attacks")))))
        elif m and not on and b["id"] in SIX:
            if m["add7"]:
                out.append(abil_sql([7], b["id"], "%s: opens the off hand, 2 -> 4 attacks a round" % nm(b)))
        elif m and not on:
            x = hits_sql(b["id"], b["live"], m["min"], m["max"], m["delay"], "%s: %s" % (nm(b), "; ".join(m["why"])))
            out += [x] if x else []
            if m["add7"]:
                out.append(abil_sql([7], b["id"], "%s: opens the off hand, 2 -> 4 attacks a round" % nm(b)))
    return out


RULE = "Combat:NPCTripleAttackInLiveRounds"


def swap_sql(x, old, new, comment):
    """Takes the abilities in old out of the list, and puts new, if any, in the place of the first one it has."""
    have = [k for k in old if k in ab_of(x)]
    e = "CONCAT('^', special_abilities, '^')"
    for n, k in enumerate(have):
        e = "REPLACE(%s, '^%d,1^', '%s')" % (e, k, "^%d,1^" % new if new and not n else "^")
    return "UPDATE npc_types SET special_abilities = TRIM(BOTH '^' FROM %s) WHERE id = %d AND %s;  -- %s: %s, wiki %s" % (
        e, x["id"], " AND ".join("CONCAT('^', special_abilities, '^') LIKE '%%^%d,1^%%'" % k for k in have), nm(x), comment, x["wiki"]["att_text"])


def triple_sql(X):
    return [abil_sql([6], x["id"], "%s: triple, wiki %s" % (nm(x), x["wiki"]["att_text"])) if x["p_triple"] == "add"
            else swap_sql(x, [6], None, "no triple") for x in X if x["p_triple"]]


def quad_sql(X):
    out = []
    for x in X:
        if x["p_quad"] == "add":
            out.append(abil_sql([7], x["id"], "%s: quad, wiki %s" % (nm(x), x["wiki"]["att_text"])))
        elif x["p_quad"] == "triple" and 6 not in ab_of(x):
            out.append(swap_sql(x, [7, 8], 6, "triple instead of quad"))
        elif x["p_quad"]:
            out.append(swap_sql(x, [7, 8], None, "triple alone, no quad or dual wield" if x["p_quad"] == "triple" else "no quad or dual wield"))
    return out


def after(x, b7=False, b10=False, b12=False):
    """The abilities of a mob once those blocks are in."""
    ab = ab_of(x)
    if b7 and (x.get("p_melee") or {}).get("add7"):
        ab |= {7}
    if b10 and x["p_triple"]:
        ab = ab | {6} if x["p_triple"] == "add" else ab - {6}
    if b12 and x["p_quad"]:
        ab = ab | {7} if x["p_quad"] == "add" else ab - {7, 8} | ({6} if x["p_quad"] == "triple" else set())
    return ab


def tops(x, ab, rule, fixed):
    """Most attacks a round, flurry (2 more) included when the wiki's number is over 4, with the usual off hand."""
    n = gear.rounds(ab, x["live"]["level"], gear.usual(x)[0], rule, fixed)[1]
    return n + 2 if raid_bosses.most(x) > 4 and 5 in ab else n


def abils(X, grade, ABIL):
    out = []
    for x in X:
        ks = [k for k, g in x["p_abil"].items() if g == grade]
        if ks:
            out.append(abil_sql(ks, x["id"], "%s: %s" % (nm(x), ", ".join(ABIL[k].lower() for k in ks))))
    return out


def trash_hp(T, grade):
    return ["UPDATE npc_types SET hp = %d WHERE id = %d AND hp = %d;  -- %s, %s, level %d: %s" % (
        t["p_hp"][0], t["id"], t["live"]["hp"], t["zone"], nm(t), t["live"]["level"], t["p_hp"][2])
        for t in T if t["p_hp"] and t["p_hp"][1] == grade]


ROUNDS = ["off hand: weapon %", "off hand: shield or other %", "attacks now, most", "attacks, setting on, most", "attacks, setting and shield fix, most",
          "triple (block 10)", "quad (block 12)"]


def rounds_row(x):
    ab, lv, hand = ab_of(x), x["live"]["level"], gear.usual(x)[0]
    return ["%.0f" % (100 * k) for k in x["gear"]] + [gear.rounds(ab, lv, hand, *k)[1] for k in ((False,), (True,), (True, True))] + [
        x["p_triple"], x["p_quad"]]


def write(B, T, O, OUT, ABIL, GUIDE):
    OUT.mkdir(parents=True, exist_ok=True)
    T.sort(key=lambda t: (t["zone"], nm(t).lower(), t["live"]["level"], t["id"]))
    ac = [b for b in B if b["p_ac"]]
    live = [
        ("1", "Boss AC, from the TAKP / Torven guideline (Cazic Thule: the wiki)", ["UPDATE npc_types SET AC = %d WHERE id = %d AND AC = %d;  -- %s" % (
            b["p_ac"], b["id"], b["live"]["AC"], nm(b)) for b in ac]),
        ("2", "Boss HP: the wiki and P2002 agree", boss_hp(B, "A")),
        ("3", "Trash HP: P2002 has the same mob at the same level, and the wiki is within 12% of it", trash_hp(T, "A")),
        ("4", "Missing special abilities that the wiki and P2002 both have", abils(B, "A", ABIL) + abils(T, "A", ABIL)),
        ("5", "Trash HP: mobs whose other levels are not documented; all levels of a mob change together", trash_hp(T, "C")),
        ("7a", "Boss melee, hits and delay of the six bosses slower than 20 (the wiki; four delays from P2002)", boss_melee(B, True))]
    live += [
        ("6", "Boss HP: the wiki is clear, P2002 differs or has nothing; Cazic Thule goes to the wiki's level", self_sql(B) + boss_hp(B, "B")),
        ("7b", "Boss melee, the others, from the wiki alone: hits, delay and attacks a round belong together", boss_melee(B, False)),
        ("8", "Trash hits, from the wiki alone, where its average hit is 1.5 times ours or more, or two thirds or less",
         [hits_sql(t["id"], t["live"], t["wiki"]["min"], t["wiki"]["max"], t["live"]["attack_delay"], "%s, %s: x%.1f" % (
             t["zone"], nm(t), t["hits"])) for t in T if t["hits"]]),
        ("9", "Missing special abilities, from the wiki alone", abils(B, "B", ABIL) + abils(T, "B", ABIL)),
        ("10", "Triple attack (6): added where the wiki has 3 attacks a round, removed where it has 2", triple_sql(B + T + O)),
        ("11", "The triple attack setting: after block 10, on a server built with proxeeus/Server#145 and #146", [
            "INSERT INTO rule_values (ruleset_id, rule_name, rule_value, notes) SELECT ruleset_id, '%s', 'true', 'NPCs with special ability 6 can hit three times' "
            "FROM rule_values WHERE rule_name = 'Combat:UseLiveCombatRounds' ON DUPLICATE KEY UPDATE rule_value = 'true';" % RULE]),
        ("12", "Quad (7) and dual wield (8) against the wiki's attacks a round: after block 11", quad_sql(B + T)),
        ("13", "Trash HP, from the wiki alone: mobs with twice its HP or more that blocks 3 and 5 leave, with their other levels", [
            "UPDATE npc_types SET hp = %d WHERE id = %d AND hp = %d;  -- %s, %s, level %d: %s" % (
                t["p_wiki"][0], t["id"], t["live"]["hp"], t["zone"], nm(t), t["live"]["level"], t["p_wiki"][1]) for t in T if t["p_wiki"]])]
    ids = sorted({b["id"] for b in B if b["p_ac"] or b["p_hp"] or b["p_melee"] or b["p_abil"]}
                 | {t["id"] for t in T if t["p_hp"] or t["hits"] or t["p_abil"] or t["p_wiki"]}
                 | {x["id"] for x in B + T + O if x["p_triple"] or x["p_quad"]})

    q = []
    q.append("-- Raid bosses and raid zone trash, Classic to Velious: AC, HP, melee and special abilities. DRAFT, not run.")
    q.append("-- Generated by tools/raid_bosses/raid_bosses.py on %s. Review audit/raid_bosses/README.md first." % DAY)
    q.append("-- Apply by hand, in the eqemu-docker folder; npc_types is read when a zone boots, so restart the zones after:")
    q.append("--   " + APPLY % "raid_bosses.sql")
    q.append("-- Every UPDATE names the value it was made from, so it skips a row edited since, and a second run changes nothing.")
    q.append("-- Every block is on (the user, 2026-12-23). undo.sql puts the old values back.\n"
             "-- FIRST start a server built with proxeeus/Server#145 and #146. An older one has no triple attack: mobs that go from quad to triple\n"
             "-- would do 2 attacks, and it deletes the setting of block 11 when it starts.\n")
    q.append("CREATE TABLE IF NOT EXISTS %s AS SELECT * FROM npc_types WHERE id IN (%s);\n" % (BAK, ", ".join(map(str, ids))))
    for k, title, rows in live:
        q += ["-- ==== Block %s: %s (%d) ====" % (k, title, len(rows)), "START TRANSACTION;"] + rows + ["COMMIT;\n"]
    (OUT / "raid_bosses.sql").write_text("\n".join(q))
    (OUT / "undo.sql").write_text(
        "-- Puts back level, HP, AC, melee and special abilities from the backup raid_bosses.sql made.\n--   %s\n"
        "UPDATE npc_types n JOIN %s b ON b.id = n.id SET %s;\n"
        "UPDATE rule_values SET rule_value = 'false' WHERE rule_name = '%s';  -- block 11\n" % (
            APPLY % "undo.sql", BAK, ", ".join("n.%s = b.%s" % (c, c) for c in COLS), RULE))

    lit = lambda v: "NULL" if v is None else str(v) if isinstance(v, int) else "'%s'" % str(v).replace("'", "''")
    rows = {x["id"]: x for x in B + T + O}
    (OUT / "rollback.sql").write_text("\n".join(
        ["-- The original values of every NPC raid_bosses.sql changes, read from the database on %s, before it was applied." % DAY,
         "-- Same result as undo.sql, but it does not need the backup table: use it if that table is gone. Restart the zones after.",
         "--   " + APPLY % "rollback.sql", "START TRANSACTION;"]
        + ["UPDATE npc_types SET %s WHERE id = %d;  -- %s" % (", ".join("%s = %s" % (c, lit(rows[i]["live"][c])) for c in COLS), i, nm(rows[i])) for i in ids]
        + ["UPDATE rule_values SET rule_value = 'false' WHERE rule_name = '%s';" % RULE, "COMMIT;\n"]))

    with open(OUT / "trash.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["zone", "id", "name", "level", "level wiki", "AC", "HP", "HP wiki", "HP P2002 same level", "HP proposed", "block",
                    "hits", "hits wiki", "delay", "attacks wiki", "hits far off", "abilities", "abilities to add", "note"] + ROUNDS)
        for t in T:
            r, k, o = t["live"], t["wiki"] or {}, t["old"] or {}
            w.writerow([t["zone"], t["id"], nm(t), r["level"], k.get("level"), r["AC"], r["hp"], k.get("hp"), o.get("hp"),
                        (t["p_hp"] or t["p_wiki"] or [None])[0], {"A": 3, "C": 5}[t["p_hp"][1]] if t["p_hp"] else 13 if t["p_wiki"] else None, "%d-%d" % (r["mindmg"], r["maxdmg"]),
                        k.get("dmg_text"), r["attack_delay"], k.get("att_text"), t["hits"] and "x%.1f" % t["hits"],
                        r["special_abilities"], ", ".join("%s (%s)" % (ABIL[x], "both" if g == "A" else "wiki") for x, g in t["p_abil"].items()), t["note"]] + rounds_row(t))

    with open(OUT / "bosses.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["id", "name", "expansion", "zone", "level", "AC", "AC wiki", "AC P2002", "AC proposed", "HP", "HP wiki",
                    "HP P2002", "HP proposed", "HP grade", "hits", "hits wiki", "hits P2002", "delay", "attacks wiki",
                    "delay P2002", "melee proposed", "melee block", "boss melee factor", "resists MR/CR/DR/FR/PR",
                    "resists wiki", "resists P2002", "abilities", "abilities to add", "spells", "respawn s", "respawn wiki", "notes"] + ROUNDS)
        for b in B:
            r, k, o, m = b["live"], b["wiki"], b["old"] or {}, b["p_melee"]
            res = lambda d: "/".join(str(d.get(x, "-")) for x in ("MR", "CR", "DR", "FR", "PR")) if d else ""
            w.writerow([b["id"], nm(b), b["exp"], b["zone"], r["level"], r["AC"], k["AC"], o.get("AC"), b["p_ac"], r["hp"], k["hp"],
                        o.get("hp"), b["p_hp"] and b["p_hp"][0], b["p_hp"] and b["p_hp"][1], "%d-%d" % (r["mindmg"], r["maxdmg"]),
                        k["dmg_text"], "%s-%s" % (o.get("mindmg"), o.get("maxdmg")) if o else "", r["attack_delay"], k["att_text"],
                        o.get("attack_delay"), m and "%d-%d @%d%s" % (m["min"], m["max"], m["delay"], " +quad" if m["add7"] else ""),
                        m and ("7a" if b["id"] in SIX else "7b"), "%.2f" % (b["press"][1] / b["press"][0]), res(r), res(k["res"]), res(o),
                        r["special_abilities"], ", ".join("%s (%s)" % (ABIL[x], g) for x, g in b["p_abil"].items()),
                        ", ".join(b["spells"]), b["respawn"], k["respawn"], " | ".join(b["notes"])] + rounds_row(b))

    n = {k: len(rows) for k, _, rows in live}
    hpA = [b for b in B if b["p_hp"] and b["p_hp"][1] == "A"]
    L = []
    w = L.append
    w("# Raid audit: bosses and trash, Classic to Velious\n")
    w("**Draft. Nothing has been applied.** %d raid boss rows, and %d trash and minor named (level 45 and up) in %d raid zones, "
      "compared with the P99 wiki (the offline copy) and P2002; boss AC from the TAKP / Torven guideline. Made on %s by "
      "`python3 tools/raid_bosses/raid_bosses.py`, which only reads. Bosses and mobs that only a script or a quest spawns (the Ring War, the Idol of Rallos Zek, Garzicor's Wraith, Bristlebane, Ragefire and others) "
      "are on a list by hand; there may be more of them.\n" % (len(B), len(T), len({t["zone"] for t in T}), DAY))
    w("- [raid_bosses.sql](raid_bosses.sql): the changes. [undo.sql](undo.sql): puts the old values back from the backup table that raid_bosses.sql makes. "
      "[rollback.sql](rollback.sql): the same without that table, every old value is in the file.")
    w("- Running the tool again after the SQL has been applied overwrites these files with the new values as the old ones: get them back from git.")
    w("- [bosses.csv](bosses.csv), [trash.csv](trash.csv): every value from every source, for each mob.\n")
    w("## Summary\n")
    w("| Block | What | Rows |\n|--:|---|--:|")
    for k, title, rows in live:
        w("| %s | %s | %d |" % (k, title, len(rows)))
    w("\nEvery block is on since 2026-12-23, on the user's word. Start a server built with proxeeus/Server#145 and #146 before applying: an older one "
      "has no triple attack, and it deletes the setting of block 11 when it starts.")
    w("\nCazic Thule follows the wiki, on the user's word: level 63 → 70, AC, HP, hits and delay. HP regeneration is not touched, on any mob. "
      "P2002 has the same level, AC, HP, hits and delay. At level 70 a level 60 raider resists his spells less often.")
    w("\n## What each source is good for\n")
    ex = [(t["wiki"]["hp"], [o["hp"] for o in t["same"]]) for t in T if t["wiki"] and t["wiki"]["hp"] and t["same"]]
    w("- **P2002: HP and yes/no abilities only.** Its rules are those of an older combat model: NPC hit chance capped at 75%, "
      "`NPCACFactor` 2.25, other AC softcaps. None of these rules exist here. Its AC, delay and damage were tuned for that, so they are not used, except for the delay of a few bosses that are far too slow here (see Attack delay).")
    w("- **The wiki: seen on P99, under P99's formulas.** The same warning holds for its hits, delay and attacks a round, so every "
      "melee change was the user's decision, and its AC is not used, except for Cazic Thule.")
    w("- **The two are not independent.** For %d of %d trash mobs the wiki's HP is, to the point, one of P2002's for that name. "
      "Agreement shows that our value is the odd one out, not that theirs is right." % (sum(a in b for a, b in ex), len(ex)))
    w("- **The TAKP guideline** was made for TAKP's code. The numbers look right for this server's roll (see below), but that is not proof.\n")
    w("## Bosses\n")
    w("\nAC (block 1) changes on %d bosses. The guideline gives numbers per tier; it does not say which Velious boss is easy or "
      "mid, so that split is mine.\n" % len(ac))
    w("| Tier | AC | Bosses changed |\n|---|--:|---|")
    for t, label in (("old", "Classic and Kunark"), ("easy", "Velious, easy"), ("mid", "Velious, mid"),
                     ("kael", "Kael"), ("tov", "Temple of Veeshan"), ("aow", "Avatar of War")):
        x = [nm(b) for b in ac if b["tier"] == t]
        w("| %s | %d | %s |" % (label, GUIDE[t], ", ".join(dict.fromkeys(x))))
    w("\nMelee per hit on a boss, by the server's own roll (`Mob::RollD20`, offense 300), against 200 AC: "
      + ", ".join("%d AC %d%%" % (a, round(100 * ac_factor(200, a))) for a in (300, 400, 700, 900)) + ".\n")
    w("### Proposed boss changes\n")
    w("`Boss melee` is the boss's melee output after the change against today's (mean hit x attacks / delay, before the tank's AC). "
      "**B** marks what rests on the wiki, not backed by P2002 (blocks 6, 7b and 9); the rest is in blocks 1, 2, 4 and 7a.\n")
    for exp in ("Classic", "Kunark", "Velious"):
        w("#### %s\n" % exp)
        w("| Boss | AC | HP | Hits @ delay | Attacks a round | Boss melee | Abilities to add |\n|---|---|---|---|---|--:|---|")
        same = []
        for b in B:
            if b["exp"] != exp:
                continue
            r, m = b["live"], b["p_melee"]
            if not (b["p_ac"] or b["p_hp"] or m or b["p_abil"]):
                same.append(nm(b))
                continue
            g = lambda x: " **B**" if x == "B" else ""
            now = "%d-%d @%d" % (r["mindmg"], r["maxdmg"], r["attack_delay"])
            new = m and "%d-%d @%d" % (m["min"], m["max"], m["delay"])
            w("| %s (%d) | %s | %s | %s | %s | %s | %s |" % (
                nm(b), b["id"], "%d → %d" % (r["AC"], b["p_ac"]) if b["p_ac"] else r["AC"],
                "{:,} → {:,}{}".format(r["hp"], b["p_hp"][0], g(b["p_hp"][1])) if b["p_hp"] else "{:,}".format(r["hp"]),
                "%s → %s%s" % (now, new, "" if b["id"] in SIX else g(m["grade"])) if m and new != now else now,
                "2 → 4%s" % g(m["grade"]) if m and m["add7"] else "", "x%.1f" % (b["press"][1] / b["press"][0]) if m else "",
                ", ".join(ABIL[k].lower() + g(x) for k, x in b["p_abil"].items())))
        if same:
            w("\nNo change: %s." % ", ".join(dict.fromkeys(same)))
        w("")
    w("## Trash\n")
    w("### HP between level 47 and 55\n")
    w("Our ordinary trash has about twice the HP of the other two sources at these levels, then drops back at 56. The jump is in our own "
      "numbers, so it does not depend on which source is right. Level 50 is mostly unaffected.\n")
    w("A mob that spawns at several levels changes at all of them or none. Where only some levels are documented, the whole mob is in "
      "block 5: the other levels get the ordinary HP for their level, or the same share as the documented level.\n")
    w("| Level | Ours (commonest) | Ordinary mob in P2002 and the wiki |\n|--:|--:|--:|")
    import trash as TR
    for lv in range(46, 61):
        v = [t["live"]["hp"] for t in T if t["live"]["level"] == lv and t["zone"] != "mischiefplane"]
        r10 = [round(x, -2) for x in v]
        w("| %d | %s | %s |" % (lv, "{:,}".format(max(set(r10), key=r10.count)) if v else "", "{:,}".format(TR.CURVE[lv])))
    w("\n### By zone\n")
    w("| Zone | Mobs | On the wiki | HP, documented (block 3) | HP, partly estimated (block 5) | HP down / up | Hits far off (block 8) | Abilities missing (4 / 9) |")
    w("|---|--:|--:|--:|--:|--:|--:|--:|")
    for z in TR.NAMES:
        x = [t for t in T if t["zone"] == z]
        h = [t for t in x if t["p_hp"]]
        w("| %s | %d | %d | %d | %d | %d / %d | %d | %d / %d |" % (
            TR.NAMES[z], len(x), sum(bool(t["wiki"]) for t in x), sum(t["p_hp"][1] == "A" for t in h), sum(t["p_hp"][1] == "C" for t in h),
            sum(t["p_hp"][0] < t["live"]["hp"] for t in h), sum(t["p_hp"][0] > t["live"]["hp"] for t in h), sum(bool(t["hits"]) for t in x),
            sum("A" in t["p_abil"].values() for t in x), sum("B" in t["p_abil"].values() for t in x)))
    w("\nMischief and Sleeper's Tomb hold P2002's own rows, so P2002 cannot check them.\n")
    w("### Largest trash HP changes in block 3\n")
    w("| Mob | Zone | Level | HP | Wiki |\n|---|---|--:|---|--:|")
    big = sorted((t for t in T if t["p_hp"] and t["p_hp"][1] == "A"), key=lambda t: -max(t["p_hp"][0] / t["live"]["hp"], t["live"]["hp"] / t["p_hp"][0]))
    for t in big[:25]:
        w("| {} ({}) | {} | {} | {:,} → {:,} | {:,} |".format(nm(t), t["id"], TR.NAMES[t["zone"]], t["live"]["level"], t["live"]["hp"], t["p_hp"][0], t["wiki"]["hp"]))
    w("\n### HP from the wiki alone (block 13)\n")
    y, no = [t for t in T if t["p_wiki"]], [t for t in T if t["wiki_no"]]
    per = lambda v: ", ".join("%s %d" % (TR.NAMES[z], sum(t["zone"] == z for t in v)) for z in TR.NAMES if any(t["zone"] == z for t in v))
    two = [t for t in y if t["live"]["hp"] >= 2 * t["wiki"]["hp"]]
    w("%d mobs have at least twice the wiki's HP and are not in blocks 3 or 5, because P2002 does not back the wiki up. Block 13 changes %d of them, "
      "and %d other levels of the same mobs so that no level is left behind: %d in all (%s). It rests on one source.\n"
      % (len(two) + len(no), len(two), len(y) - len(two), len(y), per(y)))
    w("The other %d are left out, with the reason in trash.csv:\n" % len(no))
    for why in dict.fromkeys(re.sub(r"level \d.*", "other levels", t["wiki_no"]) for t in no):
        v = [t for t in no if re.sub(r"level \d.*", "other levels", t["wiki_no"]) == why]
        w("- %s (%d): %s." % (why[0].upper() + why[1:], len(v), ", ".join(dict.fromkeys(nm(t) for t in v))))
    w("")
    w("### Trash AC\n")
    w("Left at 200 for level 50 and up, which is the guideline's value for common NPCs. Temple of Veeshan's minor named dragons also "
      "have 200 (%d mobs there have 50,000 HP or more). The guideline puts ToV dragons at 700 without saying whether it means these; not in the SQL.\n"
      % sum(t["zone"] == "templeveeshan" and t["live"]["hp"] >= 50000 and t["live"]["AC"] == 200 for t in T))
    w("## Double, triple, quad and dual wield\n")
    X = B + T
    names = lambda k: ", ".join(dict.fromkeys(nm(x) for x in k)) or "none"
    w("Triple (6), quad (7) and dual wield (8) are special abilities; double attack is a skill that comes with the level. With "
      "`Combat:UseLiveCombatRounds` on (zone/attack.cpp, `DoMainHandAttackRounds` and `DoOffHandAttackRounds`), a level 66 mob makes:\n")
    w("| Has | Off hand | Most a round | Mean | With a flurry |\n|---|---|--:|--:|--:|")
    for what, hand, a in (("nothing", "empty", ({}, 66, "", True)), ("triple, setting on", "empty", ({6}, 66, "", True)),
                          ("triple, setting on", "shield or other", ({6}, 66, "other", True)),
                          ("the same, with the shield fix", "shield or other", ({6}, 66, "other", True, True)),
                          ("quad or dual wield", "empty or weapon", ({7}, 66, "", True)), ("quad or dual wield", "shield or other", ({7}, 66, "other", True)),
                          ("nothing", "weapon", ({}, 66, "weapon", True))):
        mean, top = gear.rounds(*a)
        w("| %s | %s | %d | %.2f | %d |" % (what, hand, top, mean, top + 2))
    w("\nQuad and dual wield are the same thing here: both open the off hand, which can double too. Flurry is 2 more attacks, 20% of the rounds unless the mob has its own chance.\n")
    w("### Mobs wear their loot\n")
    w("A mob equips its own loot, and `NPC::Attack` cancels an off hand swing when the item there is not a one hand weapon. So a shield or an orb takes "
      "the off hand away, even from a mob with quad; a weapon opens it, even without quad. tools/raid_bosses/gear.py rolls each loot table %d times the way "
      "zone/loot.cpp does; the shares are in the CSV files.\n" % gear.ROLLS)
    six = [x for x in X if 6 in ab_of(x) and not {7, 8} & ab_of(x)]
    stuck = [x for x in six if x["gear"][1] > 0.99]
    part = [x for x in six if 0.01 < x["gear"][1] <= 0.99]
    w("- **The triple of proxeeus/Server#145 stops at any item in the off hand, a shield too.** %d mobs with triple always spawn with one, so the setting does "
      "nothing for them, and %d more lose it on some spawns. The off hand of these mobs cannot attack, so nothing replaces it: they stay at 2. The code "
      "has to look at whether the item can attack (\"the shield fix\" below; proxeeus/Server#146, merged, not tested in game yet)." % (len(stuck), len(part)))
    w("  - Always: %s." % names(stuck))
    w("  - Sometimes: %s." % ", ".join("%s (%.0f%%)" % (nm(x), 100 * x["gear"][1]) for x in sorted(part, key=lambda x: -x["gear"][1])))
    lost = sorted((x for x in X if {7, 8} & ab_of(x) and x["gear"][1] > 0.01), key=lambda x: -x["gear"][1])
    w("- Quad mobs that drop to 2 attacks on the spawns where they hold such an item, with or without the setting: %s.\n" % ", ".join(
        "%s (%.0f%%)" % (nm(x), 100 * x["gear"][1]) for x in lost))
    w("### Against the wiki\n")
    C = [x for x in X if raid_bosses.most(x)]
    w("%d mobs have a clear number of attacks on the wiki. The most each can make here, with its usual off hand, against the wiki's most:\n" % len(C))
    w("| | Fewer here | Same | More here |\n|---|--:|--:|--:|")
    for what, rule, fixed, bl in (("Today", False, False, {}), ("Setting on (block 11)", True, False, {}), ("+ block 10", True, False, {"b10": 1}),
                                  ("+ the shield fix", True, True, {"b10": 1}), ("+ block 7b's quad", True, True, {"b10": 1, "b7": 1}),
                                  ("+ block 12", True, True, {"b10": 1, "b7": 1, "b12": 1})):
        d = [tops(x, after(x, **bl), rule, fixed) - max(2, raid_bosses.most(x)) for x in C]
        w("| %s | %d | %d | %d |" % (what, sum(k < 0 for k in d), sum(k == 0 for k in d), sum(k > 0 for k in d)))
    end = {"b10": 1, "b7": 1, "b12": 1}
    low = [x for x in C if tops(x, after(x, **end), True, True) < max(2, raid_bosses.most(x))]
    high = [x for x in C if tops(x, after(x, **end), True, True) > max(2, raid_bosses.most(x))]
    w("\nStill fewer after all that: %s.\n" % ", ".join("%s (%s)" % (nm(x), x["wiki"]["att_text"]) for x in low))
    w("Still more: %d, of which %d usually spawn with a weapon in the off hand from their loot.\n" % (len(high), sum(gear.usual(x)[0] == "weapon" for x in high)))
    w("### Blocks 10 and 12\n")
    pick = lambda k, v, Y: [x for x in Y if x[k] == v]
    w("Block 10 does nothing while the setting is off, so it goes in before block 11.\n")
    w("- Triple added, 3 on the wiki: %s." % names(pick("p_triple", "add", X)))
    w("- Triple removed, 2 on the wiki: %s." % names(pick("p_triple", "remove", X)))
    w("- Triple removed, 2 on the wiki, outside the raid zones (the setting is server wide): %s." % names(pick("p_triple", "remove", O)))
    keep = [x for x in O if not x["p_triple"]]
    w("- Outside the raid zones, triple left: %s." % ", ".join("%s (%s, %s)" % (nm(x), x["zone"], "wiki " + x["wiki"]["att_text"] if x["wiki"] else "nothing usable on the wiki") for x in keep))
    w("- Dread, Fright and Terror keep it: the wiki names the ability.\n")
    w("Block 12 follows the wiki for quad, like all melee here. It comes after the setting, or its triple does nothing.\n")
    w("- Quad added, 4 on the wiki: %s." % names(pick("p_quad", "add", X)))
    w("- Triple instead of quad, 3 on the wiki: %s." % names(pick("p_quad", "triple", X)))
    w("- Quad and dual wield removed, 2 on the wiki: %s.\n" % names(pick("p_quad", "remove", X)))
    w("## Attack delay\n")
    dl = sorted(b["wiki"]["delay"] for b in B if b["wiki"]["delay"])
    slow = [b for b in B if b["live"]["attack_delay"] > 20 and b["id"] in SIX]
    w("`attack_delay` is in tenths of a second: 16 is a round every 1.6 s, divided by haste, never under 0.4 s; the off hand has its own "
      "timer with the same delay (zone/attack.cpp, `NPC::SetAttackTimer`). Raid mobs normally have 10 to 20: so do %d of the %d boss rows "
      "here, and the %d the wiki gives a delay for (`4 (13 Delay)`) have %d to %d.\n" % (len(B) - len(slow), len(B), len(dl), dl[0], dl[-1]))
    w("The percentage on other wiki pages (`4 (75%)`) is not a speed. It follows the mob's level: 84% at level 51, 81% at 60, 75% at 70. It is not used.\n")
    w("These are slower than that here. Block 7a, live, has a delay for them: the wiki's, or P2002's number where the wiki has none.\n")
    w("| Boss | Delay here | Block 7a | From |\n|---|--:|--:|---|")
    for b in slow:
        m = b["p_melee"]
        w("| %s (%d) | %d | %s | %s |" % (nm(b), b["id"], b["live"]["attack_delay"], m["delay"] if m else "", "wiki" if b["wiki"]["delay"] else "P2002"))
    w("")
    w("## Looked at and left alone\n")
    form = [b for b in B if b["live"]["FR"] == 3 * b["live"]["level"]]
    w("- **Resists.** %d of the %d have a fire resist of exactly 3 x level, and the wiki's and P2002's numbers are often much lower. That "
      "is not a mistake to fix: the server's era resist roll (`Spells:EraResistModel`, zone/spells.cpp) is built on 3 x level = 20%% "
      "resisted, so the wiki's scale would make most of these bosses take nearly every spell. The numbers are in the CSV." % (len(form), len(B)))
    w("- **Spells.** Read by hand from the CSV and the wiki pages: Lady Mirenilla (124077) and Dagarn the Destroyer (124011) lack Call "
      "of the Zero, which the wiki says they cast; Maestro of Rancor has Deadly Lifetap where the wiki names a Maestro Lifetap. The "
      "other spells the wiki says a boss casts are in its spell list or script. No spell change is in the SQL.")
    w("- **HP regeneration.** Nearly all have 75 a tick here. The wiki and P2002 have more on many, but neither says whether that is "
      "in or out of combat. Left.")
    w("- **Sleeper's Tomb.** AC, HP and resists here are P2002's exactly, and the wiki has much less HP. Left.")
    w("- **Dungeon trash outside the raid zones** (Sebilis, Chardok, Karnor's, Velketor's) and mobs that only a script spawns: not covered.")
    w("- **Trash where the sources disagree on HP:** %d mobs, noted in trash.csv, not in the SQL.\n" % sum(bool(t["note"]) for t in T))
    w("## To look at\n")
    for b in B:
        for x in b["notes"]:
            w("- %s (%d): %s." % (nm(b), b["id"], x))
    w("")
    see = [b for b in B if b["wiki_see"]]
    if see:
        w("The wiki says these see invisible or see hide, and ours don't (not in the SQL): " +
          ", ".join("%s (%s)" % (nm(b), ", ".join(b["wiki_see"])) for b in see) + ".\n")
    w("### Respawn times\n\nFor information; not in the SQL.\n\n| Boss | Here | Wiki |\n|---|--:|---|")
    for b in B:
        if b["respawn"] and b["wiki"]["respawn"]:
            h = b["respawn"] / 3600
            w("| %s | %s | %s |" % (nm(b), "%.1f days" % (h / 24) if h >= 48 else "%.1f hours" % h, b["wiki"]["respawn"].replace("|", "/")[:60]))
    w("\n## How sure this is\n")
    w("- The wiki is edited by players and describes P99, itself an emulator. Nothing here proves what 2001 was like.")
    w("- The TAKP guideline (wiki.takp.info, Database Editor:NPCs) and Torven's post (eqemulator.org, thread 40543) were read "
      "through search summaries; both sites refuse automated reading. TAKP's numbers are guidelines for its own server.")
    w("- The SQL was checked on an in-memory SQLite copy of these rows (every UPDATE hits its row, a second run changes nothing, every "
      "changed row is in the backup, undo.sql puts every row back), not on MariaDB.")
    (OUT / "README.md").write_text("\n".join(L) + "\n")
    print(", ".join("block %s: %d" % (k, n[k]) for k in n), "| rows in the backup:", len(ids))
