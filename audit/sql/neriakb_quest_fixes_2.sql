-- Neriak - Commons (neriakb), second part: the quests that had open questions. Run on the live database on 2026-12-31 (recipe 10131).
-- The first part, neriakb_quest_fixes.sql, ran on the live database on 2026-12-31. Values: suggested, accepted by the user the same day.
--
-- 1. Fire Goblin Runner: the goblin runner drops the Goblin Supply Pouch 90% of the time instead of 19%, as in P2002. The wiki says
--    "common". Only he uses loot table 5705.
-- 2. Yegek's Test, Part 1, finding neriakb-ccda4c: 3 Fire Beetle Eyes and 3 Bone Chips in Yegek's Empty Bag 17942 make the Bag of Eyes n
--    Bones 13887. No skill, no fail, the bag is used up. P2002 has the same recipe.
-- 3. Yegek's Test, Part 2, finding neriakb-9a63ef: the coward (41098) always drops the Teir`Dal Head 13888, as in P2002, and gets the
--    name on the wiki. Yegek's script calls him; he has no spawn point.
--
-- Every change only touches rows that still have the old value, so it is safe to run twice: a second run changes 0 rows. If the first
-- run shows another number than the comment behind it, look at the live row first.
--
-- Afterwards: restart the zones lavastorm and neriakb. The recipe works at once. Run this before anyone gives Yegek the short sword:
-- without it the coward carries no head, and the no-drop sword is gone.

-- Before
SELECT loottable_id, lootdrop_id, probability FROM loottable_entries WHERE loottable_id = 5705; -- 1 row: 22820, 19
SELECT COUNT(*) AS recipes_with_bag FROM tradeskill_recipe_entries WHERE item_id IN (17942, 13887); -- 0
SELECT id, name, level, loottable_id FROM npc_types WHERE id = 41098; -- TeirDal_coward, 4, 0

-- 1. The goblin runner's pouch
UPDATE loottable_entries SET probability = 90 WHERE loottable_id = 5705 AND lootdrop_id = 22820 AND probability = 19;
SELECT ROW_COUNT() AS pouch_rate; -- 1

-- 2. Yegek's bag
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled, must_learn, quest)
SELECT 'Bag of Eyes n Bones', 75, 0, 0, 1, 1, 'neriakb, Yegek B`Larin, Part 1', 1, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 17942 AND iscontainer = 1);
SELECT ROW_COUNT() AS new_recipe; -- 1
SET @r = (SELECT MIN(id) FROM tradeskill_recipe WHERE name = 'Bag of Eyes n Bones' AND notes LIKE 'neriakb, %');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.successcount, 0, v.componentcount, 0, v.iscontainer FROM (
	SELECT 17942 AS item_id, 0 AS successcount, 0 AS componentcount, 1 AS iscontainer
	UNION ALL SELECT 10307, 0, 3, 0 UNION ALL SELECT 13073, 0, 3, 0 UNION ALL SELECT 13887, 1, 0, 0
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS new_entries; -- 4

-- 3. The coward
INSERT INTO loottable (name)
SELECT 'Teir`Dal_Coward' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable x WHERE x.name = 'Teir`Dal_Coward');
SELECT ROW_COUNT() AS coward_table; -- 1
SET @lt = (SELECT MIN(id) FROM loottable WHERE name = 'Teir`Dal_Coward');
INSERT INTO lootdrop (name)
SELECT 'Teir`Dal_Coward_head' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'Teir`Dal_Coward_head');
SELECT ROW_COUNT() AS coward_drop; -- 1
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'Teir`Dal_Coward_head');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 13888, 1, 0, 100);
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (@lt, @ld, 1, 1, 1, 100);
UPDATE npc_types SET name = 'Teir`Dal_Coward', loottable_id = @lt WHERE id = 41098 AND name = 'TeirDal_coward' AND loottable_id = 0;
SELECT ROW_COUNT() AS coward; -- 1

-- After
SELECT n.id, n.name, e.probability, i.item_id, i.chance FROM npc_types n
JOIN loottable_entries e ON e.loottable_id = n.loottable_id JOIN lootdrop_entries i ON i.lootdrop_id = e.lootdrop_id
WHERE n.id IN (27021, 41098) ORDER BY n.id; -- 2 rows: goblin_runner 90, 13886, 100; Teir`Dal_Coward 100, 13888, 100
SELECT r.id, r.nofail, r.replace_container, e.item_id, e.componentcount, e.successcount, e.iscontainer
FROM tradeskill_recipe r JOIN tradeskill_recipe_entries e ON e.recipe_id = r.id WHERE r.notes LIKE 'neriakb, %' ORDER BY e.id; -- 4 rows

-- To undo (then restart both zones):
-- UPDATE loottable_entries SET probability = 19 WHERE loottable_id = 5705 AND lootdrop_id = 22820 AND probability = 90;
-- UPDATE npc_types SET name = 'TeirDal_coward', loottable_id = 0 WHERE id = 41098 AND name = 'Teir`Dal_Coward';
-- DELETE e FROM loottable_entries e JOIN loottable l ON l.id = e.loottable_id WHERE l.name = 'Teir`Dal_Coward';
-- DELETE FROM loottable WHERE name = 'Teir`Dal_Coward';
-- DELETE e FROM lootdrop_entries e JOIN lootdrop l ON l.id = e.lootdrop_id WHERE l.name = 'Teir`Dal_Coward_head';
-- DELETE FROM lootdrop WHERE name = 'Teir`Dal_Coward_head';
-- DELETE e FROM tradeskill_recipe_entries e JOIN tradeskill_recipe r ON r.id = e.recipe_id WHERE r.notes = 'neriakb, Yegek B`Larin, Part 1';
-- DELETE FROM tradeskill_recipe WHERE notes = 'neriakb, Yegek B`Larin, Part 1';
