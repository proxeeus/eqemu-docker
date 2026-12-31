-- North Qeynos (qeynos2): the database half of the quest fixes. Run on the live DB on 2026-12-31.
--
-- 1. Tomer's Rescue, findings qeynos2-403578 and 1bd5ec
--    Perl only gets the quest globals for NPCs with qglobal 1. Tomer (2030) and Seta (2086) have 0, so Seta never confirms the rescue and
--    Tomer never takes his pack back.
-- 2. Recharge Prayer Beads, finding qeynos2-3701c4, and with it Blessed Oil, qey2hh1-fcda31 and bfe5e3
--    Tyokan (2004) and Whysia (2111) share a spot by a 50% roll, and the winner stays until killed. Now he is there by day and she by
--    night, as both of them say. In qeynos2 condition 1 is on from 7:00 to 21:00 and condition 2 from 21:00 to 7:00, whatever their names
--    say. Tyokan keeps spawn point 15103, Whysia gets a copy of it.
-- 3. Plaguebringer Proof, finding qeynos2-aaaecb
--    Tovax Vmar drops the letter at number 59 of grid 26 in Qeynos Hills. The grid is random among its 80 points (type 2), so he would
--    reach that one on about one night in five. Type 0 walks them in order, as the wiki describes ("one of his pathing rotations", "the 2nd
--    stop at the tree"). He is there about 17 minutes after he appears, at about 2:40 at night. A night is 30 minutes. No other spawn point
--    uses this grid.
--
-- spawn2, spawngroup, spawnentry and grid are MyISAM: a transaction doesn't cover them, so there is none here. Every statement checks for
-- itself whether it still has something to do, so the file is safe to run twice: a second run changes 0 rows. If the first run shows
-- another number than the comment behind it, stop and look at the live rows first.
--
-- Afterwards: restart the zones qeynos2 and qeytoqrg.

-- Before
SELECT id, name, qglobal FROM npc_types WHERE id IN (2030, 2086); -- both 0
SELECT s.id, s._condition, s.cond_value, e.npcID, e.chance FROM spawn2 s JOIN spawnentry e ON e.spawngroupID = s.spawngroupID
WHERE e.npcID IN (2004, 2111); -- 2 rows, both spawn2 15103, condition 0, chance 50
SELECT id, zoneid, type, type2 FROM grid WHERE id = 26 AND zoneid = 4; -- type 2
SELECT id, zone, spawngroupID FROM spawn2 WHERE pathgrid = 26 AND zone = 'qeytoqrg'; -- 1 row: 8261, Tovax

-- 1. Quest globals
UPDATE npc_types SET qglobal = 1 WHERE (id = 2030 AND name = 'Tomer_Instogle' OR id = 2086 AND name = 'Seta_Bakindo') AND qglobal = 0;
SELECT ROW_COUNT() AS quest_globals; -- 2

-- 2. Whysia's own spot first, so that she is never without one
INSERT INTO spawngroup (name)
SELECT 'qeynos2_whysia_night' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM spawngroup x WHERE x.name = 'qeynos2_whysia_night');
SELECT ROW_COUNT() AS whysia_group; -- 1
SET @g = (SELECT id FROM spawngroup WHERE name = 'qeynos2_whysia_night');
INSERT IGNORE INTO spawnentry (spawngroupID, npcID, chance) SELECT @g, 2111, 100 FROM DUAL WHERE @g IS NOT NULL;
SELECT ROW_COUNT() AS whysia_entry; -- 1
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid, path_when_zone_idle, _condition, cond_value)
SELECT @g, s.zone, s.version, s.x, s.y, s.z, s.heading, s.respawntime, s.variance, s.pathgrid, s.path_when_zone_idle, 2, 1 FROM spawn2 s
WHERE s.id = 15103 AND s.zone = 'qeynos2' AND @g IS NOT NULL AND NOT EXISTS (SELECT 1 FROM spawn2 x WHERE x.spawngroupID = @g);
SELECT ROW_COUNT() AS whysia_spot; -- 1

DELETE FROM spawnentry WHERE spawngroupID = 1015 AND npcID = 2111;
SELECT ROW_COUNT() AS whysia_off_tyokans_spot; -- 1
UPDATE spawnentry SET chance = 100 WHERE spawngroupID = 1015 AND npcID = 2004 AND chance = 50;
SELECT ROW_COUNT() AS tyokan_always; -- 1
UPDATE spawn2 SET _condition = 1, cond_value = 1 WHERE id = 15103 AND zone = 'qeynos2' AND _condition = 0;
SELECT ROW_COUNT() AS tyokan_by_day; -- 1

-- 3. Tovax walks his round in order
UPDATE grid SET type = 0 WHERE id = 26 AND zoneid = 4 AND type = 2;
SELECT ROW_COUNT() AS tovax_round; -- 1

-- After
SELECT id, name, qglobal FROM npc_types WHERE id IN (2030, 2086); -- both 1
SELECT n.name, e.chance, s.id, s.spawngroupID, s.x, s.y, s.z, s.heading, s.respawntime, s._condition, s.cond_value FROM spawnentry e
JOIN spawn2 s ON s.spawngroupID = e.spawngroupID JOIN npc_types n ON n.id = e.npcID
WHERE e.npcID IN (2004, 2111) ORDER BY n.name; -- 2 rows, chance 100, same place: Tyokan condition 1, Whysia condition 2
SELECT id, zoneid, type, type2 FROM grid WHERE id = 26 AND zoneid = 4; -- type 0

-- To undo (then restart both zones):
-- UPDATE npc_types SET qglobal = 0 WHERE id IN (2030, 2086);
-- INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (1015, 2111, 50);
-- UPDATE spawnentry SET chance = 50 WHERE spawngroupID = 1015 AND npcID = 2004;
-- UPDATE spawn2 SET _condition = 0, cond_value = 1 WHERE id = 15103;
-- DELETE s FROM spawn2 s JOIN spawngroup g ON g.id = s.spawngroupID WHERE g.name = 'qeynos2_whysia_night';
-- DELETE e FROM spawnentry e JOIN spawngroup g ON g.id = e.spawngroupID WHERE g.name = 'qeynos2_whysia_night';
-- DELETE FROM spawngroup WHERE name = 'qeynos2_whysia_night';
-- UPDATE grid SET type = 2 WHERE id = 26 AND zoneid = 4;
