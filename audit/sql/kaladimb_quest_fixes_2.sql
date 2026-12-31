-- North Kaladim (kaladimb): a spawn point of his own for Brenthalion Aleslammer, finding kaladimb-2410c8. Run on the live database on 2026-12-31.
--
-- He held Datur Nightseer's only spot half the time, so a new paladin could find nobody to take the guild note. Datur now keeps group 66025
-- (134, 1337, grid 11) for himself. Brenthalion belongs to the newbie armor and stays: he stands in the same hall beside Gunlok Jure, at
-- 152, 1327, without a path. That place is our choice, no source has one; the zone map has the hall's floor there.
--
-- The tables are MyISAM, so there is no transaction. Safe to run twice: a second run changes 0 rows.
-- Afterwards: restart the zone kaladimb.

-- Before
SELECT spawngroupID, npcID, chance FROM spawnentry WHERE spawngroupID = 66025; -- 67004 50, 67029 50

INSERT INTO spawngroup (name)
SELECT 'kaladimb_Brenthalion' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM spawngroup x WHERE x.name = 'kaladimb_Brenthalion');
SELECT ROW_COUNT() AS brenthalion_group; -- 1
SET @g = (SELECT id FROM spawngroup WHERE name = 'kaladimb_Brenthalion');
INSERT IGNORE INTO spawnentry (spawngroupID, npcID, chance) SELECT @g, 67004, 100 FROM DUAL WHERE @g IS NOT NULL;
SELECT ROW_COUNT() AS brenthalion_entry; -- 1
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime)
SELECT @g, 'kaladimb', 0, 152, 1327, 38.5, 332, 600 FROM DUAL
WHERE @g IS NOT NULL AND NOT EXISTS (SELECT 1 FROM spawn2 x WHERE x.spawngroupID = @g);
SELECT ROW_COUNT() AS brenthalion_spot; -- 1
DELETE FROM spawnentry WHERE spawngroupID = 66025 AND npcID = 67004;
SELECT ROW_COUNT() AS off_daturs_spot; -- 1
UPDATE spawnentry SET chance = 100 WHERE spawngroupID = 66025 AND npcID = 67029 AND chance = 50;
SELECT ROW_COUNT() AS datur_always; -- 1

-- After: 2 rows, both 100
SELECT n.name, e.chance, s.x, s.y, s.z, s.heading, s.pathgrid FROM spawnentry e JOIN spawn2 s ON s.spawngroupID = e.spawngroupID
JOIN npc_types n ON n.id = e.npcID WHERE e.npcID IN (67004, 67029) ORDER BY n.name;

-- To undo (then restart the zone):
-- INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (66025, 67004, 50);
-- UPDATE spawnentry SET chance = 50 WHERE spawngroupID = 66025 AND npcID = 67029;
-- DELETE s FROM spawn2 s JOIN spawngroup g ON g.id = s.spawngroupID WHERE g.name = 'kaladimb_Brenthalion';
-- DELETE e FROM spawnentry e JOIN spawngroup g ON g.id = e.spawngroupID WHERE g.name = 'kaladimb_Brenthalion';
-- DELETE FROM spawngroup WHERE name = 'kaladimb_Brenthalion';
