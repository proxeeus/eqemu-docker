-- Erudin (erudnext): the database half of the quest fixes.
-- Run on the live database on 2026-12-31 (loot table 88456, recipes 10123 and 10124).
--
-- 1. The Bridge, finding erudnext-3bd314
--    Trantor Everhot (67033, North Kaladim) had no loot. He now always drops the Dwarf Decapitated Head 13839, as on the wiki.
--    P2002 has the same drop at 100%.
-- 2. The Lorekeeper's Scrolls, finding erudnext-0a7d61
--    Lorekeeper Roggik (101005, The Warrens) always dropped the scroll 18267 and never the other six. He now always drops one
--    scroll, picked from all seven. The report proposed all seven at once, but the wiki's page of Roggik says one per kill
--    ("1x 100%", 14% each) and P2002 has the same numbers.
-- 3. The Lorekeeper's Scrolls, finding erudnext-722c36
--    New recipe: the seven scrolls in the Large Scroll Case 17058 make the Kobold History Collection 31825. The case is kept, as
--    on the wiki. P2002 has the same recipe (9865 there).
-- 4. Peacekeeper Staff Quest, finding erudnext-2510c6
--    New recipe: Treant Resin 13822 and a Pearl of Odus 13878 in the container Peacekeeper Staff 17917 make the weapon Peacekeeper
--    Staff 13816. The container is used up. P2002 has the same recipe (9906 there).
-- 5. Kordian Keshalian, finding erudnext-33f3d9
--    Recipe 8796 (Sentinel's Armguards) takes the mold that Kordian gives, 38908, instead of 22613. P2002 doesn't have this armor.
-- 6. Zombie Flesh Quest, findings erudnext-d11179 and erudnext-a94b6e (cosmetic)
--    Dleria Mausrel (24050) moves from Peace Keepers 298 to Deepwater Knights 242, like the other guild masters of her temple, on
--    the wiki and in P2002. Only she uses this faction set. Her script now asks for amiable. Without this change it would ask for
--    amiable with the wrong temple, and refuse a new Erudite cleric of Prexus (50 points there, 150 with the Deepwater Knights).
--
-- Every change only touches rows that still have the old value, so it is safe to run twice: a second run changes 0 rows. If the
-- first run shows another number than the comment behind it, the live row differs: look at it first.
--
-- Afterwards: restart the zones erudnext, warrens and kaladimb. NPCs that are already up keep what they spawned with. The recipes
-- work at once.

-- Before: 24050 loot 0, faction set 1658; 67033 loot 0; 101005 loot 2460
SELECT id, name, loottable_id, npc_faction_id FROM npc_types WHERE id IN (24050, 67033, 101005);
-- Before: one row, 18267 with chance 100, droplimit 1, mindrop 1
SELECT le.droplimit, le.mindrop, le.probability, de.item_id, de.chance FROM loottable_entries le
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id WHERE le.loottable_id = 2460 AND le.lootdrop_id = 9840;
-- Before: 0 rows
SELECT recipe_id, item_id FROM tradeskill_recipe_entries WHERE item_id IN (17058, 17917) AND iscontainer = 1;
-- Before: 22613 and 61111
SELECT item_id, componentcount FROM tradeskill_recipe_entries WHERE recipe_id = 8796 AND componentcount > 0;
-- Before: primary faction 298, with rows for 265, 266, 267, 289 and 298
SELECT f.id, f.name, f.primaryfaction, e.faction_id, e.value, e.npc_value FROM npc_faction f
JOIN npc_faction_entries e ON e.npc_faction_id = f.id WHERE f.id = 1658;

START TRANSACTION;

-- 1. Trantor's head
INSERT INTO loottable (name, mincash, maxcash, avgcoin, done)
SELECT 'kaladimb_Trantor_Everhot', 0, 0, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM loottable WHERE name = 'kaladimb_Trantor_Everhot');
SELECT ROW_COUNT() AS new_loottable; -- 1
SET @lt = (SELECT MIN(id) FROM loottable WHERE name = 'kaladimb_Trantor_Everhot');

INSERT INTO lootdrop (name)
SELECT 'kaladimb_Trantor_Everhot_head' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'kaladimb_Trantor_Everhot_head');
SELECT ROW_COUNT() AS new_lootdrop; -- 1
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'kaladimb_Trantor_Everhot_head');

INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 13839, 1, 0, 100);
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (@lt, @ld, 1, 1, 1, 100);
UPDATE npc_types SET loottable_id = @lt WHERE id = 67033 AND name = 'Trantor_Everhot' AND loottable_id = 0;
SELECT ROW_COUNT() AS trantor; -- 1

-- 2. Roggik's scrolls. Only he uses lootdrop 9840; its droplimit 1 and mindrop 1 already mean "always exactly one"
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES
(9840, 18264, 1, 0, 14), (9840, 18265, 1, 0, 14), (9840, 18266, 1, 0, 14),
(9840, 18268, 1, 0, 14), (9840, 18269, 1, 0, 15), (9840, 18270, 1, 0, 15);
SELECT ROW_COUNT() AS new_scrolls; -- 6
UPDATE lootdrop_entries SET chance = 14 WHERE lootdrop_id = 9840 AND item_id = 18267 AND chance = 100;
SELECT ROW_COUNT() AS old_scroll; -- 1

-- 3. The combine in the Large Scroll Case
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled, must_learn, quest)
SELECT 'Kobold History Collection', 75, 0, 0, 1, 0, 'erudnext, The Lorekeeper''s Scrolls', 1, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 17058 AND iscontainer = 1);
SELECT ROW_COUNT() AS new_recipe_scrolls; -- 1
SET @r = (SELECT MIN(id) FROM tradeskill_recipe WHERE name = 'Kobold History Collection');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.successcount, 0, v.componentcount, 0, v.iscontainer FROM (
	SELECT 17058 AS item_id, 0 AS successcount, 0 AS componentcount, 1 AS iscontainer
	UNION ALL SELECT 18264, 0, 1, 0 UNION ALL SELECT 18265, 0, 1, 0 UNION ALL SELECT 18266, 0, 1, 0
	UNION ALL SELECT 18267, 0, 1, 0 UNION ALL SELECT 18268, 0, 1, 0 UNION ALL SELECT 18269, 0, 1, 0
	UNION ALL SELECT 18270, 0, 1, 0 UNION ALL SELECT 31825, 1, 0, 0
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS new_entries_scrolls; -- 9

-- 4. The combine in the Peacekeeper Staff
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled, must_learn, quest)
SELECT 'Peacekeeper Staff', 75, 0, 0, 1, 1, 'erudnext, Peacekeeper Staff Quest', 1, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 17917 AND iscontainer = 1);
SELECT ROW_COUNT() AS new_recipe_staff; -- 1
SET @r = (SELECT MIN(id) FROM tradeskill_recipe WHERE name = 'Peacekeeper Staff');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.successcount, 0, v.componentcount, 0, v.iscontainer FROM (
	SELECT 17917 AS item_id, 0 AS successcount, 0 AS componentcount, 1 AS iscontainer
	UNION ALL SELECT 13822, 0, 1, 0 UNION ALL SELECT 13878, 0, 1, 0 UNION ALL SELECT 13816, 1, 0, 0
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS new_entries_staff; -- 4

-- 5. Kordian's armguard mold
UPDATE tradeskill_recipe_entries SET item_id = 38908 WHERE id = 111976 AND recipe_id = 8796 AND item_id = 22613;
SELECT ROW_COUNT() AS armguards; -- 1

COMMIT;

-- 6. Dleria's faction. These two tables are MyISAM and can't be rolled back, so they come last
UPDATE npc_faction SET primaryfaction = 242 WHERE id = 1658 AND name = 'Dleria_Mausrel' AND primaryfaction = 298;
SELECT ROW_COUNT() AS dleria_primary; -- 1
UPDATE npc_faction_entries SET faction_id = 242 WHERE npc_faction_id = 1658 AND faction_id = 298;
SELECT ROW_COUNT() AS dleria_entry; -- 1

-- After: one row, 13839, droplimit 1, mindrop 1, probability 100, chance 100
SELECT n.id, n.name, de.item_id, le.droplimit, le.mindrop, le.probability, de.chance FROM npc_types n
JOIN loottable_entries le ON le.loottable_id = n.loottable_id
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id WHERE n.id = 67033;
-- After: seven rows, 18264 to 18270, chances 14, 14, 14, 14, 14, 15, 15, droplimit 1, mindrop 1
SELECT le.droplimit, le.mindrop, le.probability, de.item_id, de.chance FROM loottable_entries le
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id WHERE le.loottable_id = 2460 AND le.lootdrop_id = 9840 ORDER BY de.item_id;
-- After: 9 rows for the collection (container kept) and 4 for the staff (container replaced)
SELECT r.id, r.name, r.nofail, r.replace_container, e.item_id, e.componentcount, e.successcount, e.iscontainer
FROM tradeskill_recipe r JOIN tradeskill_recipe_entries e ON e.recipe_id = r.id
WHERE r.name IN ('Kobold History Collection', 'Peacekeeper Staff') ORDER BY r.id, e.id;
-- After: 38908 and 61111
SELECT item_id, componentcount FROM tradeskill_recipe_entries WHERE recipe_id = 8796 AND componentcount > 0;
-- After: primary faction 242, with rows for 242, 265, 266, 267 and 289
SELECT f.id, f.name, f.primaryfaction, e.faction_id, e.value, e.npc_value FROM npc_faction f
JOIN npc_faction_entries e ON e.npc_faction_id = f.id WHERE f.id = 1658;

-- To undo (then restart erudnext, warrens and kaladimb):
-- UPDATE npc_types n JOIN loottable l ON l.id = n.loottable_id SET n.loottable_id = 0 WHERE n.id = 67033 AND l.name = 'kaladimb_Trantor_Everhot';
-- DELETE le FROM loottable_entries le JOIN loottable l ON l.id = le.loottable_id WHERE l.name = 'kaladimb_Trantor_Everhot';
-- DELETE de FROM lootdrop_entries de JOIN lootdrop l ON l.id = de.lootdrop_id WHERE l.name = 'kaladimb_Trantor_Everhot_head';
-- DELETE FROM loottable WHERE name = 'kaladimb_Trantor_Everhot';
-- DELETE FROM lootdrop WHERE name = 'kaladimb_Trantor_Everhot_head';
-- DELETE FROM lootdrop_entries WHERE lootdrop_id = 9840 AND item_id IN (18264, 18265, 18266, 18268, 18269, 18270);
-- UPDATE lootdrop_entries SET chance = 100 WHERE lootdrop_id = 9840 AND item_id = 18267;
-- DELETE e FROM tradeskill_recipe_entries e JOIN tradeskill_recipe r ON r.id = e.recipe_id WHERE r.name IN ('Kobold History Collection', 'Peacekeeper Staff') AND r.notes LIKE 'erudnext, %';
-- DELETE FROM tradeskill_recipe WHERE name IN ('Kobold History Collection', 'Peacekeeper Staff') AND notes LIKE 'erudnext, %';
-- UPDATE tradeskill_recipe_entries SET item_id = 22613 WHERE id = 111976 AND recipe_id = 8796 AND item_id = 38908;
-- UPDATE npc_faction SET primaryfaction = 298 WHERE id = 1658 AND primaryfaction = 242;
-- UPDATE npc_faction_entries SET faction_id = 298 WHERE npc_faction_id = 1658 AND faction_id = 242;
