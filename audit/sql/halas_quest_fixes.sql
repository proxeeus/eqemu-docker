-- Halas (halas): the database half of three quest fixes.
-- Run on the live database on 2026-12-31.
--
-- 1. Ivan McMannus' Remains, finding halas-62c92d
--    The Barbarian Skull 13247 (ground spawn 155, Everfrost) lies at x -3390, 168 units under the ground. The wiki's quest page has it
--    at x -4485. There everfrost.map has the river bed at z -249, which fits its z of -245. The other two bones, 153 and 154,
--    lie 4 to 9 units above the same river bed. Only x changes.
-- 2. Cappi McTarnigal's murder story, finding halas-46b200
--    The Trilogy client never sees an item with an id above 65535. The Sewn flesh mask goes from 119473 to 31638 and the Guise of
--    Dentarg from 119472 to 31639. Nothing else about them changes. Both new ids were free in the live database on 2026-12-31;
--    the first query below shows it.
--    content/quests/halas/Cappi_McTarnigal.lua uses the new ids.
--    Only lootdrop 89136 (Dentarg Bloodslasher 29095, always drops it) has a mask. No merchant or recipe uses one.
-- 3. Goblin Caster Necklace, finding halas-521752
--    The ice goblin casters (30012 and 30073, lootdrop 87834, only theirs) also drop the intact Caster Beads 13969 for the Gavel of
--    Justice. Weight 5 next to the 50 of the Shattered Caster Beads: one for every ten, as in the wiki and P2002. That is about 1%
--    per caster.
--
-- Every change only touches rows that still have the old value, so it is safe to run twice: a second run changes 0 rows. If the
-- first run shows another number than the comment behind it, the live row differs: look at it first.
--
-- Afterwards: restart the stack. Items are read from shared memory, and the zone everfrost reads its ground spawns when it starts.
--
-- To undo: UPDATE ground_spawns SET max_x = -3390, min_x = -3390 WHERE id = 155 AND item = 13247;
--          DELETE FROM lootdrop_entries WHERE lootdrop_id = 87834 AND item_id = 13969;
--          UPDATE lootdrop_entries SET item_id = 119473 WHERE lootdrop_id = 89136 AND item_id = 31638;
--          UPDATE items SET id = 119473 WHERE id = 31638 AND Name = 'Sewn flesh mask';
--          UPDATE items SET id = 119472 WHERE id = 31639 AND Name = 'Guise of Dentarg';

-- Before: two rows, 119472 Guise of Dentarg and 119473 Sewn flesh mask. A row with 31638 or 31639 means that id is taken: stop here
SELECT id, Name FROM items WHERE id IN (31638, 31639, 119472, 119473) ORDER BY id;
-- Before: 0 and 0. Otherwise somebody holds a mask with the old id, which would be lost. On 2026-12-31 it was 1 and 0: a Guise in the
-- bags of the deleted character Iustus (18), left alone
SELECT (SELECT COUNT(*) FROM inventory WHERE itemid IN (119472, 119473)) AS masks_on_players,
       (SELECT COUNT(*) FROM bot_inventories WHERE item_id IN (119472, 119473)) AS masks_on_bots;
-- Before: -3390, -3390, 1580, -245
SELECT id, item, min_x, max_x, max_y, max_z FROM ground_spawns WHERE id = 155;

START TRANSACTION;

-- 1. The skull
UPDATE ground_spawns SET max_x = -4485, min_x = -4485
WHERE id = 155 AND zoneid = 30 AND item = 13247 AND max_x = -3390 AND min_x = -3390;
SELECT ROW_COUNT() AS skull; -- 1

-- 2. The masks. A taken id stops the file here with a "Duplicate entry" error
UPDATE items SET id = 31638 WHERE id = 119473 AND Name = 'Sewn flesh mask';
SELECT ROW_COUNT() AS sewn_flesh_mask; -- 1
UPDATE items SET id = 31639 WHERE id = 119472 AND Name = 'Guise of Dentarg';
SELECT ROW_COUNT() AS guise_of_dentarg; -- 1
UPDATE lootdrop_entries SET item_id = 31638 WHERE lootdrop_id = 89136 AND item_id = 119473;
SELECT ROW_COUNT() AS dentarg_loot; -- 1

-- 3. The Caster Beads
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier)
VALUES (87834, 13969, 1, 0, 5, 1);
SELECT ROW_COUNT() AS caster_beads; -- 1

COMMIT;

-- After: 31638 Sewn flesh mask and 31639 Guise of Dentarg
SELECT id, Name FROM items WHERE id IN (31638, 31639, 119472, 119473) ORDER BY id;
-- After: Dentarg_Bloodslasher, 31638, Sewn flesh mask
SELECT n.name, de.item_id, i.Name FROM npc_types n
JOIN loottable_entries le ON le.loottable_id = n.loottable_id
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id
JOIN items i ON i.id = de.item_id WHERE n.id = 29095;
-- After: -4485, -4485, 1580, -245
SELECT id, item, min_x, max_x, max_y, max_z FROM ground_spawns WHERE id = 155;
-- After: 10009 (50), 13968 (50), 13969 (5)
SELECT item_id, chance FROM lootdrop_entries WHERE lootdrop_id = 87834 ORDER BY item_id;
