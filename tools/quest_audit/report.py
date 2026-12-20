#!/usr/bin/env python3
"""Checks audit results and turns them into reports, INDEX.md and the dashboard.

    report.py check <zone>.<part>       validate one result file (auditors run this)
    report.py render                    write audit/reports/*.md, INDEX.md and dashboard.html from all valid results
    report.py status                    progress in the terminal: what is done, what is missing or invalid
    report.py fixed <finding id>... [note]    mark findings as fixed (kept in audit/fixes_done.json), then render
    report.py fixed "<quest>" [note]          the same for every blocking and degrading finding of a quest
    report.py unfixed <finding id>... | "<quest>"   take that back
    report.py kept <finding id>... [note]     reviewed and kept as it is on purpose; the note says why
    report.py unkept <finding id>...          take that back

A quest is named by its title or id, or by a part of them that fits one quest only. Fixed findings change the
status that the reports show: with every blocking finding fixed a quest is PARTIAL, and with every degrading one
fixed too it is COMPLETE. The result files keep the audited status. Kept findings are no longer open, but they
don't count as fixed, so they don't change the status. A finding is either fixed or kept; both marks are stored
in audit/fixes_done.json, a kept one with "kept": true.
"""
import collections
import glob
import hashlib
import html
import json
import os
import re
import sqlite3
import sys
import time
import urllib.parse

import snapshot
from build_manifest import AUDIT, CACHE, ROOT
from wiki_source import ERA_ORDER

RESULTS, REPORTS = os.path.join(AUDIT, "results"), os.path.join(AUDIT, "reports")
FIXED = os.path.join(AUDIT, "fixes_done.json")
STATUSES = ["COMPLETE", "PARTIAL", "BROKEN", "MISSING", "WIKI_ONLY_UNVERIFIED", "REPO_ONLY_EXTRA"]
CATEGORIES = ["Script", "NPC/Spawn", "Grid", "Items/Obtainability", "Faction", "Server C++ / Client", "Wiki Discrepancy"]
SEVERITIES = ["blocks", "degrades", "cosmetic"]
# A sentence in a fix that leaves something to a human. Found by its wording, so it can miss one or flag one too many.
OPEN_QUESTION = re.compile(r"\b(?:is|are|as|only) (?:an? )?placeholders?|placeholder (?:value|rate|amount|number)|unknown|choose|decide|not known|gives? no |gives none|made-up|made up|invent|someone must|"
                           r"confirm|has to be chosen|is a choice|check\b[^.]*\bin (the )?game|read in (the )?game", re.I)
TAG = re.compile(r"^(WIKI_GAP|ERA_MISMATCH|SCRIPT_ONLY_DIFF|CUSTOM|EPIC|CROSS_ZONE:[a-z0-9]+)$")
KEYS = {  # primary keys for cites, where it isn't "id"
    "spawnentry": ("spawngroupID", "npcID"), "lootdrop_entries": ("lootdrop_id", "item_id"),
    "loottable_entries": ("loottable_id", "lootdrop_id"), "merchantlist": ("merchantid", "slot"),
    "grid": ("zoneid", "id"), "grid_entries": ("zoneid", "gridid", "number"), "spawn_conditions": ("zone", "id"),
    "spawn_condition_values": ("zone", "id"), "npc_faction_entries": ("npc_faction_id", "faction_id"),
    "rule_values": ("rule_name",), "zone": ("zoneidnumber",), "spawn2_disabled": ("spawn2_id",),
    "trilogy_item_models": ("item_id",), "content_flags": ("id",), "start_zones": ("zone_id",),
    "task_activities": ("taskid", "activityid"),
}


def read(path):
    with open(path, encoding="utf8") as f:
        return json.load(f)


def plan():
    """The zone parts. Without the local cache (a fresh clone), the parts are the result files that exist."""
    path = os.path.join(CACHE, "dossiers", "plan.json")
    if os.path.exists(path):
        return read(path)
    out = []
    for f in sorted(glob.glob(os.path.join(RESULTS, "*.json"))):
        r = read(f)
        out.append({"zone": r["zone"], "part": r["part"], "quests": [q["id"] for q in r["quests"]]})
    return out


# ---- checks ----

class Checker:
    """strict also looks up every cite and tries every SQL fix, which only makes sense before anything is repaired:
    afterwards scripts are shorter or gone, and the rows have changed."""

    def __init__(self, strict=True):
        self.strict = strict
        if not strict:
            return
        self.con = snapshot.connect()
        self.tables = {r[0] for r in self.con.execute("SELECT name FROM sqlite_master WHERE type = 'table'")}
        self.empty = sqlite3.connect(":memory:")
        for r in self.con.execute("SELECT sql FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'").fetchall():
            self.empty.execute(r[0])
        for con in (self.con, self.empty):
            con.create_function("last_insert_id", 0, lambda: 0)
            con.create_function("concat", -1, lambda *a: "".join(map(str, a)))
            con.create_function("greatest", -1, max)
            con.create_function("least", -1, min)
            con.create_function("now", 0, lambda: "")
            con.create_function("if", 3, lambda a, b, c: b if a else c)
        self.length = {}
        self._wiki = None

    def wiki_page(self, page):
        if self._wiki is None:
            import evidence
            self._wiki = evidence.load().b.wiki
        return self._wiki.resolve(page.replace(" ", "_"))

    def cite(self, c):
        m = re.match(r"^wiki:(.+)$", c)
        if m:
            return None if self.wiki_page(m.group(1)) else "no wiki page %r" % m.group(1)
        m = re.match(r"^([a-z_0-9]+):([^\s:]+)( absent)?$", c)
        if m and m.group(1) in self.tables:
            t, vals = m.group(1), m.group(2).split("/")
            keys = KEYS.get(t, ("id",))
            if t == "rule_values":
                vals = [m.group(2)]
            if len(vals) > len(keys):
                return "%s: %s has the key %s" % (c, t, "/".join(keys))
            where = " AND ".join('"%s" = ?' % k for k in keys[:len(vals)])
            vals = [int(v) if re.match(r"^-?\d+$", v) else v for v in vals]
            found = self.con.execute('SELECT 1 FROM "%s" WHERE %s LIMIT 1' % (t, where), vals).fetchone()
            if bool(found) == bool(m.group(3)):
                return "%s: the row %s" % (c, "exists" if found else "doesn't exist (if that is the point, write '%s absent')" % c)
            return None
        m = re.match(r"^(.+):(\d+)(?:-(\d+))?$", c)
        if m:
            path = m.group(1) if m.group(1).startswith("/") else os.path.join(ROOT, m.group(1))
            if path not in self.length:
                if not os.path.isfile(path):
                    return "%s: no such file (paths start at the repository root)" % c
                with open(path, "rb") as f:
                    self.length[path] = len(f.read().replace(b"\r\n", b"\n").split(b"\n"))
            if int(m.group(3) or m.group(2)) > self.length[path]:
                return "%s: the file has %d lines" % (c, self.length[path])
            return None
        return "%r is not path:line, table:id or wiki:Page" % c

    def sql(self, text):
        """Problems in MariaDB statements: each must fit the schema, and UPDATE/DELETE must match rows."""
        bad = []
        t = re.sub(r"(?m)^\s*(--|#).*$", "", text).replace("\\'", "''")
        t = re.sub(r"\s--\s[^\n]*", "", t)
        for st in re.findall(r"(?:[^;'\"]|'(?:[^']|'')*'|\"[^\"]*\")+", t):
            st = st.strip()
            if not st or re.match(r"(?i)(start transaction|begin|commit|set\s+@?\w+\s*:?=)", st):
                if re.match(r"(?i)set\s+@", st):
                    st = "SELECT " + re.split(r":?=", st, 1)[1]
                else:
                    continue
            variable = "@" in st or re.search(r"(?i)last_insert_id", st)
            s = re.sub(r"@\w+\s*:=\s*", "", st)
            s = re.sub(r"@\w+", "0", s)
            s = re.sub(r"(?i)\binsert\s+ignore\b", "INSERT OR IGNORE", s)
            s = re.sub(r"(?i)\son\s+duplicate\s+key\s+update\b.*$", "", s, flags=re.S)
            if re.match(r"(?i)(update|delete)\b", s):
                s = re.sub(r"(?i)\s+limit\s+\d+\s*$", "", s)
            if not re.match(r"(?i)(select|insert|update|delete|replace)\b", s):
                bad.append("not a SELECT/INSERT/UPDATE/DELETE statement: " + st[:80])
                continue
            try:
                self.empty.execute("EXPLAIN " + s)
            except sqlite3.Error as e:
                bad.append("%s in: %s" % (e, st[:160]))
                continue
            m = re.match(r"(?is)(?:update\s+[`\"]?(\w+)[`\"]?(?:\s+(?:as\s+)?\w+)?\s+set\s.*?|delete\s+from\s+[`\"]?(\w+)[`\"]?)(\s+where\s.*)?$", s)
            if m and not variable:
                where = m.group(3)
                if not where:
                    bad.append("no WHERE: " + st[:100])
                    continue
                try:
                    n = self.con.execute('SELECT COUNT(*) FROM "%s" %s' % (m.group(1) or m.group(2), where)).fetchone()[0]
                    if not n:
                        bad.append("matches no rows in the snapshot: " + st[:160])
                except sqlite3.Error:
                    pass  # a subquery the simple split can't cut out
        return bad

    def issue(self, where, i):
        bad = []
        if i.get("category") not in CATEGORIES:
            bad.append("%s: category %r, use one of %s" % (where, i.get("category"), CATEGORIES))
        if i.get("severity") not in SEVERITIES:
            bad.append("%s: severity %r, use one of %s" % (where, i.get("severity"), SEVERITIES))
        if len(str(i.get("text", ""))) < 10:
            bad.append("%s: issue without text" % where)
        if not i.get("cites"):
            bad.append("%s: issue without cites: %s" % (where, str(i.get("text"))[:60]))
        for c in (i.get("cites") or []) if self.strict else []:
            p = self.cite(str(c).strip())
            if p:
                bad.append("%s: cite %s" % (where, p))
        return bad

    def result(self, name):
        path = os.path.join(RESULTS, name + ".json")
        want = next((p for p in plan() if "%s.%d" % (p["zone"], p["part"]) == name), None)
        if not want:
            return ["%s is not a part in plan.json" % name]
        if not os.path.exists(path):
            return ["audit/results/%s.json does not exist" % name]
        try:
            r = read(path)
        except ValueError as e:
            return ["not valid JSON: %s" % e]
        bad, qs = [], r.get("quests") or []
        if r.get("zone") != want["zone"] or r.get("part") != want["part"]:
            bad.append("zone/part must be %s/%d" % (want["zone"], want["part"]))
        ids = collections.Counter(q.get("id") for q in qs)
        bad += ["quest not in the result: %s" % i for i in want["quests"] if i not in ids]
        bad += ["quest not in this part: %s" % i for i in ids if i not in want["quests"]]
        bad += ["quest twice: %s" % i for i, n in ids.items() if n > 1]
        for q in qs:
            w, st = q.get("id"), q.get("status")
            sev = {i.get("severity") for i in q.get("issues") or []}
            if st not in STATUSES:
                bad.append("%s: status %r" % (w, st))
            if q.get("confidence") not in ("HIGH", "MED", "LOW"):
                bad.append("%s: confidence must be HIGH, MED or LOW" % w)
            bad += ["%s: tag %r" % (w, t) for t in q.get("tags") or [] if not TAG.match(t)]
            if not q.get("summary"):
                bad.append("%s: no summary" % w)
            if not q.get("verified") and st not in ("MISSING", "WIKI_ONLY_UNVERIFIED"):
                bad.append("%s: verified is empty" % w)
            if st in ("BROKEN", "MISSING") and "blocks" not in sev:
                bad.append("%s: %s needs a 'blocks' issue" % (w, st))
            if st == "PARTIAL" and ("degrades" not in sev or "blocks" in sev):
                bad.append("%s: PARTIAL needs a 'degrades' issue and no 'blocks' one" % w)
            if st in ("COMPLETE", "REPO_ONLY_EXTRA") and sev & {"blocks", "degrades"}:
                bad.append("%s: %s can only have cosmetic issues" % (w, st))
            if str(w).startswith("repo:") and st in ("MISSING", "WIKI_ONLY_UNVERIFIED"):
                bad.append("%s: a repo quest can't be %s" % (w, st))
            if str(w).startswith("wiki:") and st == "REPO_ONLY_EXTRA":
                bad.append("%s: a wiki quest can't be REPO_ONLY_EXTRA" % w)
            if st in ("PARTIAL", "BROKEN", "MISSING") and not q.get("fixes"):
                bad.append("%s: %s needs fixes" % (w, st))
            for i in q.get("issues") or []:
                bad += self.issue(w, i)
            for f in q.get("fixes") or []:
                bad += self.fix(w, f)
        for i in r.get("zone_issues") or []:
            bad += self.issue("zone_issues", i)
        return bad

    def fix(self, w, f):
        bad = []
        if not f.get("text"):
            bad.append("%s: fix without text" % w)
        if not self.strict:
            return bad
        if f.get("file") and not f.get("new") and not os.path.exists(os.path.join(ROOT, f["file"])):
            bad.append("%s: fix file %s doesn't exist (a new file needs \"new\": true)" % (w, f["file"]))
        if f.get("sql"):
            bad += ["%s: fix SQL %s" % (w, p) for p in self.sql(f["sql"])]
        return bad


# ---- rendering ----

def finding_id(zone, owner, i):
    return "%s-%s" % (zone, hashlib.sha1(("%s|%s|%s" % (owner, i["category"], i["text"])).encode()).hexdigest()[:6])


def marks_of(mark):
    """A stored mark as the finding's {"fixed", "kept"} fields."""
    kept = bool(mark and mark.get("kept"))
    return {"fixed": None if kept else mark, "kept": mark if kept else None}


def status_now(q):
    """The audited status, moved on by the findings that are fixed."""
    if q["status"] not in ("PARTIAL", "BROKEN", "MISSING"):
        return q["status"]
    left = {i["severity"] for i in q.get("issues") or [] if not i["fixed"]}
    if "blocks" in left:
        return q["status"]
    return "PARTIAL" if "degrades" in left else "COMPLETE"


def open_questions(q):
    out = []
    for f in q.get("fixes") or []:
        out += [x.strip() for x in re.split(r"(?<=[.!?])\s+(?=[A-Z])", f["text"]) if OPEN_QUESTION.search(x)]
    return list(dict.fromkeys(out))


def collect():
    """({zone: {"manifest", "quests", "zone_issues", "parts", "done"}}, [problems])"""
    check, zones, problems = Checker(strict=False), {}, []
    for f in sorted(glob.glob(os.path.join(AUDIT, "manifests", "*.json"))):
        m = read(f)
        zones[m["zone"]] = {"manifest": m, "quests": [], "zone_issues": [], "parts": 0, "done": 0}
    for p in plan():
        if p["zone"] not in zones:
            continue  # a zone dropped from the manifests (NOT_IN_CLIENT) whose part is still in the local plan
        z, name = zones[p["zone"]], "%s.%d" % (p["zone"], p["part"])
        z["parts"] += 1
        if not os.path.exists(os.path.join(RESULTS, name + ".json")):
            continue
        bad = check.result(name)
        if bad:
            problems.append((name, bad))
            continue
        r = read(os.path.join(RESULTS, name + ".json"))
        z["done"] += 1
        z["quests"] += r["quests"]
        z["zone_issues"] += r.get("zone_issues") or []
    fixed = read(FIXED) if os.path.exists(FIXED) else {}
    for name, z in zones.items():
        order = {q["id"]: (k, q) for k, q in enumerate(z["manifest"]["quests"])}
        z["quests"].sort(key=lambda q: order[q["id"]][0])
        for q in z["quests"]:
            m = order[q["id"]][1]
            q.update(title=m["title"], era=m["era"], bucket=m["bucket"], wiki_page=m.get("wiki_page"))
            for i in q.get("issues") or []:
                i["fid"] = finding_id(name, q["id"], i)
                i.update(marks_of(fixed.get(i["fid"])))
            now = status_now(q)
            if now != q["status"]:
                q["was"], q["status"] = q["status"], now
        for i in z["zone_issues"]:
            i["fid"] = finding_id(name, "zone", i)
            i.update(marks_of(fixed.get(i["fid"])))
    return zones, problems


def counts(quests):
    c = collections.Counter(q["status"] for q in quests)
    return {s: c[s] for s in STATUSES}


def cite_md(c):
    m = re.match(r"^([^\s:]+(?: [^:]+)?):(\d+)(?:-\d+)?$", c)
    if m and "/" in m.group(1) and not c.startswith(("/", "wiki:")) and os.path.exists(os.path.join(ROOT, m.group(1))):
        return "[%s](<../../%s#L%s>)" % (c.replace("content/quests/", ""), urllib.parse.quote(m.group(1)), m.group(2))
    return "`%s`" % c


def mark_md(i):
    if i["fixed"]:
        return "~~%s~~ **fixed**" % i["text"]
    if i["kept"]:
        return "%s **kept as it is**%s" % (i["text"], ": " + i["kept"]["note"] if i["kept"].get("note") else "")
    return i["text"]


def at_audit(q):
    return "(Repaired; at the audit %s:) " % q["was"] if q.get("was") else ""


def zone_report(name, z, all_quests):
    m, qs = z["manifest"], z["quests"]
    c = counts(qs)
    o = ["# %s (%s)" % (m["long_name"] or "Global scripts", name), "",
         "Generated by `tools/quest_audit/report.py` from `audit/results/%s.*.json`; edit those, not this file." % name, "",
         "Wiki `%s`, quests `%s`. Era: %s. [Index](../INDEX.md), [dashboard](../dashboard.html)." % (
             m["sources"]["wiki"], m["sources"]["quests_commit"], m["era"]), "",
         "## Zone summary", "", "| Total quests audited | %s |" % " | ".join(STATUSES), "|--:|" + "--:|" * len(STATUSES),
         "| %d | %s |" % (len(qs), " | ".join(str(c[s]) for s in STATUSES)), ""]
    if z["done"] < z["parts"]:
        o += ["**Not finished:** %d of %d parts audited." % (z["done"], z["parts"]), ""]
    if not m["quests"]:
        o += ["No quest starts in this zone.", ""]
    if qs:
        o += ["| Quest | Status | Confidence | Summary |", "|---|---|---|---|"]
        for q in qs:
            o.append("| %s | %s | %s | %s |" % (q["title"].replace("|", "/"), q["status"], q["confidence"], at_audit(q) + q["summary"].replace("|", "/").replace("\n", " ")))
        o += ["", "## Quests", ""]
    for q in qs:
        tags = [q["era"] or "era unknown"] + (q.get("tags") or [])
        o += ["### %s" % q["title"], "", "**%s** | **%s** | **%s** | %s" % (q["title"], q["status"], q["confidence"], ", ".join(tags)), "",
              at_audit(q) + q["summary"], "", "`%s`" % q["id"], ""]
        o += ["**Verified working**", ""] + ["- " + v for v in q.get("verified") or ["Nothing."]] + [""]
        if q.get("issues"):
            o += ["**Missing / broken**", ""]
            for i in sorted(q["issues"], key=lambda i: (CATEGORIES.index(i["category"]), SEVERITIES.index(i["severity"]))):
                o.append("- `[%s]` %s (%s; %s) `%s`" % (i["category"], mark_md(i), i["severity"],
                         ", ".join(cite_md(str(c)) for c in i["cites"]), i["fid"]))
            o.append("")
        if q.get("fixes"):
            o += ["**Steps to full completion**", ""]
            for k, f in enumerate(q["fixes"], 1):
                o.append("%d. %s%s" % (k, f["text"], " File: `%s`%s." % (f["file"], " (new)" if f.get("new") else "") if f.get("file") else ""))
                for key, lang in (("sql", "sql"), ("code", "lua" if str(f.get("file")).endswith(".lua") else "perl" if str(f.get("file")).endswith(".pl") else "")):
                    if f.get(key):
                        o += ["", "   ```" + lang] + ["   " + x for x in str(f[key]).rstrip().split("\n")] + ["   ```", ""]
            o.append("")
    if z["zone_issues"]:
        o += ["## Other defects in this zone", ""]
        o += ["- `[%s]` %s (%s; %s) `%s`%s" % (i["category"], i["text"], i["severity"], ", ".join(cite_md(str(c)) for c in i["cites"]), i["fid"],
                                               " **fixed**" if i["fixed"] else " **kept as it is**" if i["kept"] else "") for i in z["zone_issues"]] + [""]
    if m["quests_from_other_zones"]:
        o += ["## Quests from other zones that pass through", "", "| Quest | Audited in | Status |", "|---|---|---|"]
        for v in m["quests_from_other_zones"]:
            hit = all_quests.get(v["id"])
            o.append("| %s | %s | %s |" % (v["id"].replace("wiki:", "").replace("_", " "), ", ".join(
                "[%s](%s.md)" % (s, s) for s in v["start_zones"]) or "no start zone known", hit["status"] if hit else "pending"))
        o.append("")
    return "\n".join(o).rstrip() + "\n"


def update_index(zones, total):
    path = os.path.join(AUDIT, "INDEX.md")
    with open(path) as f:
        lines = f.read().split("\n")
    out, skip = [], False
    for line in lines:
        if line == "<!-- results -->":
            skip = not skip
            continue
        if skip:
            continue
        m = re.match(r"^\| \[(.+?)\]\(", line)
        if m and m.group(1) in zones:
            z, name = zones[m.group(1)], m.group(1)
            cells = line.strip().strip("|").split("|")
            if z["done"]:
                c = counts(z["quests"])
                cells[-2] = " done " if z["done"] == z["parts"] else " in progress "
                cells[-1] = " [report](reports/%s.md): %d audited%s " % (name, len(z["quests"]), "".join(", %s %d" % (s, n) for s, n in c.items() if n))
            line = "|" + "|".join(cells) + "|"
        out.append(line)
    at = next(k for k, x in enumerate(out) if x.startswith("| Zone "))
    done = sum(z["done"] == z["parts"] for z in zones.values())
    block = ["<!-- results -->", "**Audit: %d of %d zones done, %d of %d quests.** %s. "
             "See the [dashboard](dashboard.html), [defects that hit many zones](SERVER_WIDE.md) and [open decisions](DECISIONS.md)." % (
        done, len(zones), sum(total.values()), sum(len(z["manifest"]["quests"]) for z in zones.values()),
        ", ".join("%s %d" % (s, total[s]) for s in STATUSES)), "", "<!-- results -->"]
    with open(path, "w") as f:
        f.write("\n".join(out[:at] + block + out[at:]))


def fill_audit_fields(all_quests):
    """Copies the verdicts into the "audit" fields of the manifests and cross_zone_quests.json."""
    for path in glob.glob(os.path.join(AUDIT, "manifests", "*.json")) + [os.path.join(AUDIT, "cross_zone_quests.json")]:
        m = read(path)
        for q in m.get("quests", []) + m.get("quest_chains", []):
            hit = all_quests.get(q["id"])
            if hit:
                q["audit"] = {"status": hit["status"], "notes": at_audit(hit) + hit["summary"]}
        with open(path, "w", encoding="utf8") as f:
            json.dump(m, f, indent=1, ensure_ascii=False)
            f.write("\n")


def render():
    zones, problems = collect()
    all_quests = {q["id"]: q for z in zones.values() for q in z["quests"]}
    os.makedirs(REPORTS, exist_ok=True)
    for name, z in zones.items():
        path = os.path.join(REPORTS, name + ".md")
        if z["done"]:
            with open(path, "w") as f:
                f.write(zone_report(name, z, all_quests))
    total = counts([q for z in zones.values() for q in z["quests"]])
    update_index(zones, total)
    fill_audit_fields(all_quests)
    data = {"made": time.strftime("%Y-%m-%d %H:%M"), "eras": ERA_ORDER, "statuses": STATUSES, "categories": CATEGORIES, "zones": [
        {"z": n, "name": z["manifest"]["long_name"] or "Global scripts", "era": z["manifest"]["era"], "total": len(z["manifest"]["quests"]),
         "parts": z["parts"], "done": z["done"], "issues": z["zone_issues"],
         "quests": [dict({"ask": open_questions(q)}, **{k: q.get(k) for k in ("id", "title", "status", "was", "confidence", "tags", "summary", "verified", "issues", "fixes", "era", "wiki_page")})
                    for q in z["quests"]]} for n, z in zones.items()]}
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "dashboard.template.html")) as f:
        page = f.read()
    with open(os.path.join(AUDIT, "dashboard.html"), "w") as f:
        f.write(page.replace("/*DATA*/null", json.dumps(data, ensure_ascii=False).replace("</", "<\\/")))
    return zones, problems, total


def show_status(zones, problems):
    left = [p for p in plan() if p["zone"] in zones
            and not os.path.exists(os.path.join(RESULTS, "%s.%d.json" % (p["zone"], p["part"])))]
    print("%d of %d zones done, %d parts left, %d invalid" % (
        sum(z["done"] == z["parts"] for z in zones.values()), len(zones), len(left), len(problems)))
    print("  ".join("%s %d" % kv for kv in counts([q for z in zones.values() for q in z["quests"]]).items()))
    if left:
        print("left: " + " ".join("%s.%d" % (p["zone"], p["part"]) for p in left))
    for name, bad in problems:
        print("INVALID %s: %s%s" % (name, bad[0], " (+%d)" % (len(bad) - 1) if len(bad) > 1 else ""))


def find_quest(quests, text):
    key = lambda t: re.sub(r"[^a-z0-9]+", " ", t.lower()).strip()
    t = key(text)
    for test in (lambda q: t in (key(q["id"]), key(q["title"])), lambda q: t in key(q["title"]) or t in key(q["id"])):
        hits = [q for q in quests if test(q)]
        if len(hits) == 1:
            return hits[0]
        if hits:
            sys.exit("%d quests fit %r, name one by its id:\n%s" % (len(hits), text, "\n".join("  " + q["id"] for q in hits[:15])))
    sys.exit("no finding and no quest fits %r" % text)


def save_marks(fids, kind, on, note):
    """kind "fixed" or "kept". Setting one replaces the other; taking one back leaves the other alone."""
    done = read(FIXED) if os.path.exists(FIXED) else {}
    for fid in fids:
        if on:
            done[fid] = dict({"date": time.strftime("%Y-%m-%d"), "note": note}, **({"kept": True} if kind == "kept" else {}))
        elif fid in done and bool(done[fid].get("kept")) == (kind == "kept"):
            del done[fid]
    with open(FIXED + ".tmp", "w", encoding="utf8") as f:
        json.dump(done, f, indent=1, sort_keys=True, ensure_ascii=False)
        f.write("\n")
    os.replace(FIXED + ".tmp", FIXED)
    return render()[0]


def change(fids, kind, on, note=""):
    """For the dashboard: saves the marks and returns what changed, {"findings": {id: {"fixed", "kept"}}, "quests": [...]}."""
    zones = collect()[0]
    known = {i["fid"] for z in zones.values() for i in z["zone_issues"] + [x for q in z["quests"] for x in q.get("issues") or []]}
    unknown = [f for f in fids if f not in known]
    if unknown:
        raise ValueError("no finding " + ", ".join(unknown))
    zones, want = save_marks(fids, kind, on, note), set(fids)
    quests = [(n, q) for n, z in zones.items() for q in z["quests"] if any(i["fid"] in want for i in q.get("issues") or [])]
    marks = read(FIXED)
    return {"findings": {f: marks_of(marks.get(f)) for f in fids},
            "quests": [{"zone": n, "id": q["id"], "status": q["status"], "was": q.get("was")} for n, q in quests]}


def mark(kind, on, args):
    """kind "fixed" (finding ids or one quest) or "kept" (finding ids only); what follows them is the note."""
    zones = collect()[0]
    quests = [q for z in zones.values() for q in z["quests"]]
    owner = {i["fid"]: q for q in quests for i in q.get("issues") or []}
    owner.update({i["fid"]: None for z in zones.values() for i in z["zone_issues"]})
    fids = []
    while args and re.match(r"^[a-z0-9]+-[0-9a-f]{6}$", args[0]):
        if args[0] not in owner:
            sys.exit("no finding %r; nothing was changed" % args[0])
        fids.append(args.pop(0))
    if not fids and kind == "kept":
        sys.exit("name the findings to keep by their ids, e.g. akanon-139d01; nothing was changed")
    if not fids:
        q = find_quest(quests, args.pop(0))
        fids = [i["fid"] for i in q.get("issues") or [] if i["severity"] != "cosmetic" and bool(i["fixed"]) != on and not i["kept"]]
        if not fids:
            sys.exit("%s: no blocking or degrading finding to change" % q["id"])
    after = {q["id"]: q for z in save_marks(fids, kind, on, " ".join(args)).values() for q in z["quests"]}
    print("%s: %s" % (kind if on else "not " + kind, " ".join(fids)))
    for qid in dict.fromkeys(owner[f]["id"] for f in fids if owner[f]):
        q = after[qid]
        print("%s is %s%s" % (q["title"], q["status"], " (audited as %s)" % q["was"] if q.get("was") else ""))
        for i in q["issues"]:
            if not i["fixed"]:
                print("  %s, %s: %s %s" % ("kept" if i["kept"] else "still open", i["severity"], i["fid"], i["text"][:110]))


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "check" and len(sys.argv) == 3:
        bad = Checker().result(sys.argv[2].replace(".json", "").split("/")[-1])
        print("OK" if not bad else "%d problem(s):\n" % len(bad) + "\n".join(bad[:60]))
        sys.exit(1 if bad else 0)
    if cmd in ("fixed", "unfixed", "kept", "unkept") and len(sys.argv) >= 3:
        mark(cmd.replace("un", "", 1) if cmd.startswith("un") else cmd, not cmd.startswith("un"), sys.argv[2:])
        return
    if cmd in ("render", "status"):
        zones, problems = collect() if cmd == "status" else render()[:2]
        show_status(zones, problems)
        return
    sys.exit(__doc__)


if __name__ == "__main__":
    main()
