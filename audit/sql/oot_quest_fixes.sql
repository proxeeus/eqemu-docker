-- Ocean of Tears (oot): Sentry Xyrin Quest. Run on the live database on 2026-12-31.
--
-- The scripts are oot/Styria_Fearnon.pl and oot/Sentry_Xyrin.lua. This is what they need from the database.
--
-- 1. Xyrin comes when a player asks Styria about her, finding oot-3f8264
--    Until now she always stood on the undead island. On the wiki and in P2002 Styria's answer makes her appear, so her standing spawn
--    point 224058 goes, with its spawn group 241951, which nothing else uses. The script puts her where P2002 does, on the ridge at
--    (-7332, -612, 1).
-- 2. Her own path, findings oot-cc09fe and oot-c95ace
--    Grid 62 was hers in P2002 and is the boat's route here. It is not touched. The new grid 88 has P2002's points without the first one,
--    where she already stands: from the ridge up to the spectres, 516 units. The walk map connects them all. She waits at the top until
--    her six minutes are over.
-- 3. She fights the undead, findings oot-c95ace and oot-cbe357
--    oot-cbe357 is a cosmetic finding, but without it there is no fight: she would stand among the spectres for six minutes and nobody
--    would touch her. On the wiki she fights gargoyles, skeletons and spectres, and dies if nobody helps.
--    She joins Priests of Marr, as in P2002, and attacks General KOS (skeletons and spectres) and Agents of Mistmoore (the gargoyle).
--    What a player loses for killing her (Priests of Marr -30, Knights of Truth -10, Freeport Militia +10) is from the wiki.
--    Side effect: she now also attacks players whom Priests of Marr hate on sight, as the sentries in Freeport do.
--
-- grid, grid_entries and the spawn tables are MyISAM: a transaction doesn't cover them, so there is none here. Every statement checks for
-- itself whether it still has something to do, so the file is safe to run twice: a second run changes 0 rows. If the first run shows
-- another number than the comment behind it, stop and look at the live rows first.
--
-- Afterwards: restart the zone oot.

-- Before
SELECT id, spawngroupID, zone, x, y, z, respawntime FROM spawn2 WHERE id = 224058 OR spawngroupID = 241951; -- 1 row: 224058, 241951, oot
SELECT spawngroupID, npcID, chance FROM spawnentry WHERE spawngroupID = 241951; -- 1 row: 69132, 100
SELECT id, name FROM spawngroup WHERE id = 241951; -- oot_241951
SELECT (SELECT COUNT(*) FROM grid WHERE id = 88 AND zoneid = 69) + (SELECT COUNT(*) FROM grid_entries WHERE gridid = 88 AND zoneid = 69) AS grid_88; -- 0
SELECT id, name, npc_aggro, npc_faction_id FROM npc_types WHERE id = 69132 OR npc_faction_id = 10737; -- 1 row: Sentry_Xyrin, 0, 10737
SELECT f.id, f.name, f.primaryfaction, COUNT(e.faction_id) AS hits FROM npc_faction f LEFT JOIN npc_faction_entries e ON e.npc_faction_id = f.id
WHERE f.id = 10737 GROUP BY f.id, f.name, f.primaryfaction; -- Sentry_Xyrin, 0, 0

-- 1. No standing Xyrin
DELETE FROM spawn2 WHERE id = 224058 AND zone = 'oot' AND spawngroupID = 241951;
SELECT ROW_COUNT() AS spawn_point; -- 1
DELETE FROM spawnentry WHERE spawngroupID = 241951 AND npcID = 69132 AND NOT EXISTS (SELECT 1 FROM spawn2 s WHERE s.spawngroupID = 241951);
SELECT ROW_COUNT() AS spawn_entry; -- 1
DELETE FROM spawngroup WHERE id = 241951 AND name = 'oot_241951' AND NOT EXISTS (SELECT 1 FROM spawn2 s WHERE s.spawngroupID = 241951);
SELECT ROW_COUNT() AS spawn_group; -- 1

-- 2. Her path. Type 3: up and back. type2 1: she waits the full pause.
INSERT INTO grid (id, zoneid, type, type2) SELECT 88, 69, 3, 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM grid x WHERE x.id = 88 AND x.zoneid = 69);
SELECT ROW_COUNT() AS path; -- 1
INSERT INTO grid_entries (gridid, zoneid, number, x, y, z, heading, pause)
SELECT v.* FROM (SELECT 88 AS g, 69 AS zid, 1 AS n, -7219 AS x, -687 AS y, 82 AS z, -1 AS h, 0 AS p
	UNION ALL SELECT 88, 69, 2, -7105, -775, 50, -1, 0
	UNION ALL SELECT 88, 69, 3, -6963, -886, 139, -1, 360) v
WHERE NOT EXISTS (SELECT 1 FROM grid_entries e WHERE e.gridid = 88 AND e.zoneid = 69);
SELECT ROW_COUNT() AS path_points; -- 3

-- 3. Her fight
UPDATE npc_types SET npc_aggro = 1 WHERE id = 69132 AND name = 'Sentry_Xyrin' AND npc_aggro = 0;
SELECT ROW_COUNT() AS attacks_npcs; -- 1
UPDATE npc_faction SET primaryfaction = 362 WHERE id = 10737 AND name = 'Sentry_Xyrin' AND primaryfaction = 0;
SELECT ROW_COUNT() AS priests_of_marr; -- 1
INSERT INTO npc_faction_entries (npc_faction_id, faction_id, value, npc_value, temp)
SELECT v.* FROM (SELECT 10737 AS nf, 362 AS f, -30 AS val, 1 AS npc, 0 AS t -- Priests of Marr
	UNION ALL SELECT 10737, 281, -10, 1, 0   -- Knights of Truth
	UNION ALL SELECT 10737, 330, 10, 0, 0    -- The Freeport Militia
	UNION ALL SELECT 10737, 5015, 0, -1, 0   -- General KOS
	UNION ALL SELECT 10737, 426, 0, -1, 0) v -- Agents of Mistmoore
WHERE NOT EXISTS (SELECT 1 FROM npc_faction_entries e WHERE e.npc_faction_id = 10737);
SELECT ROW_COUNT() AS faction_hits; -- 5

-- After
SELECT COUNT(*) AS standing_xyrin FROM spawn2 s JOIN spawnentry e ON e.spawngroupID = s.spawngroupID WHERE e.npcID = 69132; -- 0
SELECT g.type, g.type2, e.number, e.x, e.y, e.z, e.pause FROM grid g JOIN grid_entries e ON e.gridid = g.id AND e.zoneid = g.zoneid
WHERE g.id = 88 AND g.zoneid = 69 ORDER BY e.number; -- 3 rows
SELECT n.npc_aggro, f.primaryfaction, e.faction_id, e.value, e.npc_value FROM npc_types n JOIN npc_faction f ON f.id = n.npc_faction_id
JOIN npc_faction_entries e ON e.npc_faction_id = f.id WHERE n.id = 69132 ORDER BY e.faction_id; -- 5 rows: 1, 362

-- To undo:
-- INSERT INTO spawngroup (id, name, delay, mindelay, despawn_timer) VALUES (241951, 'oot_241951', 0, 0, 0);
-- INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (241951, 69132, 100);
-- INSERT INTO spawn2 (id, spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid, path_when_zone_idle, _condition, cond_value)
-- VALUES (224058, 241951, 'oot', 0, -7219.212891, -760.764771, 52.650654, 414.25, 1200, 0, 0, 1, 0, 1);
-- DELETE FROM grid_entries WHERE gridid = 88 AND zoneid = 69;
-- DELETE FROM grid WHERE id = 88 AND zoneid = 69;
-- UPDATE npc_types SET npc_aggro = 0 WHERE id = 69132;
-- UPDATE npc_faction SET primaryfaction = 0 WHERE id = 10737;
-- DELETE FROM npc_faction_entries WHERE npc_faction_id = 10737;
