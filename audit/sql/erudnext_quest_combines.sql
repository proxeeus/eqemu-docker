-- Erudin (erudnext): the missing combines of the Quellious Symbol Quests and The Geologist's Purloined Tools.
-- Run on the live database on 2026-12-31 (recipes 10125, 10126 and 10127).
--
-- 1. Quellious Symbol Quests, finding erudnext-83fb63
--    Two new recipes in the Small Embroidered Sack 17090: eight Odd Bone Necklaces 14581 make the Embroidered Bag of Bone Necklaces
--    14582, and eight Odd Bronze Necklaces 14584 make the Embroidered Bag of Bronze Symbols 14583. The sack is used up. P2002 has
--    the same two recipes (9754 and 9755 there).
-- 2. The Geologist's Purloined Tools, finding erudnext-407a04
--    New recipe in the Incomplete Tool Kit 17057: the Geologist's Hammer 1769 and the Magnifying Glass 1770 make Yelesom's Tools 1768.
--    The kit becomes the finished tools, so it is used up. The combine is from the wiki; P2002 doesn't have it.
--
-- It only adds recipes that aren't there yet, so it is safe to run twice: a second run adds 0 rows.
--
-- Afterwards: nothing to restart for the recipes, they work at once.

-- Before: 0 rows
SELECT recipe_id, item_id FROM tradeskill_recipe_entries WHERE item_id IN (17057, 17090) AND iscontainer = 1;

START TRANSACTION;

-- 1. The two bags of necklaces
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled, must_learn, quest)
SELECT 'Embroidered Bag of Bone Necklaces', 75, 0, 0, 1, 1, 'erudnext, Quellious Symbol Quests', 1, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 14582 AND successcount > 0);
SELECT ROW_COUNT() AS new_recipe_bone; -- 1
SET @r = (SELECT MIN(id) FROM tradeskill_recipe WHERE name = 'Embroidered Bag of Bone Necklaces');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.successcount, 0, v.componentcount, 0, v.iscontainer FROM (
	SELECT 17090 AS item_id, 0 AS successcount, 0 AS componentcount, 1 AS iscontainer
	UNION ALL SELECT 14581, 0, 8, 0 UNION ALL SELECT 14582, 1, 0, 0
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS new_entries_bone; -- 3

INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled, must_learn, quest)
SELECT 'Embroidered Bag of Bronze Symbols', 75, 0, 0, 1, 1, 'erudnext, Quellious Symbol Quests', 1, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 14583 AND successcount > 0);
SELECT ROW_COUNT() AS new_recipe_bronze; -- 1
SET @r = (SELECT MIN(id) FROM tradeskill_recipe WHERE name = 'Embroidered Bag of Bronze Symbols');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.successcount, 0, v.componentcount, 0, v.iscontainer FROM (
	SELECT 17090 AS item_id, 0 AS successcount, 0 AS componentcount, 1 AS iscontainer
	UNION ALL SELECT 14584, 0, 8, 0 UNION ALL SELECT 14583, 1, 0, 0
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS new_entries_bronze; -- 3

-- 2. Yelesom's tools
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled, must_learn, quest)
SELECT 'Yelesom''s Tools', 75, 0, 0, 1, 1, 'erudnext, The Geologist''s Purloined Tools', 1, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 1768 AND successcount > 0);
SELECT ROW_COUNT() AS new_recipe_tools; -- 1
SET @r = (SELECT MIN(id) FROM tradeskill_recipe WHERE name = 'Yelesom''s Tools');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.successcount, 0, v.componentcount, 0, v.iscontainer FROM (
	SELECT 17057 AS item_id, 0 AS successcount, 0 AS componentcount, 1 AS iscontainer
	UNION ALL SELECT 1769, 0, 1, 0 UNION ALL SELECT 1770, 0, 1, 0 UNION ALL SELECT 1768, 1, 0, 0
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS new_entries_tools; -- 4

COMMIT;

-- After: 3, 3 and 4 rows, all with nofail 1 and replace_container 1
SELECT r.id, r.name, r.nofail, r.replace_container, e.item_id, e.componentcount, e.successcount, e.iscontainer
FROM tradeskill_recipe r JOIN tradeskill_recipe_entries e ON e.recipe_id = r.id
WHERE r.name IN ('Embroidered Bag of Bone Necklaces', 'Embroidered Bag of Bronze Symbols', 'Yelesom''s Tools') ORDER BY r.id, e.id;

-- To undo:
-- DELETE e FROM tradeskill_recipe_entries e JOIN tradeskill_recipe r ON r.id = e.recipe_id WHERE r.name IN ('Embroidered Bag of Bone Necklaces', 'Embroidered Bag of Bronze Symbols', 'Yelesom''s Tools') AND r.notes LIKE 'erudnext, %';
-- DELETE FROM tradeskill_recipe WHERE name IN ('Embroidered Bag of Bone Necklaces', 'Embroidered Bag of Bronze Symbols', 'Yelesom''s Tools') AND notes LIKE 'erudnext, %';
