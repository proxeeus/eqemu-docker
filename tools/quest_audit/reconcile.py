#!/usr/bin/env python3
"""Lists finished quests whose result doesn't mention a server-wide trap that the lint finds in their scripts.

    reconcile.py [zone.part ...]     writes .cache/reconcile.json and prints a summary

Rules learned late in the audit apply to the parts done before them too. This finds the quests to look at again.
"""
import json
import os
import re
import sys

import dossier
import evidence
from build_manifest import AUDIT, CACHE

TRAPS = {"depop without timer": r"depop", "reads %qglobals": r"qglobal", "faction gate at": r"primar(y|ies)|primaryfaction|no own faction|always (gives )?5|never be met|can't be met",
         "quest::echo without": r"echo", "calls nothing defines": None, "SYNTAX ERROR": r"syntax|load|parse|compile",
         "uses items that don't exist": None, "the NPC is called #": r"#|file name|not loaded|never loads"}


def main():
    w = evidence.load()
    d, manifests, out = dossier.Dossier(w), dossier.load_manifests(), {}
    for f in sorted(os.listdir(os.path.join(AUDIT, "results"))):
        part = f[:-5]
        if sys.argv[1:] and part not in sys.argv[1:]:
            continue
        with open(os.path.join(AUDIT, "results", f)) as fh:
            r = json.load(fh)
        qs = {q["id"]: q for q in manifests[r["zone"]]["quests"]}
        for q in r["quests"]:
            if q["status"] in ("BROKEN", "MISSING", "WIKI_ONLY_UNVERIFIED") or "ERA_MISMATCH" in (q.get("tags") or []):
                continue
            said, m = json.dumps(q), qs[q["id"]]
            main_paths = [m["script"]] if "script" in m else [s["path"] for s in m["scripts"]]
            for p in main_paths:
                for x in w.lint(p):
                    for trap, pat in TRAPS.items():
                        if not x.startswith(trap):
                            continue
                        if pat is None:
                            names = re.findall(r"[A-Za-z_]+(?= at line)|\b\d{4,6}\b", x)
                            if any(n in said for n in names):
                                continue
                        elif re.search(pat, said, re.I):
                            continue
                        out.setdefault(part, []).append({"quest": q["id"], "status": q["status"], "script": p, "trap": x})
    with open(os.path.join(CACHE, "reconcile.json"), "w") as f:
        json.dump(out, f, indent=1)
    n = sum(map(len, out.values()))
    print("%d hits in %d parts" % (n, len(out)))
    for part, hits in out.items():
        for h in hits:
            print("%-16s %-9s %-45s %s: %s" % (part, h["status"], h["quest"][:45], h["script"], h["trap"][:110]))


if __name__ == "__main__":
    main()
