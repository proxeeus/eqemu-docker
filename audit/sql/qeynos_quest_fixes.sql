-- South Qeynos (qeynos): the database half of the quest fixes. RUN on the live database 2027-01-01.
--
-- 1. Cheslin's Illusion Cards, finding qeynos-98947c: Guard Cheslin (spawn2 8364, Qeynos Hills) walks a patrol again. Now he stands still, so he never
--    drops his cards. The patrol is P2002's grid 15. Its 14 points fit the numbers in his script, and the four places where a card falls
--    are the wiki's. Every point was checked against the zone map: all stand 3 to 4 units above the ground, as his spawn point does.
-- 2. Custom Naliedin Lute, finding qeynos-b14de9: Ghul Rustem sells the Unfinished Lute Body 13775 (wiki and P2002).
-- 3. Drosco, finding qeynos-e2aa3f: killing Drosco changes the five factions of the wiki. The amounts are a choice: the wiki has none.
-- 4. Holy Armor Scroll, finding qeynos-30fdc5: 4 Fire Beetle Eyes and 4 Kerra Isle Beetle Eyes fill the Beetle Eye Chest.
-- 5. Steel Warrior Initiation, finding qeynos-747df0: 5 Bat Wings and 5 Snake Scales fill the Arena Sack.
-- 6. Taxes, finding qeynos-738eb8: the ten tax payments fill the Tax Collection Box.
-- 7. The Donations, findings qeynos-8da5e7 and qeynos-72f1d7: the six donations fill the Chest of Faith.
--    4 to 7 can't fail and use up the container, like the Box of Bones (recipe 9680). P2002 has the same recipes.
-- 8. The Painting, finding qeynos-4791a5: the Boat Beacon is made in a forge, trivial 70 (wiki; P2002 has 87). It can fail.
-- 9. Steel Warrior Initiation, findings qeynos-6d494f and qeynos-bdc963: the final test is a young lion instead of a harmless half elf called
--    Aspen (npc 1303, which only this quest spawns). It always drops the Arena Lion Skin 13398 and attacks on sight (wiki). Level 5 and
--    103 hp stay as they are; looks, damage, stats and resists are those of a_young_plains_lion 12035. P2002's lion is harder: level 8,
--    178 hp, damage 1-18.
--
-- Safe to run twice: a second run changes 0 rows.
--
-- Afterwards: restart the zones qeynos, qeytoqrg and qcat. Recipes work at once.

-- Before
SELECT id, pathgrid FROM spawn2 WHERE id = 8364; -- 0
SELECT MAX(id) AS last_grid FROM grid WHERE zoneid = 4; -- 103
SELECT slot, item FROM merchantlist WHERE merchantid = 500060 ORDER BY slot; -- 6 rows, slots 1 to 6, no 13775
SELECT COUNT(*) AS drosco_rows FROM npc_faction_entries WHERE npc_faction_id = 19983; -- 0
SELECT COUNT(*) AS recipes FROM tradeskill_recipe_entries WHERE item_id IN (13395, 13399, 13181, 13289, 13818); -- 0
SELECT id, name, race, level, hp, mindmg, maxdmg, loottable_id, npc_faction_id FROM npc_types WHERE id IN (1303, 12035); -- Aspen, race 7; a_young_plains_lion, race 50

-- 1. Cheslin's patrol. Only when he has none yet.
SET @g = (SELECT MAX(id) + 1 FROM grid WHERE zoneid = 4);
SET @todo = (SELECT COUNT(*) FROM spawn2 WHERE id = 8364 AND zone = 'qeytoqrg' AND pathgrid = 0);
INSERT INTO grid (id, zoneid, type, type2) SELECT @g, 4, 0, 0 FROM DUAL WHERE @todo = 1;
SELECT ROW_COUNT() AS cheslin_grid; -- 1
INSERT INTO grid_entries (gridid, zoneid, number, x, y, z, heading, pause)
SELECT @g, 4, v.number, v.x, v.y, v.z, -1, v.pause FROM (
	SELECT 1 AS number, -873 AS x, 1037 AS y, 34.3387 AS z, 300 AS pause	-- the start, at the guards
	UNION ALL SELECT 2, -854.604, 1048.96, 35.5963, 0	-- says goodbye to his fellow guards
	UNION ALL SELECT 3, -750.734, 1081.14, 0.388204, 0
	UNION ALL SELECT 4, -165, 1789, 115.883, 2	-- drops Library of Erudin
	UNION ALL SELECT 5, -942, 3392, -3.79207, 2	-- drops Ebon Lotus
	UNION ALL SELECT 6, -437.55, 3736.95, 3.48776, 0
	UNION ALL SELECT 7, 584.644, 4835.88, 5.81859, 0
	UNION ALL SELECT 8, 646, 4892, 16.3563, 2	-- drops Diamond Vale
	UNION ALL SELECT 9, 448.379, 4757.93, 23.4618, 0
	UNION ALL SELECT 10, -745, 1069, 0.336888, 2	-- drops Chrono Cyclone
	UNION ALL SELECT 11, -745, 1050, 0.336888, 45
	UNION ALL SELECT 12, -745, 1050, 0.336888, 45	-- asks for his cards
	UNION ALL SELECT 13, -853, 1049, 35.4865, 0
	UNION ALL SELECT 14, -873, 1037, 34.3387, 0
) v WHERE @todo = 1;
SELECT ROW_COUNT() AS cheslin_points; -- 14
UPDATE spawn2 SET pathgrid = @g WHERE id = 8364 AND zone = 'qeytoqrg' AND pathgrid = 0;
SELECT ROW_COUNT() AS cheslin_walks; -- 1

-- 2. Ghul Rustem's lute body, in the next free slot
INSERT INTO merchantlist (merchantid, slot, item, faction_required)
SELECT 500060, MAX(slot) + 1, 13775, -1100 FROM merchantlist WHERE merchantid = 500060
HAVING NOT EXISTS (SELECT 1 FROM merchantlist WHERE merchantid = 500060 AND item = 13775);
SELECT ROW_COUNT() AS lute_body; -- 1

-- 3. Drosco's factions
INSERT IGNORE INTO npc_faction_entries (npc_faction_id, faction_id, value, npc_value, temp) VALUES
	(19983, 221, -30, 0, 0),	-- Bloodsabers
	(19983, 230, -30, 0, 0),	-- Corrupt Qeynos Guards
	(19983, 296, -30, 0, 0),	-- Opal Darkbriar
	(19983, 262, 1, 0, 0),	-- Guards of Qeynos
	(19983, 341, 1, 0, 0);	-- Priests of Life
SELECT ROW_COUNT() AS drosco_factions; -- 5

-- 4. Beetle Eye Chest
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, enabled)
SELECT 'Beetle Eye Chest', 75, 0, 0, 1, 1, 1 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 13395 AND successcount > 0);
SELECT ROW_COUNT() AS beetle_chest_recipe; -- 1
SET @r = (SELECT MAX(id) FROM tradeskill_recipe WHERE name = 'Beetle Eye Chest' AND tradeskill = 75);
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.made, 0, v.needed, 0, v.container FROM (
	SELECT 17934 AS item_id, 0 AS made, 0 AS needed, 1 AS container	-- Beetle Eye Chest (container)
	UNION ALL SELECT 10307, 0, 4, 0	-- Fire Beetle Eye
	UNION ALL SELECT 13997, 0, 4, 0	-- Kerra Isle Beetle Eye
	UNION ALL SELECT 13395, 1, 0, 0	-- Beetle Eye Chest (full)
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS beetle_chest_entries; -- 4

-- 5. Full Arena Sack
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, enabled)
SELECT 'Full Arena Sack', 75, 0, 0, 1, 1, 1 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 13399 AND successcount > 0);
SELECT ROW_COUNT() AS arena_sack_recipe; -- 1
SET @r = (SELECT MAX(id) FROM tradeskill_recipe WHERE name = 'Full Arena Sack' AND tradeskill = 75);
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.made, 0, v.needed, 0, v.container FROM (
	SELECT 17935 AS item_id, 0 AS made, 0 AS needed, 1 AS container	-- Empty Arena Sack
	UNION ALL SELECT 13068, 0, 5, 0	-- Bat Wing
	UNION ALL SELECT 13070, 0, 5, 0	-- Snake Scales
	UNION ALL SELECT 13399, 1, 0, 0	-- Full Arena Sack
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS arena_sack_entries; -- 4

-- 6. Full Tax Collection Box
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, enabled)
SELECT 'Full Tax Collection Box', 75, 0, 0, 1, 1, 1 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 13181 AND successcount > 0);
SELECT ROW_COUNT() AS tax_box_recipe; -- 1
SET @r = (SELECT MAX(id) FROM tradeskill_recipe WHERE name = 'Full Tax Collection Box' AND tradeskill = 75);
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.made, 0, v.needed, 0, v.container FROM (
	SELECT 17012 AS item_id, 0 AS made, 0 AS needed, 1 AS container	-- Tax Collection Box
	UNION ALL SELECT 13170, 0, 1, 0	-- Firepride's Tax Payment
	UNION ALL SELECT 13171, 0, 1, 0	-- Sedder's Tax Payment
	UNION ALL SELECT 13172, 0, 1, 0	-- Galliway's Tax Payment
	UNION ALL SELECT 13173, 0, 1, 0	-- Tallaherd's Tax Payment
	UNION ALL SELECT 13174, 0, 1, 0	-- Sayer's Tax Payment
	UNION ALL SELECT 13175, 0, 1, 0	-- Semhart's Tax Payment
	UNION ALL SELECT 13176, 0, 1, 0	-- Huntlan's Tax Payment
	UNION ALL SELECT 13177, 0, 1, 0	-- Rohand's Tax Payment
	UNION ALL SELECT 13178, 0, 1, 0	-- Ranamer's Tax Payment
	UNION ALL SELECT 13179, 0, 1, 0	-- Tassen's Tax Payment
	UNION ALL SELECT 13181, 1, 0, 0	-- Full Tax Collection Box
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS tax_box_entries; -- 12

-- 7. Chest of Faith
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, enabled)
SELECT 'Chest of Faith', 75, 0, 0, 1, 1, 1 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 13289 AND successcount > 0);
SELECT ROW_COUNT() AS chest_of_faith_recipe; -- 1
SET @r = (SELECT MAX(id) FROM tradeskill_recipe WHERE name = 'Chest of Faith' AND tradeskill = 75);
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.made, 0, v.needed, 0, v.container FROM (
	SELECT 17925 AS item_id, 0 AS made, 0 AS needed, 1 AS container	-- Chest of Faith (container)
	UNION ALL SELECT 13290, 0, 1, 0	-- Donation
	UNION ALL SELECT 13291, 0, 1, 0	-- Donation
	UNION ALL SELECT 13292, 0, 1, 0	-- Donation
	UNION ALL SELECT 13293, 0, 1, 0	-- Donation
	UNION ALL SELECT 13294, 0, 1, 0	-- Donation
	UNION ALL SELECT 13295, 0, 1, 0	-- Donation
	UNION ALL SELECT 13289, 1, 0, 0	-- Chest of Faith (full)
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS chest_of_faith_entries; -- 8

-- 8. Boat Beacon
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, enabled)
SELECT 'Boat Beacon', 63, 0, 70, 0, 0, 1 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 13818 AND successcount > 0);
SELECT ROW_COUNT() AS boat_beacon_recipe; -- 1
SET @r = (SELECT MAX(id) FROM tradeskill_recipe WHERE name = 'Boat Beacon' AND tradeskill = 63);
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.made, 0, v.needed, 0, v.container FROM (
	SELECT 12145 AS item_id, 0 AS made, 1 AS needed, 0 AS container	-- Beacon Mount
	UNION ALL SELECT 10400, 0, 1, 0	-- Greater Lightstone
	UNION ALL SELECT 13819, 0, 1, 0	-- Metal Disk
	UNION ALL SELECT 10004, 0, 1, 0	-- Copper Band
	UNION ALL SELECT 13818, 1, 0, 0	-- Boat Beacon
	UNION ALL SELECT 17, 0, 0, 1	-- forge
	UNION ALL SELECT 32, 0, 0, 1	-- forge
	UNION ALL SELECT 33, 0, 0, 1	-- forge
	UNION ALL SELECT 34, 0, 0, 1	-- forge
	UNION ALL SELECT 48, 0, 0, 1	-- forge
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS boat_beacon_entries; -- 10

-- 9. The arena lion
INSERT INTO lootdrop (name) SELECT 'qeynos_arena_lion_skin' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'qeynos_arena_lion_skin');
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'qeynos_arena_lion_skin');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 13398, 1, 0, 100);
SELECT ROW_COUNT() AS lion_skin; -- 1
INSERT INTO loottable (name) SELECT 'qeynos_arena_lion' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable WHERE name = 'qeynos_arena_lion');
SET @lt = (SELECT MIN(id) FROM loottable WHERE name = 'qeynos_arena_lion');
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (@lt, @ld, 1, 1, 1, 100);
UPDATE npc_types a JOIN npc_types l ON l.id = 12035 AND l.name = 'a_young_plains_lion'
SET a.name = 'a_young_lion', a.race = l.race, a.gender = l.gender, a.size = l.size, a.bodytype = l.bodytype, a.face = l.face,
	a.mindmg = l.mindmg, a.maxdmg = l.maxdmg, a.Accuracy = l.Accuracy,
	a.MR = l.MR, a.CR = l.CR, a.DR = l.DR, a.FR = l.FR, a.PR = l.PR,
	a.STR = l.STR, a.STA = l.STA, a.DEX = l.DEX, a.AGI = l.AGI, a._INT = l._INT, a.WIS = l.WIS, a.CHA = l.CHA,
	a.see_invis = l.see_invis, a.see_hide = l.see_hide, a.see_improved_hide = l.see_improved_hide, a.findable = l.findable,
	a.loottable_id = @lt, a.npc_faction_id = 19471 -- KOS
WHERE a.id = 1303 AND a.name = 'Aspen';
SELECT ROW_COUNT() AS arena_lion; -- 1
