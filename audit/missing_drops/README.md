# Three weapons that drop from nothing

Icy Blade (7237), Deadwood Stave (6623) and Runebladed Sword of Night (3554). Checked on 2026-12-24 against the live database (read only), the Project 2002 dump (`P2002_Final.sql`) and the offline P99 wiki.

[restore.sql](restore.sql) has **not been run**; [rollback.sql](rollback.sql) undoes it. The items' `proceffect` is not touched: that is `audit/spells/repoint.sql`.

## Why they are missing

| Weapon | Cause | Fix |
|---|---|---|
| Icy Blade | `hungered_ravener` has no `npc_types` row. Its loot table (2017) and faction (3780) are still there, unused. | New NPC 88095, on its placeholder's spawn |
| Deadwood Stave | `warder_of_Xalgoz` (88084, 88086) is in no spawn group, and its loot table (1895) lacks the Stave. | 88086 on two existing spawns, Stave added |
| Runebladed Sword of Night | Brigadier G\`tav (20061) spawns, at night, but the sword is in no lootdrop. | Sword added to his table (87696) |

The gap is older than this stack: `hungered_ravener` has no NPC row in the first import (2026-12-12) or in the backup of 2026-12-15 either.

**Quest scripts:** none spawns either Kaesora mob, and none gives any of the three weapons. `#Brigadier_G-tav.pl` only takes the rogue epic hand-in (28057).

**Kaesora's other named mobs all spawn:** Xalgoz, reaver of Xalgoz, strathbone runelord, frenzied strathbone, failed crypt raider, spectral and tortured librarian, a tome keeper, a corrupt spiritualist.

The fix also brings back Luminary Two Handed Sword (5626), Spine Piercer (7239) and Truesilver Mail Gloves (10872), which only these two mobs carry.

## Sources of every value

### hungered_ravener (new NPC 88095)

| Value | Used | Source | The others |
|---|---|---|---|
| Spawn point | spawn2 20965 (-646.5, 181, -105.9), patrol 36 | Live row; the wiki (-647, 181) and P2002 (-642, 181, patrol 36) give the same point | |
| Spawn chance | 25% | Wiki | P2002 20%, the figure it gives most Kaesora named mobs |
| Respawn | 600 s, unchanged | Live (all 118 Kaesora spawns) | P2002 1200 s; wiki 18 min for the zone |
| Level, race, class | 35, devourer, warrior | All three agree | |
| HP | 2201 | Live: `gorged_ravener` 88069, also level 35 | Wiki 1575, P2002 1797 |
| Damage | 19-71 | Live, 88069 | Wiki 14-70, P2002 14-74 |
| AC, resists, stats, regen, abilities | Copied from 88069 | Live | P2002 AC 152, wiki 308, live 128 |
| Faction | 3780 | Live row of that name; same hits as the wiki | |
| Icy Blade | 22.5% (75% of a 30% roll) | Wiki | Live table 3.5%, P2002 75% |
| Luminary Two Handed Sword | 7.5% (25% of the same roll) | Wiki | Live table 3.5%, P2002 25% |
| Power of Water | 19%, unchanged | Live table | Wiki 35%, P2002 100% |

### warder_of_Xalgoz (88086)

| Value | Used | Source | The others |
|---|---|---|---|
| Static spawn | spawn2 20961 (-514, 63, -108.1) | Wiki (-516, 62, -108) | Not in P2002 |
| Wandering spawn | spawn2 20942 (-450, 210, -108.1), patrol 21 | P2002 (-445, 210, -108.2), a skeletal warder's patrol there too | Wiki: "and others", by the library and the church, no coordinates |
| Spawn chance | 20% on each | P2002 | Wiki gives none |
| Respawn | 600 s, unchanged | Live | P2002 1200 s; wiki 18 min |
| Level, race, class | 34, sarnak skeleton, cleric | Live, unchanged | Wiki 34-36, same race; P2002 34, race 146 |
| HP | 2112, unchanged | Live | Wiki and P2002 both 3496 |
| Damage, AC, regen | Unchanged | Live | Damage 14-68 in both others; AC 148 P2002, 299 wiki |
| Special abilities | `10,1^21,1` (magic attacks, immune to fleeing) | P2002; the wiki has the fleeing immunity | Live: empty |
| Deadwood Stave | 25%, a roll of its own | P2002 | Wiki "Common", no figure |
| Rest of table 1895 | Unchanged | Live | P2002 always drops a Stave or a Spine Piercer (75%) |

20942 shares its group (87055) with two other patrols, so it gets a group of its own: the same skeletal warder at 80%, the warder at 20%.

### Brigadier G\`tav (20061)

| Value | Used | Source | The others |
|---|---|---|---|
| Spawn, stats | Unchanged: 33%, at night, 600 s, 16000 HP | Live | Wiki 50% and 16000 HP; P2002 100%, about 4.8 h, 27000 HP |
| Runebladed Sword of Night | 5%, a roll of its own, not worn | P2002 | Wiki "Rare", no figure |
| Rest of table 87696 | Unchanged | Live | See decision C |

P2002 also puts the sword on Adjutant D\`kan at 5%. The wiki does not, so the SQL leaves him alone.

## To decide

| | Question | In the SQL now | Alternative |
|---|---|---|---|
| A | Icy Blade drop chance | 22.5% (wiki) | 3.5%, the server's old table: delete block 1b. P2002: 75% |
| B | Deadwood Stave drop chance | 25% (P2002) | Any other figure: `probability` in block 1d. The wiki calls it a common drop and the Spine Piercer a rare one; P2002 has it the other way round |
| C | G\`tav's other loot | Unchanged: one of Indigo Sabre 34, Two Handed Sword 33, Argent Defender 33 | Wiki and P2002: always an Indigo Sabre, Argent Defender rare (P2002 15%). Not written |
| D | A second hungered ravener spawn | Off | Wiki text: two points in the house, both can be up. P2002 has one. Our 21006 (-646, 163.5) fits; commented block |
| E | Warder HP | 2112 | 3496 in both others, but they share values, so that is weak evidence; commented block |
| F | Power of Water (magician epic) | 19% | 35% (wiki); commented block |
| G | Kaesora respawn | 10 min, like most of the server | 18 min, Xalgoz 30 (wiki). Not written: it is a zone-wide choice |

## Tested

On a throwaway MariaDB with a copy of the live NPC, spawn, loot and item tables: `restore.sql` gives the expected four rows, a second run changes nothing, and `rollback.sql` returns every table to its first checksum, with D, E and F applied too. If NPC id 88095 is taken by then, the file stops before changing anything. **Not tested in game.**

`spawngroup`, `spawnentry` and `spawn2` are MyISAM, so no transaction covers them. The file does them last, after the loot and NPC transaction has committed. If it stops partway through the spawns, run `rollback.sql`.

## Seen on the way, not changed

- Teir\`Dal Adamantite Greaves: the wiki lists them on G\`tav, but none of the three items of that name (21177, 21237, 21262) drops from any NPC here.
- G\`tav's 30% armour roll (lootdrop 87714) is mostly runes and research items (65268, 65285, 65289, 65305, 65340, 34896, 38709) that neither other source gives him. They look later-era; not checked.
