-- Collier's Weapon Treatment (erudnext): two missing quest drops, finding erudnext-8e1471.
-- Run on the live database on 2026-12-26 (lootdrop 89480).
--
-- 1. a_venomous_spikefish 74083 (Kerra Island) had no loot table. It gets the one of the ordinary Spikefish, 7770: 44% for one item,
--    half of the time the Venomous Spikefish Poison Sac 31828 (22%), otherwise Fish Scales. The wiki only says "extremely rare",
--    and P2002 doesn't have this NPC.
-- 2. a_heretic_invader 100188 (Stonebrunt) also drops Necromancer Blood 22570, in 20% of the kills. That is P2002's value; the
--    wiki says 6.2%. It is a roll of its own next to its other loot. No other NPC uses loot table 2474.
-- Both values are the user's choice, 2026-12-26.
--
-- It is safe to run twice: a second run changes 0 rows.
--
-- Afterwards: restart the kerraridge and stonebrunt zones. Monsters that are already up keep the loot they spawned with.

-- Before: 0 and 2474, then no row
SELECT id, name, loottable_id FROM npc_types WHERE id IN (74083, 100188);
SELECT le.loottable_id, le.lootdrop_id, le.probability, de.item_id, de.chance FROM loottable_entries le
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id WHERE le.loottable_id = 2474 AND de.item_id = 22570;

START TRANSACTION;

UPDATE npc_types SET loottable_id = 7770 WHERE id = 74083 AND loottable_id = 0;
SELECT ROW_COUNT() AS spikefish; -- 1

INSERT INTO lootdrop (name)
SELECT 'a_heretic_invader_necromancer_blood' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'a_heretic_invader_necromancer_blood');
SELECT ROW_COUNT() AS new_lootdrop; -- 1
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'a_heretic_invader_necromancer_blood');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 22570, 1, 0, 100);
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (2474, @ld, 1, 1, 1, 20);

COMMIT;

-- After: 7770 and 2474, then one row (probability 20, chance 100)
SELECT id, name, loottable_id FROM npc_types WHERE id IN (74083, 100188);
SELECT le.loottable_id, le.lootdrop_id, le.probability, de.item_id, de.chance FROM loottable_entries le
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id WHERE le.loottable_id = 2474 AND de.item_id = 22570;

-- To undo:
-- UPDATE npc_types SET loottable_id = 0 WHERE id = 74083 AND loottable_id = 7770;
-- DELETE le FROM loottable_entries le JOIN lootdrop l ON l.id = le.lootdrop_id WHERE l.name = 'a_heretic_invader_necromancer_blood';
-- DELETE de FROM lootdrop_entries de JOIN lootdrop l ON l.id = de.lootdrop_id WHERE l.name = 'a_heretic_invader_necromancer_blood';
-- DELETE FROM lootdrop WHERE name = 'a_heretic_invader_necromancer_blood';
