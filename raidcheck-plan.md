# Plan: `^raidcheck`, what can this raid kill?

Written 2026-12-23. **Status: not started.** Nothing below is built. Line numbers are from `server` at `c2d6ea1f3`; search for the function name if they have moved.

## Goal

A player with a bot raid up asks what it can take on, from Classic to Velious, and gets a verdict per boss with the reason. The reason matters most: it says what to gear, recruit or learn next.

| Command | Answer |
|---|---|
| `^raidcheck` | one line per zone, and the raid's weakest point |
| `^raidcheck classic` / `kunark` / `velious` | one line per boss |
| `^raidcheck <boss>` | the full reasoning |

It is a command of its own because `^createraid` spawns and regroups bots, and a check must change nothing. `^createraid` may end with a one-line summary later (stage 3).

Output is plain chat text without saylinks or brackets, like `^tactics`: the Trilogy client has no raid window.

**Verdicts:** Farm, Should win, Risky, Not yet, No access. No percentages: the same kind of raid did between about 1,100 and 3,300 damage a second (table below), so a percentage would claim more than we know.

## The rule that shapes it

Stats alone give wrong answers. Hoshkar has 32,000 HP, a kill of 10 to 30 seconds on paper, and he killed 65 raid members on 2026-12-22: spells only land on him from melee range, his cloud reaches 200, and the clerics had no mana. Mechanics count as much as gear, and the worst check decides the verdict.

## Test cases

From the zone logs in `logs/zone/`. HP and AC are the values at the time, before the raid audit of 2026-12-23.

| Boss | HP then | AC then | Result | Deaths | Tank's lowest health | Expected verdict | Log |
|---|--:|--:|---|--:|--:|---|---|
| Lendiniara | 201,500 | 200 | killed, 64 s | 0 | 56% | Should win or Farm | `templeveeshan_..._1323_1544.log` |
| Telkorenar | 181,000 | 200 | killed, 55 s | 0 | 56% | Should win or Farm | `templeveeshan_..._1323_1544.log` |
| Dain Frostreaver IV | 352,000 | 200 | killed, 241 s | 1 | 12% | Should win or Risky | `thurgadinb_..._1322_1608.log` |
| Derakor | 302,000 | 200 | killed, 280 s | 31 | 5% | Risky | `kael_..._1328_800.log` |
| Wuoshi, 1st try | 101,000 | 200 | lost | 69 | 1% | Risky or Not yet | `wakening_..._1326_1798.log` |
| Wuoshi, 2nd try | 101,000 | 200 | killed, 84 s | 47 | 4% | Risky or Not yet | `wakening_..._1326_1816.log` |
| Phara Dar | 32,000 | 200 | lost, pulled at 27% healer mana | 68 | 3% | Risky or Not yet | `veeshan_..._1286_2207.log` |
| Hoshkar | 32,000 | 200 | lost | 65 | 6% | Risky or Not yet | `veeshan_..._1286_2263.log` |

A kill is not a win by itself: Derakor cost 31 deaths and Wuoshi 47. The verdict has to reflect deaths, not only whether the boss died.

- The old values are in `bak_npc_types_20261223_raidbosses`. The model must be able to run against them, or these fights cannot be used: Lendiniara now has 320,000 HP and 700 AC.
- The bots changed during those evenings (Server PRs 142 to 144), so part of the spread in damage is bot behaviour, not gear.
- Copy these logs somewhere safe before starting; they are the only record of these fights.

## Stage 1: remember every boss fight

Kill time, deaths and the tank's lowest health are already measured in `BotTactics::FightLedger` (`zone/bot_tactics.cpp:8845`), but only kept in memory and lost with the zone process.

- New table `bot_raid_fights`, SQL in `utils/sql/git/bots/optional/`: time, owner, npc_type_id, zone, result, seconds, boss health % at the end, deaths, tank's lowest health, members and levels, class counts, main tank's max HP and AC, healer mana at the pull, and the boss's HP and AC **at that time**.
- Write a row for raids only, and only for NPCs in the boss list (stage 2).
- **Lost fights need the boss's name.** The ledger does log a wipe ("fight over: [0] killed, deaths [65]"), but it only names what was killed, and it forgets a mob that resets. Remember the boss when it is engaged, with its lowest health, and write the row when the fight ends. Check also what happens when the player dies and zones out before that.
- The server must run without the table (log once, carry on), as it does for `bot_raid_encounters`.

**Done when** a kill, a wipe and a boss that is pulled and leashes each leave one correct row.

## Stage 2: `^raidcheck <boss>`

**Boss list.** New table `raid_targets`: npc_type_id, expansion, zone, sort order, and what `npc_types` cannot say (level cap, key, adds, script notes, classes needed). Seed it from `audit/raid_bosses/bosses.csv` (89 rows). Combat stats are always read live from `npc_types`, never copied, so the list cannot go stale.

**First ten:** the seven bosses above, then Nagafen, Trakanon and Vulak`Aerr, for a level cap, a Kunark key zone and a boss that should be out of reach.

**Five checks:**

| Check | Question | Source |
|---|---|---|
| Access | Level, key or flag missing? | `zone.min_level`, `zone.flag_needed`, `raid_targets` |
| Tank | Can the boss's burst kill the main tank between two heals? | hit and mitigation formulas, chain spacing |
| Endurance | Is the boss dead before the healers are dry? | raid damage, boss HP and regeneration, healer mana |
| Area damage | Who dies to the boss's spells, and how often do they land? | its spell list, resists, health of the weakest classes |
| Mechanics | Belly caster, area rampage, charm, dispel, summoning, adds: do we have an answer? | special abilities, `bot_raid_encounters`, `raid_targets` |

How:

- **Tank.** Run the boss's attack rounds over one chain interval a few thousand times, and compare the bad cases, not the average, with the tank's HP. Use the server's own formulas (`Mob::RollD20`, `GetTotalToHit`, `GetTotalDefense`, `GetMitigationAC`). `zone/tune.cpp` already does part of this for `#tune`. The mob must not have to be spawned: check first whether an NPC can be built from its `NPCType` without entering the zone.
- **Chain spacing** follows the bots' own rule: 13 s divided by the clerics able to cast, at least 2 s, six clerics at most (`kChainSpanMs`, `kChainMinSpacingMs`, `kChainMax`). Six clerics give about 2.2 s.
- **Raid damage.** Melee from weapons, skills and the boss's AC; casters from their best sustained nuke, its resist chance and their mana. This is the least certain number: calibrate it on the test cases, and show it as a range.
- **Level caps look at the player, not the bots.** The Nagafen and Vox scripts banish players over 52 and ignore bots.
- **Buffs.** Use the raid as it stands, and say so when it is unbuffed or low on mana.
- **Missing bots.** Only bots spawned in the zone can be measured. Say how many raid members were left out.
- **Cost.** This runs in the zone's main loop. Bound the simulation and measure it; it must not cause lag.

Example of the detail view (made-up numbers):

```
Hoshkar (Veeshan's Peak): RISKY
Access: ok. Tank: ok, worst case 61% of health between heals.
Endurance: dead in about 15 to 30 s, healers last 4 minutes.
Area damage: Diseased Cloud reaches 200, you cannot stand outside it.
Mechanics: spells only land from melee range. Casters will be hit.
Weakest point: disease resist, 40 on average.
```

**Done when**, with the old boss values:

- every test case gets its expected verdict from the table above, for the right reason;
- a level 60 player gets No access for Nagafen;
- predicted kill times are within a factor of two of the real ones.

If the model cannot explain the Hoshkar and Phara Dar wipes, stop and rethink before stage 3.

## Stage 3: zones and expansions

- The remaining bosses of the list, then the zone and expansion views.
- Trash: can the raid hold a typical pull? Use `audit/raid_bosses/trash.csv` for which mobs matter, and live stats for the numbers. The audit does not cover the trash of Chardok, Sebilis, Karnor, Velketor, Wakening, Cobalt Scar and the Classic dungeons.
- Scripted encounters (Ring War, Plane of Sky, Sleeper's Tomb) get hand-written notes, or "not assessed". Never a guess.
- The one-line summary at the end of `^createraid`.

## Stage 4: results beat estimates

- Real fights from `bot_raid_fights` go first: "killed twice, no deaths". A fight only counts if the boss's HP and AC are still the same and the raid is about as strong.
- Optional: a page in allaclone with the whole table, which chat cannot show well.

## Every stage

- Server work on a branch in `server/` (proxeeus/Server).
- Update the guide in `web/EQEmuAllakhazamClone/pages/player_bots/` (`player_bots_commands.php`, `player_bots_raids.php`).
- Check in game; a compile is not a test.

## Before starting

1. Has a raid been run since the audit was applied on 2026-12-23? One or two kills at the new boss values would be worth more than all the old ones.
2. Decisions with a default, change them if you disagree: the name `^raidcheck`; every player may use it, not only GMs; groups are not supported at first.
