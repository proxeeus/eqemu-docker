# Quest audit

Start with [dashboard.html](dashboard.html) (open it in a browser) or [INDEX.md](INDEX.md).

| File | What it is |
|---|---|
| `dashboard.html` | All zones, quests and findings, with search and filters |
| `INDEX.md` | One row per zone with its counts and a link to its report |
| `SERVER_WIDE.md` | Causes that break quests in many zones: fix these first |
| `DECISIONS.md` | What needs your call |
| `reports/<zone>.md` | Full report of a zone |
| `results/<zone>.<part>.json` | The source of the reports; edit these, not the reports |
| `manifests/`, `cross_zone_quests.json` | Which quests each zone has, from the wiki, the scripts and the database |

Run from the `eqemu-docker` folder:

```sh
python3 tools/quest_audit/report.py status                      # progress and totals
python3 tools/quest_audit/report.py fixed qeynos-161d75 "note"  # mark a finding as fixed
python3 tools/quest_audit/report.py check qeynos.1              # validate a result file after editing it
python3 tools/quest_audit/report.py render                      # rebuild reports, index and dashboard
python3 tools/quest_audit/q.py                                  # look up NPCs, items, factions, scripts, wiki pages
```

After changing quests or the database, refresh the evidence before auditing a zone again (about 3 minutes):

```sh
python3 tools/quest_audit/snapshot.py --refresh && python3 tools/quest_audit/evidence.py --refresh && python3 tools/quest_audit/dossier.py --all
```

The rules the auditors followed, and the facts about this server they rely on, are in `tools/quest_audit/AUDITOR.md`.
SQL in the reports was checked against the schema, and simple UPDATE and DELETE statements also for matching rows. None of it has been run.
