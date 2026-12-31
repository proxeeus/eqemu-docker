-- Neriak - 3rd Gate (neriakc): the database half of the quest fixes. Run on the live database on 2026-12-31.
--
-- 1. Book of Turmoil, finding neriakc-550830: both versions of Lokar To`Biath (42036, 42098) always drop the Dark Elf Decapitated Head
--    13846 (wiki; P2002 has the same drop at 100%). They have no loot now. They also move from faction set 20025 (Dreadguard Outer) to
--    2518 (Dark Bargainers, with the three hits the wiki lists); that is the cosmetic finding neriakc-a03cb0.
-- 2. Mammoth Tusks, finding neriakc-73fa04: four Kerra Isle Beetle Eyes 13997 in Noxhil's Empty Chest 17932 (four slots) make a Box of
--    Beetle Eyes 13389. No skill, no fail, the chest is used up, like the fire beetle recipe 9153. The original filled chest isn't in the
--    database, so the box of the first quest (Fire Beetle Eyes) counts here too.
--    Noxhil's script already hands out the chest and no longer takes two tusks, so this quest can't be finished until this has run.
-- 3. Thex Mallet, finding neriakc-f12348: Skeleton Lrodd (36040, 36064) gets no primary faction, so he is indifferent to everyone, as on
--    the wiki, and takes the note. Only his two versions use faction set 3050. He still fights back when attacked.
--
-- Every change only touches rows that still have the old value, so it is safe to run twice: a second run changes 0 rows. If the first
-- run shows another number than the comment behind it, look at the live row first. npc_faction is MyISAM and can't be rolled back, so
-- it comes last; use the undo part.
--
-- Afterwards: restart the zones neriakc and befallen. The recipe works at once.

-- Before
SELECT id, name, loottable_id, npc_faction_id FROM npc_types WHERE id IN (42036, 42098); -- both 0 and 20025
SELECT COUNT(*) AS recipes_with_chest FROM tradeskill_recipe_entries WHERE item_id = 17932; -- 0
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 3050; -- 387
SELECT id, name FROM npc_types WHERE npc_faction_id = 3050; -- 36040 and 36064, both skeleton_Lrodd

-- 1. Lokar
INSERT INTO loottable (name)
SELECT 'Lokar_To`Biath' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable x WHERE x.name = 'Lokar_To`Biath');
SELECT ROW_COUNT() AS lokar_table; -- 1
SET @lt = (SELECT MIN(id) FROM loottable WHERE name = 'Lokar_To`Biath');
INSERT INTO lootdrop (name)
SELECT 'Lokar_To`Biath_head' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'Lokar_To`Biath_head');
SELECT ROW_COUNT() AS lokar_drop; -- 1
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'Lokar_To`Biath_head');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 13846, 1, 0, 100);
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (@lt, @ld, 1, 1, 1, 100);
UPDATE npc_types SET loottable_id = @lt WHERE id IN (42036, 42098) AND name = 'Lokar_To`Biath' AND loottable_id = 0;
SELECT ROW_COUNT() AS lokar_loot; -- 2
UPDATE npc_types SET npc_faction_id = 2518 WHERE id IN (42036, 42098) AND name = 'Lokar_To`Biath' AND npc_faction_id = 20025;
SELECT ROW_COUNT() AS lokar_faction; -- 2

-- 2. The chest of Kerra Isle beetle eyes
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled, must_learn, quest)
SELECT 'Kerra Isle Beetle Eye Box', 75, 0, 0, 1, 1, 'neriakc, Noxhil V`Sek, Mammoth Tusks', 1, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 17932 AND iscontainer = 1);
SELECT ROW_COUNT() AS new_recipe; -- 1
SET @r = (SELECT MIN(id) FROM tradeskill_recipe WHERE name = 'Kerra Isle Beetle Eye Box' AND notes LIKE 'neriakc, %');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.successcount, 0, v.componentcount, 0, v.iscontainer FROM (
	SELECT 17932 AS item_id, 0 AS successcount, 0 AS componentcount, 1 AS iscontainer
	UNION ALL SELECT 13997, 0, 4, 0 UNION ALL SELECT 13389, 1, 0, 0
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS new_entries; -- 3

-- 3. Skeleton Lrodd
UPDATE npc_faction SET primaryfaction = 0 WHERE id = 3050 AND primaryfaction = 387;
SELECT ROW_COUNT() AS lrodd_faction; -- 1

-- After
SELECT n.id, n.name, n.npc_faction_id, e.probability, e.mindrop, i.item_id, i.chance FROM npc_types n
JOIN loottable_entries e ON e.loottable_id = n.loottable_id
JOIN lootdrop_entries i ON i.lootdrop_id = e.lootdrop_id WHERE n.id IN (42036, 42098); -- 2 rows: 2518, 100, 1, 13846, 100
SELECT r.id, r.name, r.nofail, r.replace_container, e.item_id, e.componentcount, e.successcount, e.iscontainer
FROM tradeskill_recipe r JOIN tradeskill_recipe_entries e ON e.recipe_id = r.id WHERE r.name = 'Kerra Isle Beetle Eye Box' ORDER BY e.id; -- 3 rows
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 3050; -- 0

-- To undo (then restart neriakc and befallen):
-- UPDATE npc_types SET loottable_id = 0, npc_faction_id = 20025 WHERE id IN (42036, 42098) AND name = 'Lokar_To`Biath';
-- DELETE e FROM loottable_entries e JOIN loottable l ON l.id = e.loottable_id WHERE l.name = 'Lokar_To`Biath';
-- DELETE FROM loottable WHERE name = 'Lokar_To`Biath';
-- DELETE e FROM lootdrop_entries e JOIN lootdrop l ON l.id = e.lootdrop_id WHERE l.name = 'Lokar_To`Biath_head';
-- DELETE FROM lootdrop WHERE name = 'Lokar_To`Biath_head';
-- DELETE e FROM tradeskill_recipe_entries e JOIN tradeskill_recipe r ON r.id = e.recipe_id WHERE r.name = 'Kerra Isle Beetle Eye Box' AND r.notes LIKE 'neriakc, %';
-- DELETE FROM tradeskill_recipe WHERE name = 'Kerra Isle Beetle Eye Box' AND notes LIKE 'neriakc, %';
-- UPDATE npc_faction SET primaryfaction = 387 WHERE id = 3050 AND primaryfaction = 0;
