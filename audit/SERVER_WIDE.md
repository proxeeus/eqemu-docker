# Defects that hit many zones

Fix these first: each one is a single cause behind several broken quests. Counts are scripts that can run today,
from `tools/quest_audit` lint. The zone reports name the quests.

| # | Cause | Where | Effect | Fix |
|--:|---|---|---|---|
| 1 | Perl `EVENT_DEATH` ends with `quest::spawn2` or `quest::spawn` | 9 scripts: butcher/Peg_Leg, cauldron/#Bilge_Farfathom, #a_cauldron_rat, #an_undertow_skeleton, #aqua_goblin_shaman, #a_goblin_mariner, an_aqua_goblin_mariner, iceclad/enraged_walrus, timorous/Draz_Nurakk | The returned number cancels the death (`server/zone/attack.cpp:2664`): the NPC can't be killed or looted. Read from the source, not tried in the game | Rename the sub to `EVENT_DEATH_COMPLETE`, or end it with `return 0;` |
| 2 | Syntax errors | qeytoqrg/Guard_Cheslin.lua:100, qeynos/Vansted_Rohenga.lua:46, highkeep/Xentil_Herkanon.lua:14, highkeep/Lady_McCabe.lua:3 | The whole script never loads | The reports give the corrected line |
| 3 | Calls to functions that don't exist | `SummonCursorItem`, `GetFactionValue`, `string.Format`, `plugin::returnitems`, `plugin::return_handin`, `quest::return_items`, `quest::giveexp`, `quest::givemoney`, `quest::chooserandom`, `GetMobByNpcTypeId` and a few more, in about 25 scripts | The event stops at that line: rewards after it are lost | Use the real names (`SummonItem`, `GetFaction`, `string.format`, `plugin::return_items`, `quest::exp`, `quest::givecash`, `quest::ChooseRandom`). Defining `SummonCursorItem` in `content/lua_modules/client_ext.lua` fixes all its callers at once |
| 4 | NPCs without a primary faction, but with a faction gate | 11 scripts: chardok/Herald_Telcha, both Spirit Sentinels (emeraldjungle), Datur, Diggins, Jeet and Mater (kaladimb), Abigail, David, Marianna and Nicholas (rathemtn) | `$faction` is always 5, so a gate of amiable or better never opens | Set `npc_faction.primaryfaction` |
| 5 | `quest::depop()` on NPCs placed by `spawn2` | 53 scripts | The spawn point stays off until the zone shuts down (`server/zone/spawn2.cpp:357`) | `quest::depop_withtimer()` / `eq.depop_with_timer()` where the NPC should come back |
| 6 | Perl scripts read `%qglobals`, but `npc_types.qglobal` is 0 | 15 scripts | The values are always empty | `UPDATE npc_types SET qglobal = 1` for those NPCs |
| 7 | `quest::echo` without a colour | iceclad/110036, Snowfang_fisher and a_lost_pirate | The event stops there | `quest::echo(15, "...")` |
| 8 | Two items called Cup of Flour (**fixed** 2027-01-01) | 46 shop lists had 13089, which no recipe uses; 93 recipe entries need 13193 | Baking quests failed with flour from most bakers | Done with [sql/qeytoqrg_quest_fixes.sql](sql/qeytoqrg_quest_fixes.sql) |
| 9 | Notes without text | 22 notes that quests hand out have no row in `books` | They open blank | Add the texts; the reports give those the wiki has |
| 10 | Item ids above 65535 | 59 items used by scripts | The Trilogy client never sees them; nearly all are later-era content | Remove, or copy to a free lower id |
| 11 | `plugin::return_items` | Every Perl script that uses it (`content/plugins/check_handin.pl`) | Prints a debug line "Time is ..." to the player, never returns coin, and keeps extra items handed in with a successful turn-in | Remove the debug line at least |
| 12 | Faction 244 (Ebon Mask) | Several scripts; no NPC has it, the rogue hall uses 5008 (Hall of the Ebon Mask) | The faction change has no effect | Use 5008 |
| 13 | Loot tables that no NPC uses any more | Living quest NPCs whose named table is loose: A_Goblin_Runner (27021, table 5705, Goblin Supply Pouch), Donally_Stultz (1197, table 516, his head), Large_Heartsting_Scorpion (78048 and 78115, table 5787, Scorpion Chitin); they have no loot today. Gnoll_Courier (17030, table 6116: three quest papers) and the shadowed men (tables 532-537, Shadowed Scythe) use another table | The quest item has no source | `UPDATE npc_types SET loottable_id = 5705 WHERE id = 27021;` and so on for the first three; add the old lootdrop to the current table for the other two |

Day and night: the spawn conditions called `..._NightMobs` (1) are on from 7 to 21, and `..._DayMobs` (2) from 21 to 7. Go by
`spawn_events`, not by the name, when you apply a spawn fix.
