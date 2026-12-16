"""Reads quest, NPC, item and zone pages straight from the offline Project 1999 wiki (a ZIM file).

The dump is neither MediaWiki XML nor wikitext: it is a crawl of the rendered HTML pages. Needs only
the Python standard library and the zstd command.
"""
import collections
import html
import json
import os
import pickle
import re
import struct
import subprocess

from common import norm

HOST = "p99.funcamp.net/"
SKIP = ("index.php", "Magelo_", "File:", "Talk:", "User", "Template", "MediaWiki", "auctiontracker")
PARSER_VERSION = 1

# Lists of links to other quests. The quests themselves have their own pages.
INDEX_PAGES = {
    "All_Positive_Faction_Quests", "Faction_Quests", "Popular_Quests_by_Level", "Class_Race_Quest_List",
    "Class_Epic_Quest_List", "Guild_Summons", "Velious_Class_Armor", "Velious_Class_Armor_Comparisons",
    "Bone_Chips_Quests", "Bread_Shipment_Quests", "Muffin_Quests", "Orc_Belt_Quests",
    "Dozekar_Tear_Quests", "Equipment_Quick_Links", "Monk_Quests",
}

# Wiki era tag -> release bucket. Dates are the wiki's own ("added Sept 2000").
ERA_BUCKET = {
    "Classic": "Classic", "May 1999": "Classic", "Fear": "Classic", "Plane of Fear": "Classic",
    "Temple": "Classic", "Hate": "Classic", "Sky": "Classic", "Paineel": "Classic", "Mar 2000": "Classic",
    "March 2000": "Classic", "Kunark": "Kunark", "Hole": "Kunark", "Jul 2000": "Kunark",
    "Epic": "Kunark", "Epic Quests": "Kunark", "Nov 2000": "Kunark", "November 2000": "Kunark",
    "Velious": "Velious", "Warrens": "Velious", "May 2001": "Velious", "Stonebrunt": "Velious",
    "Jul 2001": "Velious",
    # "added late 2001": after the 21 Aug 2001 client this server targets.
    "Chardok Revamp": "Post-Velious",
}
ERA_ORDER = ["Classic", "Kunark", "Velious", "Post-Velious"]


class Zim:
    """Minimal reader for the parts of the ZIM format this archive uses."""

    def __init__(self, path):
        self.f = open(path, "rb")
        h = struct.unpack("<IHH16sIIQQQQIIQ", self.f.read(80))
        if h[0] != 72173914:
            raise RuntimeError(path + " is not a ZIM file")
        self.uuid, self.count, self.nclusters = h[3].hex(), h[4], h[5]
        url_pos, _, cluster_pos, mime_pos = h[6:10]
        self.checksum_pos = h[12]
        self.f.seek(mime_pos)
        blob = self.f.read(8192)
        self.mimes = [m.decode() for m in blob[:blob.index(b"\0\0")].split(b"\0")]
        self.f.seek(url_pos)
        self.urls = struct.unpack("<%dQ" % self.count, self.f.read(8 * self.count))
        self.f.seek(cluster_pos)
        self.clusters = struct.unpack("<%dQ" % self.nclusters, self.f.read(8 * self.nclusters))
        ends = sorted(set(self.clusters) | {self.checksum_pos})
        self.end_of = dict(zip(ends, ends[1:]))
        self.cached = (None, None, None)

    def entry(self, i):
        self.f.seek(self.urls[i])
        b = self.f.read(2048)
        mime, _, ns, _ = struct.unpack("<HBcI", b[:8])
        if mime == 0xFFFF:
            target, rest = struct.unpack("<I", b[8:12])[0], b[12:]
            return None, ns, rest.split(b"\0")[0].decode("utf8", "replace"), target, None, None
        cluster, blob = struct.unpack("<II", b[8:16])
        return self.mimes[mime], ns, b[16:].split(b"\0")[0].decode("utf8", "replace"), None, cluster, blob

    def blob(self, cluster, n):
        if self.cached[0] != cluster:
            start = self.clusters[cluster]
            self.f.seek(start)
            raw = self.f.read(self.end_of[start] - start)
            kind, width = raw[0] & 15, 8 if raw[0] & 16 else 4
            if kind == 5:
                # The bytes up to the next cluster can include directory entries: zstd then warns
                # about trailing data but has already written the whole cluster.
                data = subprocess.run(["zstd", "-dcq"], input=raw[1:], capture_output=True).stdout
            elif kind in (0, 1):
                data = raw[1:]
            else:
                raise RuntimeError("unsupported ZIM compression %d" % kind)
            self.cached = (cluster, data, width)
        _, data, w = self.cached
        a, b = (int.from_bytes(data[(n + k) * w:(n + k + 1) * w], "little") for k in (0, 1))
        if not 0 < a <= b <= len(data):
            raise RuntimeError("corrupt ZIM cluster %d" % cluster)
        return data[a:b]


def js_value(text):
    """Value of a JavaScript literal as MediaWiki writes it (\\x27 for an apostrophe)."""
    return json.loads(re.sub(r"\\x([0-9a-fA-F]{2})", r"\\u00\1", text).replace("\\'", "'"))


def load_pages(zim_path, cache_dir):
    """{canonical page name: {cats, rev, body}}, {alias: canonical name}, dump id."""
    z = Zim(zim_path)
    cache = os.path.join(cache_dir, "wiki_%s_v%d.pickle" % (z.uuid[:12], PARSER_VERSION))
    if os.path.exists(cache):
        with open(cache, "rb") as f:
            return pickle.load(f) + (z.uuid,)
    todo = []
    for i in range(z.count):
        mime, ns, url, target, cluster, blob = z.entry(i)
        if ns != b"C" or mime != "text/html" or not url.startswith(HOST):
            continue
        if not url[len(HOST):].startswith(SKIP):
            todo.append((cluster, blob, url[len(HOST):]))
    pages, alias = {}, {}
    for cluster, blob, url in sorted(todo):
        h = z.blob(cluster, blob).decode("utf8", "replace")
        m = re.search(r'"wgPageName":("(?:[^"\\]|\\.)*")', h)
        if not m:
            continue
        name = js_value(m.group(1))
        alias[re.sub(r"\.html$", "", url)] = name
        if name in pages:
            continue
        cats = re.search(r'"wgCategories":(\[(?:"(?:[^"\\]|\\.)*",?)*\])', h)
        rev = re.search(r'"wgCurRevisionId":(\d+)', h)
        a = h.find('id="mw-content-text"')
        ends = [e for e in (h.find("<!-- \nNewPP", a), h.find('id="catlinks"', a)) if e > 0]
        pages[name] = {"cats": js_value(cats.group(1)) if cats else [], "rev": int(rev.group(1)) if rev else 0,
                       "body": h[a:min(ends)] if ends and a > 0 else ""}
    os.makedirs(cache_dir, exist_ok=True)
    with open(cache, "wb") as f:
        pickle.dump((pages, alias), f)
    return pages, alias, z.uuid


LINK = re.compile("\x01([^\x02\x03]*)\x02([^\x01\x03]*)\x03")


def plain(text):
    return re.sub(r"[ \t]+", " ", LINK.sub(lambda m: m.group(2), text)).strip()


def to_text(h):
    """HTML to lines of text. Links become \\x01page\\x02text\\x03, headings become '\\x04title'."""
    h = re.sub(r'<span class="hb".*?class="itembotbg"></div>\s*</span>', "", h, flags=re.S)  # item popups
    h = re.sub(r'<table id="toc".*?</table>', "", h, flags=re.S)
    h = re.sub(r"<!--.*?-->|<(script|style).*?</\1>", "", h, flags=re.S)

    def link(m):
        title = re.search(r'title="([^"]*)"', m.group(1))
        inner = re.sub(r"<[^>]*>", "", m.group(2))
        return "\x01%s\x02%s\x03" % (title.group(1).replace(" ", "_"), inner) if title and inner.strip() else inner

    h = re.sub(r"<a ([^>]*)>(.*?)</a>", link, h, flags=re.S)
    h = re.sub(r"<h[2-5][^>]*>(.*?)</h[2-5]>",
               lambda m: "\n\x04" + re.sub(r"<[^>]*>|\s+", " ", m.group(1)).strip() + "\n", h, flags=re.S)
    h = re.sub(r"\n(?!\x04)", " ", h)
    h = re.sub(r'<div class="checkbox-list">', "\n\x05\n", h)
    h = re.sub(r"<(?:/?(?:p|li|dd|dt|dl|ul|ol|tr|div|table)|br)\b[^>]*>", "\n", h)
    h = html.unescape(re.sub(r"<[^>]*>", "", h)).replace("\xa0", " ")
    return re.sub(r"[ \t]*\n\s*", "\n", h)


def eras_of(page):
    tags = [c[:-4] for c in page["cats"] if c.endswith(" Era") and c != "Unknown Era"]
    tags += [t for t in re.findall(r"\(added ([A-Z][a-z]{2} \d{4})\s*\)", re.sub(r"<[^>]*>", "", page["body"][:1500]))]
    tags = sorted(set(tags))
    buckets = [ERA_BUCKET[t] for t in tags if t in ERA_BUCKET]
    return tags, max(buckets, key=ERA_ORDER.index) if buckets else None


GIVE = re.compile(r"\b(give|giving|hand|handing|turn(?:ing|ed)?|return|bring|deliver|combine|place|trade|"
                  r"exchange|need|require[sd]?|collect|gather|obtain)\b", re.I)
GET = re.compile(r"\b(you (?:will )?(?:receive|get|are given|have been given|obtain)|reward(?:ed|s)?\b|"
                 r"gives? you|hands? you|in return|receive[sd]?)\b", re.I)
QTY = re.compile(r"(?:\b(\d{1,3})\s*(?:x|\(\w+\))?|\b(two|three|four|five|six|eight|ten))\s*$", re.I)
WORDS = {"two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "eight": 8, "ten": 10}
SPEAKER = re.compile(r"^([A-Z#a-z][\w`'\- ]{1,40}?) (?:says|shouts|whispers|tells you|say to you)\b[^'\"]{0,40}['\"](.*)", re.S)
HAIL = re.compile(r"[Hh]ail,? ([A-Z][\w`'\- ]{2,40}?)['\".!]")
# "Your faction standing with X got better. (+5)" and the many hand-typed variations of it.
FACTION = re.compile(r"^(?:You[r]? )?[Ff]action(?: standings?)?(?: with)? (.+?) (?:has |have )?"
                     r"(?:got(?:ten)?|been adjusted by|could not possibly get any|become)\s*"
                     r"(better|worse)?[^\w+-]*([+-]?\d+)?")
FACTION_SHORT = re.compile(r"^(.{3,50}?)\s*\(?([+-]\s?\d+)\)?\.?$")


class Wiki:
    def __init__(self, pages, alias, zone_map):
        self.pages, self.alias, self.zones = pages, alias, zone_map
        self.kind = {}
        for n, p in pages.items():
            if ":" in n and n.split(":")[0] in ("Category", "Category_talk"):
                continue
            c = p["cats"]
            self.kind[n] = ("item" if "Items" in c else "npc" if "NPCs" in c else "zone" if "Zones" in c
                            else "faction" if "Factions" in c else "quest" if "Quests" in c else "other")
        self.npc_pages = collections.defaultdict(list)
        for n, k in self.kind.items():
            if k == "npc":
                self.npc_pages[norm(re.sub(r"_\(.*\)$", "", n))].append(n)
        self._npc = {}
        self.quest_titles = {norm(n) for n, k in self.kind.items() if k == "quest"} - set(self.npc_pages)

    def resolve(self, title):
        return self.alias.get(title, title if title in self.pages else None)

    def links(self, text, kind):
        """Pages of one kind linked in the text: [(canonical page, shown text, position)]."""
        out = []
        for m in LINK.finditer(text):
            page = self.resolve(m.group(1))
            if page and self.kind.get(page) == kind:
                out.append((page, m.group(2).strip(), m.start()))
        return out

    def npc(self, page):
        """Zones and related quests listed on an NPC's own page."""
        if page not in self._npc:
            t = to_text(self.pages[page]["body"])
            m = re.search(r"^Zone: ?(.*)$", t, re.M)
            rel = re.search(r"^\x04 ?Related Quests ?\n(.*?)(?=^\x04|\Z)", t, re.M | re.S)
            self._npc[page] = {
                "zones": self.zones.resolve(plain(m.group(1)))[0] if m else [],
                "quests": sorted({q for q, _, _ in self.links(rel.group(1), "quest")}) if rel else []}
        return self._npc[page]

    def quest_pages(self):
        for n in sorted(self.kind):
            p = self.pages[n]
            if n in INDEX_PAGES or self.kind[n] in ("item", "zone") or (
                    self.kind[n] == "npc" and 'class="mobStatsBox"' in p["body"]):
                continue
            if "Quests" in p["cats"] or 'class="questTopTable"' in p["body"]:
                yield n

    def quest(self, name):
        p = self.pages[name]
        text = to_text(p["body"])
        fields = {}
        for tbl in re.findall(r'<table class="questTopTable">(.*?)</table>', p["body"], re.S):
            for label, value in re.findall(r"<th[^>]*>(.*?)</th>\s*<td[^>]*>(.*?)</td>", tbl, re.S):
                label = re.sub(r"\s+", " ", re.sub(r"<[^>]*>", "", label)).strip(" :\n")
                fields.setdefault(label, []).append(to_text(value).strip())
        get = lambda *ks: "\n".join(v for k in ks for v in fields.get(k, []) if plain(v) not in ("", "?", "??"))

        start, bad1 = self.zones.resolve(plain(get("Start Zone")))
        related, bad2 = self.zones.resolve(plain(get("Related Zones")))
        source = "start_zone_field"
        if not start:  # fall back on the page's zone categories
            for c in p["cats"]:
                start += [z for z in self.zones.by_key.get(re.sub(r"[^a-z0-9]", "", re.sub("^the ", "", c.lower())), [])
                          if z not in start]
            source = "page_category" if start else None

        items, npcs, lines, factions = {}, {}, collections.defaultdict(list), []
        kill_zones = []
        section, in_list = "", False

        titles = self.quest_titles
        def npc(n, role):
            n = re.sub(r"\s+(?:\w+s\b.*\band|and\b.*)$", "", re.sub(r"\s+", " ", n).strip())  # "Mooto and he"
            if norm(n) and norm(n) not in titles:
                npcs.setdefault(norm(n), {"name": n, "roles": set()})["roles"].add(role)

        for role, label in (("giver", ("Quest Giver", "Quest  Giver")), ("related", ("Related NPCs",))):
            value = get(*label)
            linked = self.links(value, "npc")
            for page, shown, _ in linked:
                npc(re.sub(r"_\(.*\)$", "", page).replace("_", " "), role)
            rest = LINK.sub(",", value) if linked else plain(value)
            for part in re.split(r",|\n|/|\band\b|\bor\b|\(.*?\)", rest):
                part = part.strip(" .")
                if re.match(r"^[A-Z][\w`'-]+( [\w`'-]+){0,4}$", part) and part.lower() not in ("none", "various", "unknown", "any"):
                    npc(part, role)

        body = text
        for tbl in re.findall(r'<table class="questTopTable">.*?</table>', p["body"], re.S):
            body = body.replace(to_text(tbl).strip(), "", 1)
        for line in body.split("\n"):
            if line.startswith("\x04"):
                section, in_list = plain(line[1:]).lower(), False
                continue
            if line == "\x05":
                in_list = True
                continue
            shown = plain(line)
            m = FACTION.match(shown)
            if m:
                amount = int(m.group(3)) if m.group(3) else None
                worse = m.group(2) == "worse" or (amount or 0) < 0 or "get any worse" in shown
                factions.append((m.group(1).strip(), "worse" if worse else "better", amount and abs(amount)))
                continue
            m = FACTION_SHORT.match(shown)
            if m and self.links(line, "faction"):
                v = int(m.group(2).replace(" ", ""))
                factions.append((m.group(1).strip(), "worse" if v < 0 else "better", abs(v)))
                continue
            m = SPEAKER.match(shown)
            if m and m.group(1).lower() not in ("you", "he", "she", "it", "they", "npc"):
                npc(m.group(1), "speaker")
                lines[norm(m.group(1))].append(m.group(2))
            for h in HAIL.findall(shown):
                npc(h, "speaker")
            if "quest" in section and ("related" in section or "see also" in section) or section == "see also":
                continue
            for page, _, _ in self.links(line, "npc"):
                npc(re.sub(r"_\(.*\)$", "", page).replace("_", " "), "mentioned")
            for page, txt, pos in self.links(line, "zone"):
                kill_zones += [z for z in self.zones.resolve(txt)[0] if z not in kill_zones]
            for page, txt, pos in self.links(line, "item"):
                before = plain(line[:pos])
                q = QTY.search(before)
                qty = (int(q.group(1)) if q.group(1) else WORDS[q.group(2).lower()]) if q else None
                if section.startswith("reward"):
                    role = "reward"
                elif in_list:
                    role = "required"
                elif m:  # spoken by an NPC
                    role = "mentioned"
                else:  # nearest verb before the link decides
                    give = [g.start() for g in GIVE.finditer(before)]
                    got = [g.start() for g in GET.finditer(before)]
                    role = ("mentioned" if not give and not got else
                            "reward" if max(got or [-1]) > max(give or [-1]) else "required")
                it = items.setdefault(page, {"name": page.replace("_", " "), "roles": set(), "qty": None})
                it["roles"].add(role)
                if role == "required" and qty and not it["qty"]:
                    it["qty"] = qty
        for n in list(npcs):  # NPC pages that list this quest
            for page in self.npc_pages.get(n, []):
                if name in self.npc(page)["quests"]:
                    npcs[n]["roles"].add("npc_page_lists_quest")

        level = plain(get("Minimum Level"))
        lv = re.search(r"\d+", level)
        tags, era = eras_of(p)
        uniq = []
        for name_, change, amount in factions:
            m = re.match(r"^(.*?)\s*(?:\(Faction\))?\s*\(?([+-]?\d+)\+?\)?$", name_)  # "Merchants of Halas (+10)"
            if m and not re.search(r"Guild \d+$", name_):
                name_, amount = m.group(1), amount or abs(int(m.group(2)))
            f = (re.sub(r"\s*\(Faction\)$", "", name_), change, amount)
            if f not in uniq:
                uniq.append(f)
        return {
            "page": name, "title": name.replace("_", " "), "rev": p["rev"],
            "start_zones": start, "start_zone_source": source,
            "related_zones": [z for z in related if z not in start],
            "linked_zones": [z for z in kill_zones if z not in start and z not in related],
            "unmapped_zone_text": bad1 + bad2,
            "text": " ".join(re.findall(r"[a-z0-9]+", re.sub(r"[`']", "", plain(text).lower()))),
            "npcs": npcs, "lines": dict(lines), "items": items, "factions": uniq,
            "required_faction": re.sub(r"\[\d+\]", "", plain(get(
                "Required Faction", "Minimum Faction", "Faction", "Faction Needed", "Primary Faction",
                "Faction required to start quest", "Faction Required to start quest"))).strip() or None,
            "min_level": int(lv.group(0)) if lv else None, "min_level_text": level or None,
            "classes": plain(get("Classes")) or None,
            "era_tags": tags, "era": era,
            "flags": sorted({"Unimplemented Quests": "p99_unimplemented", "Non-P99 Content": "non_p99_content",
                             "Legacy Items": "legacy_item"}[c] for c in p["cats"]
                            if c in ("Unimplemented Quests", "Non-P99 Content", "Legacy Items")),
        }
