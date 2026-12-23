"""What a mob holds in its off hand after its loot is rolled, and the attacks a round that gives (called by raid_bosses.py; reads only).

Mobs wear their own loot (lootdrop_entries.equip_item). NPC::Attack cancels an off hand swing when the item there is not a one hand
weapon, so a shield or an orb takes the off hand away even from a mob with quad (7) or dual wield (8)."""
import random
from collections import defaultdict

import raid_bosses as R

PRIMARY, SECONDARY, SLOTS = 13, 14, 23
ONE_HAND = {0, 2, 3, 45}  # EQ::ItemData::IsType1HWeapon
ROLLS = 3000


def load(X):
    """x["gear"] = the share of spawns with a weapon, and with something that is not a weapon, in the off hand."""
    tables = {int(r["id"]): int(r["loottable_id"]) for r in R.sql(
        "SELECT id, loottable_id FROM npc_types WHERE id IN (%s)" % ",".join(str(x["id"]) for x in X))}
    used = ",".join(map(str, sorted(set(tables.values())))) or "0"
    entries, drops = defaultdict(list), defaultdict(list)
    for r in R.sql("SELECT * FROM loottable_entries WHERE loottable_id IN (%s) ORDER BY loottable_id, lootdrop_id" % used):
        entries[int(r["loottable_id"])].append((int(r["lootdrop_id"]), int(r["multiplier"]), int(r["droplimit"]), int(r["mindrop"]), float(r["probability"])))
    for r in R.sql("SELECT DISTINCT e.lootdrop_id, e.chance, e.multiplier, e.equip_item, i.id, i.nopet, i.slots, i.ac, i.hp, i.itemtype "
                   "FROM lootdrop_entries e JOIN items i ON i.id = e.item_id JOIN loottable_entries t ON t.lootdrop_id = e.lootdrop_id "
                   "WHERE t.loottable_id IN (%s) ORDER BY e.lootdrop_id, i.id" % used):
        drops[int(r["lootdrop_id"])].append((float(r["chance"]), int(r["multiplier"]), r["equip_item"] != "0" and r["nopet"] == "0",
                                             int(r["slots"]), int(r["ac"]), int(r["hp"]), int(r["itemtype"])))
    done = {}
    for x in X:
        t = tables[x["id"]]
        if t not in done:
            done[t] = simulate(entries[t], drops, random.Random(t))
        x["gear"] = done[t]


def simulate(entries, drops, rnd):
    if not any(e[2] and e[3] >> SECONDARY & 1 for d in entries for e in drops[d[0]]):
        return 0.0, 0.0
    weapon = other = 0
    for _ in range(ROLLS):
        worn = {}
        for drop, times, limit, least, chance in entries:  # NPC::AddLootTable
            for _ in range(times):
                if chance and (chance == 100 or rnd.uniform(0, 100) <= chance):
                    roll(drops[drop], limit, least, worn, rnd)
        if SECONDARY in worn:
            if worn[SECONDARY][6] in ONE_HAND:
                weapon += 1
            else:
                other += 1
    return weapon / ROLLS, other / ROLLS


def roll(items, limit, least, worn, rnd):
    """NPC::AddLootDropTable"""
    if not items:
        return
    if limit == 0 and least == 0:
        for e in items:
            for _ in range(e[1]):
                if rnd.uniform(0, 100) <= e[0]:
                    equip(e, worn)
        return
    if len(items) > 100 and limit == 0:
        limit = 10
    limit, total, none, sure, n = max(limit, least), sum(e[0] for e in items), 1.0, any(e[0] >= 100 for e in items), 0
    for e in items:
        if e[0] < 100:
            none *= 1 - e[0] / 100
    for _ in range(limit):
        if n < least or sure or rnd.random() >= none:
            r = rnd.uniform(0, total)
            for e in items:
                if r < e[0]:
                    equip(e, worn)
                    n += 1
                    for _ in range(1, max(1, e[1])):
                        if rnd.uniform(0, 100) <= e[0]:
                            equip(e, worn)
                    break
                r -= e[0]


def equip(e, worn):
    """The slot search of NPC::AddLootDrop: the first empty slot, else the last one it improves."""
    if not e[2]:
        return
    better = None
    for s in range(SLOTS):
        if e[3] >> s & 1:
            if s not in worn:
                worn[s] = e
                return
            if e[4] > worn[s][4] or (e[4] == worn[s][4] and e[5] > worn[s][5]):
                better = s
                if e[3] == 1 << s:
                    break
    if better is not None:
        worn[better] = e


def rounds(ab, level, hand, rule=True, fixed=False):
    """(mean, most) attacks a round, without flurry or rampage. hand: "", "weapon" or "other". rule:
    Combat:NPCTripleAttackInLiveRounds. fixed: triple also when the item in the off hand cannot attack."""
    skill = (250 if level > 50 else level * 5) + (level if level > 35 else 0)
    da, dw = min(1, skill / 500), min(1, skill / 375)
    off = bool({7, 8} & set(ab)) or hand != ""
    swings = off and hand != "other"
    triple = rule and 6 in ab and not (swings if fixed else off)
    return 1 + da * (1 + (min(1, level / 100) if triple else 0)) + (dw * (1 + da) if swings else 0), 2 + triple + 2 * swings


def usual(x):
    """The commonest off hand of a mob's spawns, and its share."""
    a, b = x["gear"]
    return max((("", 1 - a - b), ("weapon", a), ("other", b)), key=lambda k: k[1])
