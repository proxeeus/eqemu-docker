-- Kithicor Forest (kithicor): the missing sources for the Ivy Etched boots and leggings. Run on the live database on 2026-12-31.
--
-- 1. Boots, finding kithicor-f169d2 (the same as soltemple-0ec6c8, Armor of Ro)
--    New recipe in Lord Searfire's Sol Cauldron 17977: Melatite 12297, two Enchanted Platinum Bars 16507, Mistmoore Granite 12306,
--    Sand of Ro 16904 and Soil of Underfoot 12282 make the Bar of Ronium 12305. No skill, no fail. The cauldron is used up: the
--    wiki's Armor of Ro page says so (the report's proposal for Kithicor kept it). P2002 has no such recipe.
-- 2. Leggings, finding kithicor-0af601 (the same as oot-b09586)
--    Wiltin Windwalker (69143), who always drops the open Quiver of Kithicor 17978, takes 10% of the spawns on the buccaneer's spot
--    on Seafury Island in the Ocean of Tears (spawn group 68015, only used by spawn2 12163, 10 minutes). Place, placeholder and 10%
--    are from the wiki. The two buccaneers go from 50% to 45% each.
--
-- Every change only touches rows that still have the old value, so it is safe to run twice: a second run changes 0 rows. If the first
-- run shows another number than the comment behind it, look at the live row first. spawnentry is MyISAM, so there is no rollback:
-- use the undo part.
--
-- Afterwards: the recipe works at once. Restart the zone oot for Wiltin.

-- Before
SELECT recipe_id, item_id FROM tradeskill_recipe_entries WHERE (item_id = 17977 AND iscontainer = 1) OR (item_id = 12305 AND successcount > 0); -- 0 rows
SELECT spawngroupID, npcID, chance FROM spawnentry WHERE spawngroupID = 68015 OR npcID = 69143; -- 69007 and 69097, both 50
SELECT id, spawngroupID, zone, x, y, z, respawntime FROM spawn2 WHERE spawngroupID = 68015; -- 1 row, 12163

-- 1. Bar of Ronium
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled, must_learn, quest)
SELECT 'Bar of Ronium', 75, 0, 0, 1, 1, 'kithicor, Ivy Etched Boots and Armor of Ro', 1, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 12305 AND successcount > 0);
SELECT ROW_COUNT() AS new_recipe; -- 1
SET @r = (SELECT MIN(id) FROM tradeskill_recipe WHERE name = 'Bar of Ronium' AND notes LIKE 'kithicor, %');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.successcount, 0, v.componentcount, 0, v.iscontainer FROM (
	SELECT 17977 AS item_id, 0 AS successcount, 0 AS componentcount, 1 AS iscontainer
	UNION ALL SELECT 12297, 0, 1, 0 UNION ALL SELECT 16507, 0, 2, 0 UNION ALL SELECT 12306, 0, 1, 0
	UNION ALL SELECT 16904, 0, 1, 0 UNION ALL SELECT 12282, 0, 1, 0 UNION ALL SELECT 12305, 1, 0, 0
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS new_entries; -- 7

-- 2. Wiltin Windwalker
UPDATE spawnentry SET chance = 45 WHERE spawngroupID = 68015 AND npcID IN (69007, 69097) AND chance = 50;
SELECT ROW_COUNT() AS buccaneers_chance; -- 2
INSERT IGNORE INTO spawnentry (spawngroupID, npcID, chance) VALUES (68015, 69143, 10);
SELECT ROW_COUNT() AS wiltin_spawn; -- 1

-- After
SELECT r.id, r.name, r.nofail, r.replace_container, e.item_id, e.componentcount, e.successcount, e.iscontainer
FROM tradeskill_recipe r JOIN tradeskill_recipe_entries e ON e.recipe_id = r.id WHERE r.name = 'Bar of Ronium' ORDER BY e.id; -- 7 rows
SELECT * FROM spawnentry WHERE spawngroupID = 68015 ORDER BY npcID; -- 45, 45, 10; other columns alike

-- To undo:
-- DELETE e FROM tradeskill_recipe_entries e JOIN tradeskill_recipe r ON r.id = e.recipe_id WHERE r.name = 'Bar of Ronium' AND r.notes LIKE 'kithicor, %';
-- DELETE FROM tradeskill_recipe WHERE name = 'Bar of Ronium' AND notes LIKE 'kithicor, %';
-- DELETE FROM spawnentry WHERE spawngroupID = 68015 AND npcID = 69143;
-- UPDATE spawnentry SET chance = 50 WHERE spawngroupID = 68015 AND npcID IN (69007, 69097);
