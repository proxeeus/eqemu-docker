#!/usr/bin/env python3
"""Builds the quest audit manifests: Project 1999 wiki x local quest scripts x database.

    build_manifest.py --zone freportw             dry run: prints a summary, writes nothing to audit/
    build_manifest.py --zone freportw --preview   also saves the manifest under tools/quest_audit/.cache
    build_manifest.py --all --write               writes audit/manifests/*.json, cross_zone_quests.json, INDEX.md

Every quest gets one bucket:
    MATCHED    on the wiki and in a local script
    WIKI_ONLY  on the wiki, no local script does it
    REPO_ONLY  a local script does it, the wiki has no page for it (or covers only part of it)

The buckets are a starting point for the audit, not a verdict: neither side is treated as right.
The same inputs always give the same output. The database is read once into .cache/db_snapshot.json
(--refresh-db reads it again). Rebuilding keeps the "audit" fields and the INDEX.md Status and Notes
columns that people filled in. Needs Python 3.9+, docker compose (for the database) and zstd.
"""
import argparse
import collections
import difflib
import glob
import json
import os
import re
import subprocess
import sys

import db_source
import script_index
import wiki_source
from common import NOT_IN_CLIENT, ZoneMap, norm
from wiki_source import ERA_ORDER

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CACHE = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".cache")
AUDIT = os.path.join(ROOT, "audit")

# Chains that span zones by design. They always go to cross_zone_quests.json, whatever the evidence.
NAMED_CHAINS = [
    ("epic", re.compile(r"_Epic_Quest$")),
    ("coldain_shawl", re.compile(r"Coldain_(Prayer_)?Shawl")),
    ("coldain_ring", re.compile(r"Coldain_Ring|10th_Coldain_Ring")),
    ("spirit_wracked_cord", re.compile(r"Spirit_Wracked_Cord")),
    ("plane_of_sky_tests", re.compile(r"Plane_of_Sky_Tests")),
    ("velious_class_armor", re.compile(r"(Kael|Skyshrine|Thurgadin)_Armor_Quests")),
    ("sleepers_tomb_key", re.compile(r"Key_to_Sleeper")),
    ("veeshans_peak_key", re.compile(r"Key_to_Veeshan")),
    ("old_sebilis_key", re.compile(r"Key_to_Old_Sebilis")),
]
# Quests the wiki starts in "Various" zones: one of the zones its text names, so that some zone owns them.
START_ZONE_OVERRIDE = {"Shaman_Epic_Quest": ["rathemtn"]}
CROSS_ZONE_CHAINS = {"epic", "coldain_shawl", "coldain_ring", "spirit_wracked_cord", "sleepers_tomb_key",
                     "veeshans_peak_key", "old_sebilis_key"}
QUEST_KINDS = ("handin", "gives_without_handin", "encounter")
DIALOGUE_MATCH = 0.3  # share of an NPC's wiki lines that must appear in its script


def shingles(text, n=4):
    w = re.findall(r"[a-z0-9]+", re.sub(r"[`']", "", text.lower()))
    return {tuple(w[i:i + n]) for i in range(len(w) - n + 1)}


class Builder:
    def __init__(self, refresh_db=False):
        db, self.db_hash = db_source.load(ROOT, CACHE, refresh_db)
        self.zones = ZoneMap(db["zones"])
        self.item_name = {int(r["id"]): r["name"] for r in db["items"]}
        self.items_by_name = collections.defaultdict(list)
        for i, n in self.item_name.items():
            self.items_by_name[norm(n)].append(i)
        self.faction_name = {int(r["id"]): r["name"] for r in db["factions"]}
        self.factions_by_name = collections.defaultdict(list)
        for i, n in self.faction_name.items():
            self.factions_by_name[norm(n)].append(i)
        # The wiki's short forms of "Coalition of Tradefolk Underground" (the game log cuts the name).
        for short in ("coalitionoftradefolkill", "coalitionoftradefolkundergroundillegal"):
            self.factions_by_name[short] = self.factions_by_name.get("coalitionoftradefolkunderground", [])
        self.npcs = {int(r["id"]): r for r in db["npcs"]}
        self.npcs_by_file, self.npcs_by_norm = collections.defaultdict(list), collections.defaultdict(list)
        for i, r in self.npcs.items():
            self.npcs_by_file[r["name"].replace("`", "-").lower()].append(i)
            self.npcs_by_norm[norm(r["name"])].append(i)
        self.npc_zones, self.zone_npcs = collections.defaultdict(set), collections.defaultdict(set)
        for r in db["spawns"]:
            self.npc_zones[int(r["npc_id"])].add(r["zone"])
            self.zone_npcs[r["zone"]].add(int(r["npc_id"]))

        zims = sorted(glob.glob(os.path.join(ROOT, "wiki", "*.zim")))
        if not zims:
            sys.exit("no .zim file in wiki/ (start the wiki container once to download it)")
        pages, alias, self.wiki_id = wiki_source.load_pages(zims[-1], CACHE)
        self.wiki_file = os.path.basename(zims[-1])
        self.wiki = wiki_source.Wiki(pages, alias, self.zones)
        quests = os.path.join(ROOT, "content", "quests")
        self.scripts = script_index.index(quests, os.path.join(ROOT, "server"),
                                          os.path.join(ROOT, "content", "lua_modules"))
        self.quests_commit = subprocess.run(["git", "-C", quests, "rev-parse", "--short=12", "HEAD"],
                                            capture_output=True, text=True).stdout.strip()
        dirty = subprocess.run(["git", "-C", quests, "status", "--porcelain"], capture_output=True, text=True).stdout
        self.quests_commit += "-dirty" if dirty.strip() else ""

        self.wiki_items = {norm(re.sub(r"_\(.*\)$", "", n)) for n, k in self.wiki.kind.items() if k == "item"}
        self.wiki_items |= {norm(n) for n, k in self.wiki.kind.items() if k == "item"}

        self.resolve_scripts()
        self.wiki_quests = [self.wiki.quest(n) for n in self.wiki.quest_pages()]
        for q in self.wiki_quests:
            if not q["start_zones"] and q["page"] in START_ZONE_OVERRIDE:
                q["start_zones"], q["start_zone_source"] = list(START_ZONE_OVERRIDE[q["page"]]), "override"
        self.match()

    # ---- scripts -> NPCs, the way the server picks a script for an NPC ----

    def resolve_scripts(self):
        spawned_by_script = collections.defaultdict(set)
        for s in self.scripts:
            spawned_by_script[s["folder"]].update(s["refs"].get("npc_ids", []))
        have = {(s["folder"], s["stem"].lower()): s for s in self.scripts if s["path"].count("/") == 1}
        for s in self.scripts:
            s["npcs"], zone = [], s["folder"]
            s["npc_name"] = s["stem"].replace("_", " ").lstrip("#").strip()
            if s["kind"] in ("item_or_spell", "encounter", "unreachable") or s["stem"] in (
                    "player", "default", "global_player", "global_npc", "global_bot", "zone_controller", "script_init"):
                continue
            if s["stem"].isdigit():
                ids = [int(s["stem"])] if int(s["stem"]) in self.npcs else []
                if ids:
                    s["npc_name"] = self.npcs[ids[0]]["name"].replace("_", " ").lstrip("#").strip()
            else:
                ids = self.npcs_by_file.get(s["stem"].lower(), [])
                if ids and all(self.npcs[i]["name"].replace("`", "-") != s["stem"] for i in ids):
                    s["flags"].append("file_name_case_differs")  # works on macOS, not on a Linux disk
            zid = int(self.zones.zones[zone]["zoneidnumber"]) if zone in self.zones.zones else None
            here = [i for i in ids if zone == "global" or zone in self.npc_zones[i]
                    or i in spawned_by_script[zone] or i // 1000 == zid]
            for i in here:
                if not s["stem"].isdigit() and (zone, str(i)) in have:
                    s["flags"].append("shadowed_by_id_script:%d" % i)
                s["npcs"].append({"id": i, "name": self.npcs[i]["name"], "level": int(self.npcs[i]["level"]),
                                  "spawns": sorted(self.npc_zones[i]) if zone == "global" else zone in self.npc_zones[i],
                                  "spawned_by_script": i in spawned_by_script[zone]})
            if not ids:
                s["flags"].append("npc_not_in_database")
            elif not here:
                s["flags"].append("npc_not_in_this_zone")
            elif zone != "global" and not any(n["spawns"] or n["spawned_by_script"] for n in s["npcs"]):
                s["flags"].append("npc_never_spawns")
            s["flags"].sort()

    # ---- wiki <-> scripts ----

    def item_keys(self, ids):
        return {norm(self.item_name[i]) for i in ids if i in self.item_name} - {""}

    def match(self):
        by_npc = collections.defaultdict(list)
        by_item = collections.defaultdict(set)
        for k, s in enumerate(self.scripts):
            if s["kind"] in ("item_or_spell", "unreachable"):
                continue
            by_npc[norm(s["npc_name"])].append(k)
            s["speech_set"] = shingles(" . ".join(s["speech"]))
            for j, h in enumerate(s["handins"]):
                h["id"], h["claimed_by"] = j, []
                h["req"] = self.item_keys(i["id"] for i in h["required_items"])
                h["rew"] = self.item_keys(i["id"] for i in h["gives"]["items"])
                for n in h["rew"]:
                    by_item[n].add(k)
            s["claimed_by"] = []
        ids_of = collections.defaultdict(set)
        for s in self.scripts:
            for h in s["handins"]:
                for i in h["required_items"] + h["gives"]["items"]:
                    ids_of[norm(self.item_name.get(i["id"], ""))].add(i["id"])
        # "Sealed Letter", "Tattered Note": one name, many different items, so weak evidence.
        shared = {n for n, ids in ids_of.items() if len(ids) > 1}
        for q in self.wiki_quests:
            self.merge_spellings(q)
            items = {norm(i["name"]) for i in q["items"].values()}
            wiki_req = {norm(i["name"]) for i in q["items"].values() if "required" in i["roles"]}
            wiki_rew = {norm(i["name"]) for i in q["items"].values() if "reward" in i["roles"]}
            people = {n for n, v in q["npcs"].items() if v["roles"] - {"mentioned"}}
            cand = {k for n in q["npcs"] for k in by_npc.get(n, [])}
            named = set(cand)
            cand |= {k for n in wiki_rew for k in by_item.get(n, ())}
            q["matches"], q["near"] = [], []
            for k in sorted(cand):
                s = self.scripts[k]
                n = norm(s["npc_name"])
                is_named, is_person = k in named, n in people
                hits = []
                for h in s["handins"]:
                    req, rew = h["req"] & items, h["rew"] & items
                    all_req = bool(h["req"]) and h["req"] <= items
                    no_item_reward = not h["rew"]
                    if req and rew and (is_named or all_req) and (req | rew) - shared:
                        hits.append((h, "required_and_reward"))
                    elif req and rew and is_named:
                        hits.append((h, "shared_item_name"))
                    elif is_named and h["rew"] & wiki_rew:
                        hits.append((h, "reward_only"))
                    elif is_person and all_req and (no_item_reward or h["req"] & wiki_req):
                        hits.append((h, "required_only" if h["req"] - shared else "shared_item_name"))
                    elif is_person and h["required_items"] and all(
                            self.in_text(i["id"], q["text"]) for i in h["required_items"]):
                        hits.append((h, "named_in_text"))
                    elif is_person and h["required_coin"] and not h["required_items"] and (
                            all(self.in_text(i["id"], q["text"]) for i in h["gives"]["items"]) if h["rew"]
                            else re.search(r"\b\d+ ?(gp|sp|cp|pp|gold|silver|copper|platinum)\b", q["text"])):
                        hits.append((h, "coin_handin"))
                wiki_lines = set().union(*(shingles(x) for x in q["lines"].get(n, []))) if n in q["lines"] else set()
                talk = len(wiki_lines & s["speech_set"]) / len(wiki_lines) if len(wiki_lines) >= 5 else None
                if hits or (is_person and talk is not None and talk >= DIALOGUE_MATCH):
                    q["matches"].append({"script": s, "hits": hits, "dialogue": talk})
                elif is_person and (s["kind"] != "flavour" or q["npcs"][n]["roles"] & {"giver", "speaker"}):
                    q["near"].append({"script": s["path"], "kind": s["kind"], "handins": len(s["handins"]),
                                      "dialogue_overlap": None if talk is None else round(talk, 2)})
            self.drop_copies(q)
            for m in q["matches"]:
                m["script"]["claimed_by"].append(q["page"])
                for h, _ in m["hits"]:
                    h["claimed_by"].append(q["page"])
            self.classify(q)

    def in_text(self, item_id, text):
        """The item's full name appears in the page text (the wiki often leaves items unlinked)."""
        words = " ".join(re.findall(r"[a-z0-9]+", re.sub(r"[`'*]", "", self.item_name.get(item_id, "").lower())))
        return len(words) > 4 and re.search(r"\b%ss?\b" % re.escape(words), text) is not None

    def merge_spellings(self, q):
        """Folds typos and short forms ("Larn Burgal", "Sir Lucan") into the page's real NPC name."""
        for n in sorted(q["npcs"]):
            if n in self.npcs_by_norm:
                continue
            real = [m for m in q["npcs"] if m in self.npcs_by_norm
                    and ((len(n) >= 5 and m.startswith(n)) or difflib.SequenceMatcher(None, n, m).ratio() >= 0.85)]
            if len(real) == 1:
                v = q["npcs"].pop(n)
                q["npcs"][real[0]]["roles"] |= v["roles"]
                q["npcs"][real[0]].setdefault("also_spelled", []).append(v["name"])
                if n in q["lines"]:
                    q["lines"].setdefault(real[0], []).extend(q["lines"].pop(n))

    def drop_copies(self, q):
        """An NPC name scripted in several zones: keep the copies in zones the wiki page talks about."""
        groups = collections.defaultdict(list)
        for m in q["matches"]:
            groups[norm(m["script"]["npc_name"])].append(m)
        about = set(q["start_zones"]) | set(q["related_zones"]) | set(q["linked_zones"])
        drop = []
        for ms in groups.values():
            inside = [m for m in ms if m["script"]["folder"] in about]
            if inside and len(inside) < len(ms):
                drop += [m for m in ms if m not in inside]
        q["matches"] = [m for m in q["matches"] if m not in drop]
        q["other_zone_copies"] = sorted(m["script"]["path"] for m in drop)

    def npc_home(self, name, q):
        """Zones an NPC of this quest lives in: the database first, else its wiki page."""
        ids = self.npcs_by_norm.get(name, [])
        zones = sorted({z for i in ids for z in self.npc_zones[i]})
        wiki = sorted({z for p in self.wiki.npc_pages.get(name, []) for z in self.wiki.npc(p)["zones"]})
        return zones, wiki

    def classify(self, q):
        levels = {h[1] for m in q["matches"] for h in m["hits"]}
        if "required_and_reward" in levels:
            q["bucket"], q["confidence"] = "MATCHED", "high"
        elif levels:
            q["bucket"], q["confidence"] = "MATCHED", "medium" if levels - {"shared_item_name"} else "low"
        elif q["matches"]:
            q["bucket"], q["confidence"] = "MATCHED", "dialogue_only"
        else:
            q["bucket"], q["confidence"] = "WIKI_ONLY", None
        q["npc_info"], stops, missing = {}, {}, []
        for n, v in sorted(q["npcs"].items()):
            db, wiki = self.npc_home(n, q)
            q["npc_info"][n] = {"db_zones": db, "wiki_zones": wiki, "in_db": n in self.npcs_by_norm}
            if v["roles"] - {"mentioned"} and n not in self.npcs_by_norm:
                missing.append(v["name"])
            if v["roles"] & {"giver", "speaker"}:  # not mobs that are only killed for an item
                home = [z for z in q["start_zones"] if z in db or z in wiki] or wiki or (db if len(db) == 1 else [])
                if len(home) == 1 and self.zones.is_trilogy(home[0]):
                    stops[n] = home[0]
        script_zones = {m["script"]["folder"] for m in q["matches"] if m["hits"]} - {"global"}
        if not q["start_zones"]:
            z = sorted(set(stops.values()) or script_zones)
            giver = sorted({stops[n] for n, v in q["npcs"].items() if n in stops and "giver" in v["roles"]})
            q["start_zones"] = giver or (z if len(z) == 1 else [])
            q["start_zone_source"] = "npc_home" if q["start_zones"] else None
        # "Qeynos" or "Freeport" names several zones: keep the one where the quest's NPC stands.
        if len(q["start_zones"]) > 1:
            keep = [z for z in q["start_zones"] if z in script_zones or z in stops.values()]
            q["start_zones"] = keep or q["start_zones"]
        q["interaction_zones"] = sorted(script_zones | set(stops.values()))
        away = sorted(set(q["interaction_zones"]) - set(q["start_zones"]))
        q["chain"] = next((c for c, rx in NAMED_CHAINS if rx.search(q["page"])), None)
        q["cross_zone"] = ("npc_chain" if (away if q["start_zones"] else len(q["interaction_zones"]) > 1)
                           or q["chain"] in CROSS_ZONE_CHAINS
                           else "gather_only" if q["related_zones"] or q["linked_zones"] else None)
        q["era_source"] = "page" if q["era"] else None
        if not q["era"] and q["chain"] == "epic":  # one epic page has no era tag; the others say Sept 2000
            q["era"], q["era_source"] = "Kunark", "chain"
        if not q["era"] and q["start_zones"]:
            q["era"] = max((self.zone_era(z) for z in q["start_zones"]), key=ERA_ORDER.index)
            q["era_source"] = "start_zone"
        if not q["matches"]:
            givers = [n for n, v in q["npcs"].items() if "giver" in v["roles"]] or \
                     [n for n, v in q["npcs"].items() if v["roles"] - {"mentioned"}]
            if not givers:
                q["reason"] = "wiki_page_names_no_npc"
            elif all(n not in self.npcs_by_norm for n in givers):
                q["reason"] = "npc_not_in_database"
            elif any(x["handins"] for x in q["near"]):
                q["reason"] = "npc_script_has_other_handins"
            elif q["near"]:
                q["reason"] = "npc_script_without_handin"
            else:
                q["reason"] = "npc_has_no_script"
        else:
            q["reason"] = None
        used = set().union(*(h["req"] | h["rew"] for m in q["matches"] for h, _ in m["hits"]), set())
        q["uncovered"] = sorted(i["name"] for i in q["items"].values()
                                if i["roles"] & {"required", "reward"} and norm(i["name"]) not in used)
        q["missing_npcs"] = missing

    def zone_era(self, z):
        e = int(self.zones.zones[z]["expansion"]) if z in self.zones.zones else 99
        return ERA_ORDER[e] if e <= 2 else "Post-Velious"

    # ---- output ----

    def item(self, i, **more):
        return dict({"id": i, "name": self.item_name.get(i)}, **more)

    def handin_json(self, h):
        g = h["gives"]
        out = {"line": h["line"],
               "requires": [self.item(i["id"], qty=i["qty"]) for i in h["required_items"]],
               "gives": [self.item(i["id"], **({"random": True} if i["random"] else {})) for i in g["items"]],
               "factions": [{"id": f["id"], "name": self.faction_name.get(f["id"]), "value": f["value"]}
                            for f in g["factions"]],
               "exp": g["exp"]}
        for k, v in (("requires_coin", h["required_coin"]), ("gives_coin", g["coin"]), ("faction_gate", h["faction_gate"]),
                     ("npc_refs", g["npc_refs"]), ("unresolved", g["unresolved"] + (["requirement"] if h["unresolved_check"] else []))):
            if v:
                out[k] = v
        unknown = [i["id"] for i in h["required_items"] + g["items"] if i["id"] not in self.item_name]
        if unknown:
            out["item_ids_not_in_database"] = unknown
        return out

    def wiki_json(self, q):
        items = collections.defaultdict(list)
        for page, it in sorted(q["items"].items()):
            e = {"name": it["name"], "db_ids": self.items_by_name.get(norm(it["name"]), [])[:12]}
            if it["qty"]:
                e["qty"] = it["qty"]
            for r in sorted(it["roles"]) if it["roles"] != {"mentioned"} else ["mentioned"]:
                if r != "mentioned" or it["roles"] == {"mentioned"}:
                    items[r].append(e)
        out = {
            "id": "wiki:" + q["page"], "bucket": q["bucket"], "title": q["title"],
            "match": {"confidence": q["confidence"], "reason": q["reason"]},
            "wiki_page": q["page"], "wiki_revision": q["rev"],
            "start_zones": q["start_zones"], "start_zone_source": q["start_zone_source"],
            "secondary_zones": sorted(set(q["related_zones"]) | (set(q["interaction_zones"]) - set(q["start_zones"]))),
            "cross_zone": q["cross_zone"], "chain": q["chain"],
            "era": q["era"], "era_tags": q["era_tags"], "era_source": q["era_source"],
            "min_level": q["min_level"], "min_level_text": q["min_level_text"], "classes": q["classes"],
            "required_faction": q["required_faction"],
            "npcs": [dict({"name": v["name"], "roles": sorted(v["roles"])}, **dict(
                         {"also_spelled": v["also_spelled"]} if "also_spelled" in v else {}, **q["npc_info"][n]))
                     for n, v in sorted(q["npcs"].items())],
            "required_items": items["required"], "reward_items": items["reward"], "mentioned_items": items["mentioned"],
            "faction_hits": [{"name": n, "change": d, "amount": a, "db_ids": self.factions_by_name.get(norm(n), [])}
                             for n, d, a in q["factions"]],
            # MATCHED only says that some of the quest is scripted. These wiki items are in no matched hand-in:
            # a missing step, a drop or combine that needs none, or a differently named item.
            "items_in_no_matched_handin": q["uncovered"] if q["matches"] else [],
            "scripts": [{"path": m["script"]["path"], "npc": m["script"]["npc_name"],
                         "dialogue_overlap": None if m["dialogue"] is None else round(m["dialogue"], 2),
                         "handins": [dict(self.handin_json(h), match=why) for h, why in m["hits"]]}
                        for m in q["matches"]],
            "audit": {"status": "pending", "notes": ""},
        }
        for k, v in (("npc_scripts_without_this_quest", q["near"]), ("same_npc_other_zones", q["other_zone_copies"]),
                     ("npcs_not_in_database", q["missing_npcs"]), ("unmapped_zone_text", q["unmapped_zone_text"]),
                     ("flags", q["flags"])):
            if v:
                out[k] = v
        return out

    def repo_json(self, s):
        """The part of a script that no wiki quest accounts for, or None."""
        if s["kind"] not in QUEST_KINDS:
            return None
        free = [h for h in s["handins"] if not h["claimed_by"]]
        if s["handins"] and not free or (not s["handins"] and s["claimed_by"]):
            return None
        page = next(iter(self.wiki.npc_pages.get(norm(s["npc_name"]), [])), None)
        era = self.zone_era(s["folder"]) if s["folder"] in self.zones.zones else None
        # P99 covers everything up to Velious, so a reward its wiki has never heard of is most likely
        # from a later expansion, or custom.
        given = {i["id"] for h in free for i in h["gives"]["items"]}
        # (Newbie clothes are named with a trailing "*" and have no page either.)
        off_wiki = sorted(i for i in given if not self.item_name.get(i, "").endswith("*")
                          and norm(self.item_name.get(i, "")) not in self.wiki_items)
        out = {"id": "repo:" + s["path"].rsplit(".", 1)[0], "bucket": "REPO_ONLY",
               "title": "%s (%s)" % (s["npc_name"], s["folder"]), "script": s["path"], "kind": s["kind"],
               "match": {"reason": "script_partly_covered_by_wiki" if s["claimed_by"] else "no_wiki_quest_found"},
               "wiki_quests_for_other_handins": sorted(set(s["claimed_by"])),
               "wiki_npc_page": page, "wiki_npc_page_quests": self.wiki.npc(page)["quests"] if page else [],
               "cross_zone": "item_chain" if s.get("chain_links") else None,
               "era": era, "era_source": "zone" if era else None,
               "maybe_post_velious": bool(given) and len(off_wiki) == len(given),
               "rewards_not_on_wiki": [self.item(i) for i in off_wiki],
               "npcs": s["npcs"], "handins": [self.handin_json(h) for h in free],
               "audit": {"status": "pending", "notes": ""}}
        if s.get("chain_links"):
            out["chain_links"] = s["chain_links"]
        return out

    def item_chains(self):
        """Items one zone's script gives that another zone's script asks for."""
        gives, wants = collections.defaultdict(set), collections.defaultdict(set)
        for s in self.scripts:
            if s["kind"] in ("item_or_spell", "unreachable"):
                continue
            for h in s["handins"]:
                for i in h["gives"]["items"]:
                    if i["id"] not in {r["id"] for r in h["required_items"]}:
                        gives[i["id"]].add(s["path"])
                for i in h["required_items"]:
                    wants[i["id"]].add(s["path"])
            if not s["handins"]:
                for i in s["refs"].get("item_ids", []):
                    gives[i].add(s["path"])
        zone = lambda p: p.split("/")[0]
        out, by_path = [], collections.defaultdict(list)
        for i in sorted(set(gives) & set(wants)):
            pairs = [(a, b) for a in sorted(gives[i]) for b in sorted(wants[i]) if zone(a) != zone(b)]
            # An item that many zones hand out or collect (bone chips, notes) says nothing about a chain.
            if pairs and len({zone(a) for a in gives[i]}) <= 2 and len({zone(b) for b in wants[i]}) <= 2:
                out.append({"item": self.item(i), "given_by": sorted(gives[i]), "wanted_by": sorted(wants[i])})
                for a, b in pairs:
                    by_path[a].append({"item_id": i, "to": b})
                    by_path[b].append({"item_id": i, "from": a})
        for s in self.scripts:
            s["chain_links"] = sorted(by_path.get(s["path"], []), key=lambda d: (d["item_id"], d.get("to", ""), d.get("from", "")))
        return out

    def zone_list(self):
        z = {s["folder"] for s in self.scripts}
        for q in self.wiki_quests:
            z.update(q["start_zones"])
        return sorted(z - NOT_IN_CLIENT)

    def manifest(self, zone):
        here = [self.wiki_json(q) for q in self.wiki_quests if zone in q["start_zones"]]
        scripts = [s for s in self.scripts if s["folder"] == zone]
        repo = [r for r in map(self.repo_json, scripts) if r]
        visits = [{"id": "wiki:" + q["page"], "bucket": q["bucket"], "start_zones": q["start_zones"], "chain": q["chain"],
                   "scripts_here": sorted(m["script"]["path"] for m in q["matches"] if m["script"]["folder"] == zone),
                   "npc_interaction": zone in q["interaction_zones"]}
                  for q in self.wiki_quests if zone not in q["start_zones"]
                  and (zone in q["interaction_zones"] or zone in q["related_zones"]
                       or any(m["script"]["folder"] == zone for m in q["matches"]))]
        z = self.zones.zones.get(zone, {})
        count = collections.Counter(q["bucket"] for q in here + repo)
        return {
            "zone": zone, "long_name": z.get("long_name"), "zone_id": int(z["zoneidnumber"]) if z else None,
            "era": self.zone_era(zone) if z else None,
            "sources": self.sources(),
            "summary": {
                "MATCHED": count["MATCHED"], "WIKI_ONLY": count["WIKI_ONLY"], "REPO_ONLY": count["REPO_ONLY"],
                "cross_zone_quests_starting_here": sum(q["cross_zone"] == "npc_chain" for q in here),
                "quests_from_other_zones": len(visits),
                "scripts": len(scripts), "scripts_by_kind": dict(sorted(collections.Counter(s["kind"] for s in scripts).items())),
            },
            "quests": here + repo,
            "quests_from_other_zones": visits,
            "scripts": [{k: v for k, v in (
                ("path", s["path"]), ("lang", s["lang"]), ("kind", s["kind"]), ("npc_name", s["npc_name"]),
                ("npcs", s["npcs"]), ("events", s["events"]), ("proximity", s.get("proximity", False)
                 or any(e["event"] in script_index.PROXIMITY_EVENTS for e in s["events"])),
                ("handin_count", len(s["handins"])), ("triggers", s["triggers"]), ("refs", s["refs"]),
                ("api_calls", s["api_calls"]), ("flags", s["flags"]),
                ("wiki_quests", sorted(set(s.get("claimed_by", [])))))} for s in scripts],
        }

    def sources(self):
        return {"wiki": self.wiki_file, "wiki_uuid": self.wiki_id, "quests_commit": self.quests_commit,
                "db_snapshot": self.db_hash}

    def cross_zone(self):
        row = lambda q: {"id": "wiki:" + q["page"], "title": q["title"], "chain": q["chain"], "bucket": q["bucket"],
                         "era": q["era"], "start_zones": q["start_zones"], "npc_zones": q["interaction_zones"],
                         "other_zones": sorted(set(q["related_zones"]) | set(q["linked_zones"])),
                         "scripts": sorted(m["script"]["path"] for m in q["matches"]),
                         "npcs_not_in_database": q["missing_npcs"],
                         "audit": {"status": "pending", "notes": ""}}
        return {
            "sources": self.sources(),
            "quest_chains": [row(q) for q in self.wiki_quests if q["cross_zone"] == "npc_chain"],
            "items_from_other_zones": [{"id": "wiki:" + q["page"], "bucket": q["bucket"], "start_zones": q["start_zones"],
                                        "other_zones": sorted(set(q["related_zones"]) | set(q["linked_zones"]))}
                                       for q in self.wiki_quests if q["cross_zone"] == "gather_only"],
            "script_item_chains": self.chains,
            "no_start_zone": [{"id": "wiki:" + q["page"], "bucket": q["bucket"]} for q in self.wiki_quests if not q["start_zones"]],
        }


def keep_audit_fields(new, path, lists):
    """Copies "audit" entries that someone edited from the file being replaced."""
    if not os.path.exists(path):
        return
    with open(path) as f:
        old = json.load(f)
    seen = {q["id"]: q["audit"] for k in lists for q in old.get(k, []) if "audit" in q}
    for k in lists:
        for q in new[k]:
            q["audit"] = seen.pop(q["id"], q["audit"])
    lost = {i: a for i, a in seen.items() if a != {"status": "pending", "notes": ""}}
    if lost:
        new["orphaned_audit_entries"] = dict(old.get("orphaned_audit_entries", {}), **lost)
    elif old.get("orphaned_audit_entries"):
        new["orphaned_audit_entries"] = old["orphaned_audit_entries"]


def dump(obj, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        json.dump(obj, f, indent=1, ensure_ascii=False)
        f.write("\n")


def write_index(b, manifests):
    path, kept = os.path.join(AUDIT, "INDEX.md"), {}
    if os.path.exists(path):
        with open(path) as f:
            for line in f:
                c = [x.strip() for x in line.strip().strip("|").split("|")]
                if line.startswith("| [") and len(c) >= 10:
                    kept[re.match(r"\[(.+?)\]", c[0]).group(1)] = (c[-2], c[-1])
    s = b.sources()
    rows = ["# Quest audit index", "",
            "Generated by `tools/quest_audit/build_manifest.py`. Edit only the Status and Notes columns; a rebuild keeps them.",
            "", "Sources: wiki `%s`, quests `%s`, database snapshot `%s`." % (s["wiki"], s["quests_commit"], s["db_snapshot"]), "",
            "Status: `pending`, `in progress` or `done`. Quests that start in several zones count in each.", "",
            "| Zone | Name | Era | MATCHED | WIKI_ONLY | REPO_ONLY | Chains starting here | From other zones | Scripts | Status | Notes |",
            "|---|---|---|--:|--:|--:|--:|--:|--:|---|---|"]
    order = lambda m: (ERA_ORDER.index(m["era"]) if m["era"] else 9, m["zone"])
    for m in sorted(manifests, key=order):
        t = m["summary"]
        status, notes = kept.get(m["zone"], ("pending", ""))
        rows.append("| [%s](manifests/%s.json) | %s | %s | %d | %d | %d | %d | %d | %d | %s | %s |" % (
            m["zone"], m["zone"], m["long_name"] or "", m["era"] or "", t["MATCHED"], t["WIKI_ONLY"], t["REPO_ONLY"],
            t["cross_zone_quests_starting_here"], t["quests_from_other_zones"], t["scripts"], status, notes))
    with open(path, "w") as f:
        f.write("\n".join(rows) + "\n")


def print_summary(m):
    t = m["summary"]
    print("\n%s (%s), %s" % (m["zone"], m["long_name"], m["era"]))
    print("  MATCHED %(MATCHED)d   WIKI_ONLY %(WIKI_ONLY)d   REPO_ONLY %(REPO_ONLY)d   |  chains starting here "
          "%(cross_zone_quests_starting_here)d   quests from other zones %(quests_from_other_zones)d" % t)
    print("  scripts %d: %s" % (t["scripts"], ", ".join("%s %d" % kv for kv in t["scripts_by_kind"].items())))
    for bucket in ("MATCHED", "WIKI_ONLY", "REPO_ONLY"):
        print("\n  " + bucket)
        for q in m["quests"]:
            if q["bucket"] != bucket:
                continue
            if bucket == "REPO_ONLY":
                print("    %-34s %-30s %d hand-in(s)  %-10s %s" % (
                    q["script"], q["match"]["reason"], len(q["handins"]), q["cross_zone"] or "-",
                    "rewards unknown to the wiki" if q["maybe_post_velious"] else ""))
            else:
                how = q["match"]["confidence"] or q["match"]["reason"]
                where = ", ".join(s["path"] for s in q["scripts"]) or ", ".join(
                    "%s" % n["name"] for n in q["npcs"] if "giver" in n["roles"])
                print("    %-42s %-11s %-13s %-28s %s%s" % (
                    q["title"][:42], q["era"], q["cross_zone"] or "-", how, where, "".join(
                        "\n%sno hand-in uses: %s" % (" " * 10, ", ".join(q["items_in_no_matched_handin"]))
                        if q["items_in_no_matched_handin"] else "")))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--zone", action="append", help="zone short name (repeatable)")
    g.add_argument("--all", action="store_true")
    ap.add_argument("--write", action="store_true", help="write to audit/ (needs --all)")
    ap.add_argument("--preview", action="store_true", help="save the manifests under tools/quest_audit/.cache/preview")
    ap.add_argument("--refresh-db", action="store_true", help="read the database again")
    a = ap.parse_args()
    if a.write and not a.all:
        ap.error("--write needs --all, so the index and cross-zone file always cover every zone")
    b = Builder(a.refresh_db)
    b.chains = b.item_chains()
    known = b.zone_list()
    for z in a.zone or []:
        if z not in known:
            ap.error("no scripts and no wiki quests for zone %r" % z)
    manifests = [b.manifest(z) for z in (known if a.all else a.zone)]
    if a.write:
        for m in manifests:
            path = os.path.join(AUDIT, "manifests", m["zone"] + ".json")
            keep_audit_fields(m, path, ["quests"])
            dump(m, path)
        cz, path = b.cross_zone(), os.path.join(AUDIT, "cross_zone_quests.json")
        keep_audit_fields(cz, path, ["quest_chains"])
        dump(cz, path)
        write_index(b, manifests)
        print("wrote %d manifests, cross_zone_quests.json and INDEX.md to %s" % (len(manifests), AUDIT))
    elif a.all:
        total = collections.Counter()
        for m in manifests:
            total.update({k: v for k, v in m["summary"].items() if isinstance(v, int)})
        print(json.dumps(total, indent=1))
    else:
        for m in manifests:
            print_summary(m)
    if a.preview:
        for m in manifests:
            path = os.path.join(CACHE, "preview", m["zone"] + ".json")
            dump(m, path)
            print("preview: " + os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
