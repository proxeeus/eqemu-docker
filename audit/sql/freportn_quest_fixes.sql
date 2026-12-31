-- North Freeport (freportn): the database half of the quest fixes. Run on the live database on 2026-12-31 (recipes 10132, 10133 and 10134).
--
-- 1. Piranha Hunting, finding freportn-c2b5c6
--    New recipe in the Empty Fish Sack 17936: four Fresh Piranha 13871 make the Sack of Piranha 13872. The sack is used up.
-- 2. Shark Hunting, finding freportn-18f8b5
--    Two new recipes in the Empty Shark Sack 17937, both for the Sack of Sharkskins 13873: one takes two Shark Skins 13075, the other one
--    Shark Skin 13075 and one Shark Skin 13875. The two skins have the same name and the same sharks drop both; 13875 is LORE, so nobody
--    can hold two of it. The sack is used up.
--
-- The settings copy recipe 9135 (Full Pack of Sarnak Heads), another quest bag that takes four of one item. The combines are from the wiki.
-- The server counts bag slots, not stack sizes: every fish and every skin needs a slot of its own.
--
-- It only adds recipes that aren't there yet, so it is safe to run twice: a second run adds 0 rows.
--
-- Afterwards: nothing to restart for the recipes, they work at once.

-- Before: 0 rows
SELECT recipe_id, item_id FROM tradeskill_recipe_entries WHERE item_id IN (17936, 17937, 13872, 13873);

START TRANSACTION;

-- 1. Four piranha
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled, must_learn, quest)
SELECT 'Sack of Piranha', 75, 0, 0, 1, 1, 'freportn, Piranha Hunting', 1, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe WHERE notes = 'freportn, Piranha Hunting');
SELECT ROW_COUNT() AS new_recipe_piranha; -- 1
SET @r = (SELECT MIN(id) FROM tradeskill_recipe WHERE notes = 'freportn, Piranha Hunting');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.successcount, 0, v.componentcount, 0, v.iscontainer FROM (
	SELECT 17936 AS item_id, 0 AS successcount, 0 AS componentcount, 1 AS iscontainer
	UNION ALL SELECT 13871, 0, 4, 0 UNION ALL SELECT 13872, 1, 0, 0
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS new_entries_piranha; -- 3

-- 2a. Two stackable skins
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled, must_learn, quest)
SELECT 'Sack of Sharkskins', 75, 0, 0, 1, 1, 'freportn, Shark Hunting (two 13075)', 1, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe WHERE notes = 'freportn, Shark Hunting (two 13075)');
SELECT ROW_COUNT() AS new_recipe_sharkskins; -- 1
SET @r = (SELECT MIN(id) FROM tradeskill_recipe WHERE notes = 'freportn, Shark Hunting (two 13075)');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.successcount, 0, v.componentcount, 0, v.iscontainer FROM (
	SELECT 17937 AS item_id, 0 AS successcount, 0 AS componentcount, 1 AS iscontainer
	UNION ALL SELECT 13075, 0, 2, 0 UNION ALL SELECT 13873, 1, 0, 0
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS new_entries_sharkskins; -- 3

-- 2b. One of each skin
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled, must_learn, quest)
SELECT 'Sack of Sharkskins', 75, 0, 0, 1, 1, 'freportn, Shark Hunting (13075 and 13875)', 1, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe WHERE notes = 'freportn, Shark Hunting (13075 and 13875)');
SELECT ROW_COUNT() AS new_recipe_sharkskins_mixed; -- 1
SET @r = (SELECT MIN(id) FROM tradeskill_recipe WHERE notes = 'freportn, Shark Hunting (13075 and 13875)');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.successcount, 0, v.componentcount, 0, v.iscontainer FROM (
	SELECT 17937 AS item_id, 0 AS successcount, 0 AS componentcount, 1 AS iscontainer
	UNION ALL SELECT 13075, 0, 1, 0 UNION ALL SELECT 13875, 0, 1, 0 UNION ALL SELECT 13873, 1, 0, 0
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS new_entries_sharkskins_mixed; -- 4

COMMIT;

-- After: 3 recipes with 3, 3 and 4 rows
SELECT r.id, r.name, r.notes, r.nofail, r.replace_container, e.item_id, i.Name, e.componentcount, e.successcount, e.iscontainer
FROM tradeskill_recipe r JOIN tradeskill_recipe_entries e ON e.recipe_id = r.id JOIN items i ON i.id = e.item_id
WHERE r.notes LIKE 'freportn, %' ORDER BY r.id, e.id;

-- To undo:
-- DELETE e FROM tradeskill_recipe_entries e JOIN tradeskill_recipe r ON r.id = e.recipe_id
-- WHERE r.notes IN ('freportn, Piranha Hunting', 'freportn, Shark Hunting (two 13075)', 'freportn, Shark Hunting (13075 and 13875)');
-- DELETE FROM tradeskill_recipe
-- WHERE notes IN ('freportn, Piranha Hunting', 'freportn, Shark Hunting (two 13075)', 'freportn, Shark Hunting (13075 and 13875)');
