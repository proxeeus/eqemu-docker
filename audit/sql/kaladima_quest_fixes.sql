-- South Kaladim (kaladima): the database half of the quest fixes. RUN on the live database 2027-01-01.
--
-- 1. Eye of Stormhammer, finding kaladima-25fb9e: Slaythe (33146, Misty Thicket) always drops the Froglok Leg 12192 that Bronin wants.
--    He has no loot now. The wiki and P2002 both have the leg at 100%.
-- 2. Eye of Stormhammer, finding kaladima-f4ffcb: the two Emerald Shards combine in the Cracked Emerald 17927 into the Eye 13321. It can't
--    fail and uses up the Cracked Emerald, as in P2002.
-- 3. Fresh Baked Muffins, finding kaladima-839613: ten baked muffins in the Muffin Crate 17881 make a Full Muffin Crate 1839. It can't fail
--    and uses up the crate ("seal them in").
-- 4. Fresh Baked Muffins, finding kaladima-9e5d79: baking now makes Muffin 13487 instead of 13014, the one merchants sell for 7 copper. The wiki
--    says that the two look the same and that only baked ones fit the crate. That 13487 is the baked one is an inference: same name and icon,
--    and no merchant who exists sells it. Muffins baked before this are 13014 and don't fit. Pandos and Guard Wenbie only take 13014,
--    which the wiki calls the quests for bought muffins.
-- 5. Gretta's Baking Supplies, finding kaladima-b854fc: Gretta Mottle (60000) is at the bakery from 7 to 21, Buggle Palkin (60084) from 21 to 7.
--    Now it is 50/50 at each spawn. The zone's own conditions do it: condition 1 is on by day and condition 2 by night, although
--    their names say the opposite. The wiki has 6 and 20 o'clock. Buggle gets a spawn point of his own on the same spot.
-- 6. Blyle Bundin's Head, findings kaladima-dc6d31 and kaladima-5a7e46: Blyle Bundin (68226) spawns in Butcherblock at the wiki's spot and
--    walks between the wiki's four places: docks, guardpost, halfway, bandit camp and back. 45 s pauses and 570 s respawn are P2002's.
--    Heights are the ground from the zone map plus 3, as the guards there have. He always drops the head and the axe, as in P2002.
--    His old script butcher/Blyle_Bundin.pl, which made him roam at random, is removed in the quests repository.
--
-- Safe to run twice: a second run changes 0 rows.
--
-- Afterwards: restart the zones kaladima, misty and butcher. Recipes work at once.

-- Before
SELECT id, name, loottable_id FROM npc_types WHERE id = 33146; -- Slaythe, 0
SELECT recipe_id, item_id, successcount FROM tradeskill_recipe_entries WHERE recipe_id = 1048 AND successcount > 0; -- 13014 x6, 13437 x1
SELECT COUNT(*) AS crate_or_eye_recipes FROM tradeskill_recipe_entries WHERE item_id IN (1839, 13321, 17881, 17927); -- 0
SELECT s.id, s.x, s.y, s.z, s.heading, s._condition, e.npcID, e.chance FROM spawn2 s JOIN spawnentry e ON e.spawngroupID = s.spawngroupID
WHERE e.npcID IN (60000, 60084); -- 2 rows, both spawn2 15592 with condition 0 and chance 50
SELECT cond_id, next_hour, action, argument, enabled FROM spawn_events WHERE zone = 'kaladima' ORDER BY cond_id, next_hour; -- 1: on at 7, off at 21; 2: off at 7, on at 21

-- 1. Slaythe's loot
INSERT INTO lootdrop (name) SELECT 'misty_slaythe_froglok_leg' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'misty_slaythe_froglok_leg');
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'misty_slaythe_froglok_leg');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 12192, 1, 0, 100);
SELECT ROW_COUNT() AS froglok_leg; -- 1
INSERT INTO loottable (name) SELECT 'misty_Slaythe' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable WHERE name = 'misty_Slaythe');
SET @lt = (SELECT MIN(id) FROM loottable WHERE name = 'misty_Slaythe');
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (@lt, @ld, 1, 1, 1, 100);
UPDATE npc_types SET loottable_id = @lt WHERE id = 33146 AND name = 'Slaythe' AND loottable_id = 0;
SELECT ROW_COUNT() AS slaythe_loot; -- 1

-- 2. The Eye of Stormhammer
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, enabled)
SELECT 'Eye of Stormhammer', 75, 0, 0, 1, 1, 1 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 13321 AND successcount > 0);
SELECT ROW_COUNT() AS eye_recipe; -- 1
SET @eye = (SELECT MAX(id) FROM tradeskill_recipe WHERE name = 'Eye of Stormhammer');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @eye, v.item_id, v.made, 0, v.needed, 0, v.container FROM (
	SELECT 17927 AS item_id, 0 AS made, 0 AS needed, 1 AS container	-- Cracked Emerald
	UNION ALL SELECT 13322, 0, 1, 0	-- Emerald Shard, from Faldor Hendrys
	UNION ALL SELECT 13323, 0, 1, 0	-- Emerald Shard, from High Keep
	UNION ALL SELECT 13321, 1, 0, 0	-- Eye of Stormhammer
) v WHERE @eye IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @eye);
SELECT ROW_COUNT() AS eye_entries; -- 4

-- 3. The Full Muffin Crate
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, enabled)
SELECT 'Full Muffin Crate', 75, 0, 0, 1, 1, 1 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 1839 AND successcount > 0);
SELECT ROW_COUNT() AS crate_recipe; -- 1
SET @crate = (SELECT MAX(id) FROM tradeskill_recipe WHERE name = 'Full Muffin Crate');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @crate, v.item_id, v.made, 0, v.needed, 0, v.container FROM (
	SELECT 17881 AS item_id, 0 AS made, 0 AS needed, 1 AS container	-- Muffin Crate
	UNION ALL SELECT 13487, 0, 10, 0	-- Muffin, baked
	UNION ALL SELECT 1839, 1, 0, 0	-- Full Muffin Crate
) v WHERE @crate IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @crate);
SELECT ROW_COUNT() AS crate_entries; -- 3

-- 4. Baked muffins
UPDATE tradeskill_recipe_entries SET item_id = 13487 WHERE recipe_id = 1048 AND item_id = 13014 AND successcount = 6;
SELECT ROW_COUNT() AS baked_muffin; -- 1

-- 5. Gretta by day, Buggle by night. These tables are MyISAM and can't be rolled back, so they come last.
INSERT INTO spawngroup (name) SELECT 'kaladima_buggle_night' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM spawngroup WHERE name = 'kaladima_buggle_night');
SET @sg = (SELECT id FROM spawngroup WHERE name = 'kaladima_buggle_night');
INSERT INTO spawnentry (spawngroupID, npcID, chance) SELECT @sg, 60084, 100 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM spawnentry WHERE spawngroupID = @sg);
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid, _condition, cond_value)
SELECT @sg, zone, version, x, y, z, heading, respawntime, variance, pathgrid, 2, 1 FROM spawn2 s
WHERE s.id = 15592 AND s.zone = 'kaladima' AND NOT EXISTS (SELECT 1 FROM spawn2 b WHERE b.spawngroupID = @sg);
SELECT ROW_COUNT() AS buggle_spawn; -- 1
DELETE FROM spawnentry WHERE spawngroupID = 59013 AND npcID = 60084;
SELECT ROW_COUNT() AS buggle_removed; -- 1
UPDATE spawnentry SET chance = 100 WHERE spawngroupID = 59013 AND npcID = 60000 AND chance = 50;
SELECT ROW_COUNT() AS gretta_alone; -- 1
UPDATE spawn2 SET _condition = 1, cond_value = 1 WHERE id = 15592 AND zone = 'kaladima' AND _condition = 0;
SELECT ROW_COUNT() AS gretta_by_day; -- 1

-- 6. Blyle Bundin. spawngroup, spawnentry, spawn2, grid and grid_entries are MyISAM too.
UPDATE loottable_entries SET probability = 100 WHERE loottable_id = 12165 AND lootdrop_id IN (48657, 48660) AND probability < 100;
SELECT ROW_COUNT() AS blyle_loot; -- 2
INSERT INTO spawngroup (name) SELECT 'butcher_blyle_bundin' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM spawngroup WHERE name = 'butcher_blyle_bundin');
SET @bg = (SELECT id FROM spawngroup WHERE name = 'butcher_blyle_bundin');
SET @grid = COALESCE((SELECT MAX(pathgrid) FROM spawn2 WHERE spawngroupID = @bg), (SELECT MAX(id) + 1 FROM grid WHERE zoneid = 68));
INSERT INTO grid (id, zoneid, type, type2) SELECT @grid, 68, 3, 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM grid WHERE id = @grid AND zoneid = 68); -- 3: back and forth, 1: full pauses
INSERT INTO grid_entries (gridid, zoneid, number, x, y, z, heading, pause)
SELECT @grid, 68, v.number, v.x, v.y, v.z, -1, 45 FROM (
	SELECT 1 AS number, 2039 AS x, 1272 AS y, -0.2 AS z	-- the docks
	UNION ALL SELECT 2, 2441, 17, -0.4	-- the guardpost he left
	UNION ALL SELECT 3, 2042, 120, -0.4	-- halfway
	UNION ALL SELECT 4, 1765, 115, -0.4	-- above the bandit camp
) v WHERE NOT EXISTS (SELECT 1 FROM grid_entries WHERE gridid = @grid AND zoneid = 68);
SELECT ROW_COUNT() AS blyle_route; -- 4
INSERT INTO spawnentry (spawngroupID, npcID, chance) SELECT @bg, 68226, 100 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM spawnentry WHERE spawngroupID = @bg);
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid)
SELECT @bg, 'butcher', 0, 2476, 165, 2.6, 252.9, 570, 0, @grid FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM spawn2 WHERE spawngroupID = @bg);
SELECT ROW_COUNT() AS blyle_spawn; -- 1

-- After
SELECT n.name, e.probability, e.mindrop, i.item_id, i.chance FROM npc_types n JOIN loottable_entries e ON e.loottable_id = n.loottable_id
JOIN lootdrop_entries i ON i.lootdrop_id = e.lootdrop_id WHERE n.id = 33146; -- 1 row: Slaythe, 100, 1, 12192, 100
SELECT r.id, r.name, r.nofail, r.replace_container, e.item_id, e.componentcount, e.successcount, e.iscontainer FROM tradeskill_recipe r
JOIN tradeskill_recipe_entries e ON e.recipe_id = r.id WHERE r.name IN ('Eye of Stormhammer', 'Full Muffin Crate') ORDER BY r.id, e.id; -- 4 + 3 rows
SELECT recipe_id, item_id, successcount FROM tradeskill_recipe_entries WHERE recipe_id = 1048 AND successcount > 0; -- 13487 x6, 13437 x1
SELECT s.id, s.x, s.y, s.z, s.heading, s._condition, e.npcID, e.chance FROM spawn2 s JOIN spawnentry e ON e.spawngroupID = s.spawngroupID
WHERE e.npcID IN (60000, 60084); -- 15592: condition 1, 60000, 100; the new one: condition 2, 60084, 100

SELECT s.id, s.zone, s.x, s.y, s.z, s.respawntime, s.pathgrid, e.npcID, g.number, g.x, g.y, g.z, g.pause FROM spawn2 s JOIN spawnentry e ON e.spawngroupID = s.spawngroupID
JOIN grid_entries g ON g.gridid = s.pathgrid AND g.zoneid = 68 WHERE e.npcID = 68226 ORDER BY g.number; -- 4 rows
SELECT lootdrop_id, probability FROM loottable_entries WHERE loottable_id = 12165; -- 100, 100

-- To undo (then restart kaladima, misty and butcher):
-- UPDATE npc_types SET loottable_id = 0 WHERE id = 33146;
-- DELETE e FROM loottable_entries e JOIN loottable t ON t.id = e.loottable_id WHERE t.name = 'misty_Slaythe';
-- DELETE FROM loottable WHERE name = 'misty_Slaythe';
-- DELETE e FROM lootdrop_entries e JOIN lootdrop d ON d.id = e.lootdrop_id WHERE d.name = 'misty_slaythe_froglok_leg';
-- DELETE FROM lootdrop WHERE name = 'misty_slaythe_froglok_leg';
-- DELETE e FROM tradeskill_recipe_entries e JOIN tradeskill_recipe r ON r.id = e.recipe_id WHERE r.name IN ('Eye of Stormhammer', 'Full Muffin Crate');
-- DELETE FROM tradeskill_recipe WHERE name IN ('Eye of Stormhammer', 'Full Muffin Crate');
-- UPDATE tradeskill_recipe_entries SET item_id = 13014 WHERE recipe_id = 1048 AND item_id = 13487 AND successcount = 6;
-- DELETE s FROM spawn2 s JOIN spawngroup g ON g.id = s.spawngroupID WHERE g.name = 'kaladima_buggle_night';
-- DELETE e FROM spawnentry e JOIN spawngroup g ON g.id = e.spawngroupID WHERE g.name = 'kaladima_buggle_night';
-- DELETE FROM spawngroup WHERE name = 'kaladima_buggle_night';
-- INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (59013, 60084, 50);
-- UPDATE spawnentry SET chance = 50 WHERE spawngroupID = 59013 AND npcID = 60000;
-- UPDATE spawn2 SET _condition = 0 WHERE id = 15592;
-- UPDATE loottable_entries SET probability = 22 WHERE loottable_id = 12165 AND lootdrop_id = 48657;
-- UPDATE loottable_entries SET probability = 44 WHERE loottable_id = 12165 AND lootdrop_id = 48660;
-- DELETE e FROM grid_entries e JOIN spawn2 s ON s.pathgrid = e.gridid JOIN spawngroup g ON g.id = s.spawngroupID WHERE e.zoneid = 68 AND g.name = 'butcher_blyle_bundin';
-- DELETE r FROM grid r JOIN spawn2 s ON s.pathgrid = r.id JOIN spawngroup g ON g.id = s.spawngroupID WHERE r.zoneid = 68 AND g.name = 'butcher_blyle_bundin';
-- DELETE s FROM spawn2 s JOIN spawngroup g ON g.id = s.spawngroupID WHERE g.name = 'butcher_blyle_bundin';
-- DELETE e FROM spawnentry e JOIN spawngroup g ON g.id = e.spawngroupID WHERE g.name = 'butcher_blyle_bundin';
-- DELETE FROM spawngroup WHERE name = 'butcher_blyle_bundin';
