# Quest audit

Double-click `Open dashboard.command` in this folder. It opens the dashboard in your browser with tick boxes: open a quest, tick
what you fixed, or use **Mark quest as repaired**. Everything is saved at once. Leave the Terminal window open meanwhile.
**Copy prompt**, on every quest and zone with something left to fix, copies a ready prompt for Claude: the findings, the files, the
proposed fixes and the open questions. Paste it into a Claude Code session in this folder. A zone's **Copy prompt** covers only the
defects. **Cosmetic prompt**, next to it, covers the zone's cosmetic findings, for when the defects are done. Later-era quests are only
named in it, as they wait for the decision in `DECISIONS.md`.
(On systems other than macOS, start it with `python3 tools/quest_audit/serve.py`.)

To only read, open [dashboard.html](dashboard.html) itself or [INDEX.md](INDEX.md).

| File | What it is |
|---|---|
| `dashboard.html` | All zones, quests and findings, with search and filters |
| `INDEX.md` | One row per zone with its counts and a link to its report |
| `SERVER_WIDE.md` | Causes that break quests in many zones: fix these first |
| `DECISIONS.md` | What needs your call |
| `reports/<zone>.md` | Full report of a zone |
| `results/<zone>.<part>.json` | The source of the reports; edit these, not the reports |
| `manifests/`, `cross_zone_quests.json` | Which quests each zone has, from the wiki, the scripts and the database |
| `spells/` | Spell audit: every spell id in items, NPC and bot lists, traps and quests that the client's `spdat.eff` lacks, with the SQL for the safe fixes; open `spells/dashboard.html` to browse it. Rerun with `python3 tools/spell_audit/spell_audit.py` |
| `worn_effects/` | Worn effects: items whose classic worn spell (P2002) our item table lost or flattened into stat columns, with the SQL that puts the spell back and takes the matching columns away. Rerun with `python3 tools/worn_effects/worn_effects.py` |
| `missing_drops/` | Three era weapons that dropped from nothing (Icy Blade, Deadwood Stave, Runebladed Sword of Night): the cause, the source of each value, and the SQL that restores them with its rollback |
| `ambient_effects/` | Ambient effects (smoke, fire, sparkles) whose number is blank: 53 restored from Project 2002 for Stonebrunt and the Plane of Growth (applied 2026-12-27), with the SQL and its rollback; 669 more have no known number |

The same from the command line, in the `eqemu-docker` folder:

```sh
python3 tools/quest_audit/report.py status                      # progress and totals
python3 tools/quest_audit/report.py fixed "Monk Plane of Sky" "note"       # a quest is repaired
python3 tools/quest_audit/report.py fixed airplane-e9c568 airplane-c553ba "note"  # only these findings are
python3 tools/quest_audit/report.py unfixed airplane-e9c568     # take that back
python3 tools/quest_audit/report.py kept akanon-139d01 "why"    # reviewed, left as it is on purpose
python3 tools/quest_audit/report.py unkept akanon-139d01        # take that back
python3 tools/quest_audit/report.py check qeynos.1              # validate a result file after editing it
python3 tools/quest_audit/report.py render                      # rebuild reports, index and dashboard
python3 tools/quest_audit/q.py                                  # look up NPCs, items, factions, scripts, wiki pages
```

Marking a whole quest marks its blocking and degrading findings; cosmetic ones are ticked one by one. Each change
rebuilds the dashboard, reports and index. The status follows: with all blocking findings fixed a quest is
Partial, and with the degrading ones fixed too it is Complete. The audited status stays visible next to it, and the marks are
stored in `fixes_done.json`. A finding you decide to leave as it is (a wiki difference where the database is right, say) is
marked kept, with the reason as its note: it is no longer open, but it doesn't count as fixed and doesn't change the status.
In the dashboard, the Findings tab with the state filter on Open lists what is still to review.

After changing quests or the database, refresh the evidence before auditing a zone again (about 3 minutes):

```sh
python3 tools/quest_audit/snapshot.py --refresh && python3 tools/quest_audit/evidence.py --refresh && python3 tools/quest_audit/dossier.py --all
```

The rules the auditors followed, and the facts about this server they rely on, are in `tools/quest_audit/AUDITOR.md`.
SQL in the reports was checked against the schema, and simple UPDATE and DELETE statements also for matching rows. None of it has been run.
