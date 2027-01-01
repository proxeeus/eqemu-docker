-- Southern Desert of Ro (sro): SQL for the open quest findings. RUN on the live database 2027-01-01. Choices made by the user on 2027-01-01.
--
-- 1. Evil Research, finding sro-1492f9: Smith Tv`ysa (35032) gets the faction of her wiki page, Dark Bargainers (236). Faction set 17008 is
--    hers alone. Her script then refuses players below indifferent. Her shop refuses players at dubious or worse, and she attacks the
--    most hated ones, like the shopkeepers in Neriak.
-- 2. Finding sro-f0c5d4: Magus Jerira (35066) leaves the zone. She offered a trip to Nedaria's Landing, which this client doesn't have, and
--    her other trips need the Adventurer's Stone (41000), which has no source. Only her spawn point goes; the NPC row stays.
--    Magus Delin (30088, Everfrost) has no spawn point, so he needs no SQL.
--
-- Safe to run twice: a second run changes 0 rows.
--
-- Afterwards: restart the zone sro.

-- Before
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 17008; -- Smith_Tv`Ysa, 0
SELECT id, name FROM npc_types WHERE npc_faction_id = 17008; -- only 35032 Smith_Tv`ysa
SELECT id, spawngroupID, zone, x, y, z FROM spawn2 WHERE id = 10829; -- 34145, sro, 1063, -1478, -23.63
SELECT spawngroupID, npcID, chance FROM spawnentry WHERE spawngroupID = 34145; -- only 35066

-- 1. Smith Tv`ysa
UPDATE npc_faction SET primaryfaction = 236 WHERE id = 17008 AND primaryfaction = 0;
SELECT ROW_COUNT() AS tvysa; -- 1

-- 2. Magus Jerira
DELETE FROM spawn2 WHERE id = 10829 AND spawngroupID = 34145 AND zone = 'sro';
SELECT ROW_COUNT() AS jerira; -- 1

-- After
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 17008; -- 236
SELECT COUNT(*) AS jerira_spawns FROM spawn2 s JOIN spawnentry e ON e.spawngroupID = s.spawngroupID WHERE e.npcID = 35066; -- 0

-- To undo
-- UPDATE npc_faction SET primaryfaction = 0 WHERE id = 17008;
-- INSERT INTO spawn2 (id, spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid, path_when_zone_idle, _condition, cond_value, animation, min_expansion, max_expansion)
-- VALUES (10829, 34145, 'sro', 0, 1063, -1478, -23.629999, 425.75, 600, 0, 0, 1, 0, 1, 0, -1, -1);
