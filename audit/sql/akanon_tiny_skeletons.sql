-- Tiny Skeletons (akanon, the quest is in northkarana), findings akanon-83a4e9 and akanon-63025c, plus the tiny
-- skeleton's stats. Run on the live database on 2026-12-19; northkarana was not booted.
--
-- Afterwards: northkarana reads npc_faction and spawn2 when it boots, so restart that zone. A Dexlin or Bilbis
-- already up stays until the next 7:00 or 21:00 game hour.
--
-- akanon-83a4e9: the script now gives the tin box only at GetFaction <= 4 (amiable or better), and GetFaction
-- uses the NPC's primary faction. Dexlin's npc_faction 3331 has primary faction Miners Guild 628 (322); the wiki
-- and EverQuest.chm (Quests/Ak'Anon/Watchman_Boots.htm) both ask for amiable with the Gem Choppers (255).
-- npc_faction 3331 belongs to Watchman_Dexlin (npc 13112) alone. Its four kill hits (255, 333, 288, 322 at -30)
-- are unchanged.

UPDATE npc_faction SET primaryfaction = 255 WHERE id = 3331;

-- akanon-63025c: spawn2 9850 (bridge tower, spawn group 12149: Bilbis_Briar 13075 and Watchman_Dexlin 13112,
-- 50/50) has no condition, so whichever wins stays until killed. Condition 1 of northkarana (named
-- northkarana_NightMobs, but it is the day one) is set to 1 by spawn event 320 at hour 7 and to 0 by event 319
-- at hour 21, with onchange 2 (depop and repop: server/zone/spawn2.cpp:622). The server counts hours from 1, so
-- the spot is filled from 6 AM to 8 PM with a fresh 50/50 roll each morning, as the wiki has it. Dexlin's
-- "I shall depart when next my sun dial points to eight" now holds.

UPDATE spawn2 SET _condition = 1, cond_value = 1 WHERE id = 9850;

-- a_tiny_skeleton (13118) stats to the P99 wiki page A_tiny_skeleton (not an audit finding; asked for on 2026-12-19).
-- Was: hp 790, AC 46, damage 5-30. Wiki: HP 375, AC 66, damage per hit 1-34. Level, class, see invis, KOS faction
-- and loot already match. Only Watchman_Dexlin.lua spawns 13118 (no spawn2 uses it); it is the only a_tiny_skeleton.
-- npc_types is read when the zone boots, like the rest.

UPDATE npc_types SET hp = 375, AC = 66, mindmg = 1, maxdmg = 34 WHERE id = 13118;

-- Check
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 3331;
SELECT id, spawngroupID, zone, _condition, cond_value FROM spawn2 WHERE id = 9850;
SELECT id, name, level, hp, AC, mindmg, maxdmg FROM npc_types WHERE id = 13118;
