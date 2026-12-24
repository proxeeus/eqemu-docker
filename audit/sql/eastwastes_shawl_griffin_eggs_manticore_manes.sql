-- Coldain Prayer Shawl Quests (thurgadina), drops in Eastern Wastes, findings thurgadina-29c11b and thurgadina-6b2564.
-- Run on the live database on 2026-12-24 (new lootdrops 89476, 89477, 89478). One transaction,
-- to be run once: a second run stops at the first lootdrop_entries insert (duplicate key) and changes nothing.
--
-- 1. Snow Griffin Egg 1429 (shawl 3 needs four)
--    The finding is partly wrong. An elder snow griffin does spawn: 116535, on spawn2 26774 and at 4% on the 42 points of
--    spawn group 243479. But its loottable_id is 0, so it drops nothing. 116539, which has the elder's table 267, never spawns.
--    116535 now gets table 267 (used by 116539 alone).
--    Egg rates, chosen on 2026-12-24:   before   after
--      elder snow griffin (table 267)   4.5%     20%     (0% in practice: the elder that spawns had no table)
--      a snow griffin (table 268)       1.53%    7%
--    The wiki gives no percentages: "Common" on wiki:A_elder_snow_griffin, "Rare" on wiki:A_snow_griffin, elders "up to 3:1".
--    20 and 7 are estimates that fit those labels and that ratio. (P2002 has about 15% on both.)
--
-- 2. Manticore Mane 30091 (shawl 6 needs two per attempt)
--    a manticore (table 4681)           0.54%    17.5%   from wiki:A_manticore (35% roll, 50% of it the mane)
--
-- How: egg and mane each move to a lootdrop of their own, whose loottable_entries.probability is the drop rate
-- (server/zone/loot.cpp:101). The lootdrops they leave have their probability lowered by the share they held, so the
-- other drops keep their rates: 1067 9 -> 4.5 (egg 50 of 100), 1071 9 -> 7.47 (17 of 100), 18723 9 -> 8.46 (6 of 100).
--
-- Afterwards: zones load loot when they boot, so a running eastwastes needs a restart. NPCs already up keep their loot.

SET @elder_egg = 20;
SET @griffin_egg = 7;
SET @mane = 17.5;

-- Before
SELECT id, name, loottable_id FROM npc_types WHERE id IN (116535, 116539, 116022, 116054);
SELECT * FROM loottable_entries WHERE loottable_id IN (267, 268, 4681);
SELECT * FROM lootdrop_entries WHERE (lootdrop_id IN (1067, 1071) AND item_id = 1429) OR (lootdrop_id = 18723 AND item_id = 30091);

START TRANSACTION;

-- Elder snow griffin: the egg
INSERT INTO lootdrop (name) SELECT '267_An_Elder_Snow_Griffin_Egg' FROM lootdrop_entries WHERE lootdrop_id = 1067 AND item_id = 1429; -- 1 row
SET @ld = (SELECT MAX(id) FROM lootdrop WHERE name = '267_An_Elder_Snow_Griffin_Egg');
INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier) VALUES (@ld, 1429, 1, 0, 100, 1); -- 1 row
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (267, @ld, 1, 1, 1, @elder_egg); -- 1 row
DELETE FROM lootdrop_entries WHERE lootdrop_id = 1067 AND item_id = 1429; -- 1 row
UPDATE loottable_entries SET probability = 4.5 WHERE loottable_id = 267 AND lootdrop_id = 1067; -- 1 row

-- Elder snow griffin: the one that spawns gets the elder's table
UPDATE npc_types SET loottable_id = 267 WHERE id = 116535 AND loottable_id = 0; -- 1 row

-- A snow griffin: the egg
INSERT INTO lootdrop (name) SELECT '268_A_Snow_Griffin_Egg' FROM lootdrop_entries WHERE lootdrop_id = 1071 AND item_id = 1429; -- 1 row
SET @ld = (SELECT MAX(id) FROM lootdrop WHERE name = '268_A_Snow_Griffin_Egg');
INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier) VALUES (@ld, 1429, 1, 0, 100, 1); -- 1 row
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (268, @ld, 1, 1, 1, @griffin_egg); -- 1 row
DELETE FROM lootdrop_entries WHERE lootdrop_id = 1071 AND item_id = 1429; -- 1 row
UPDATE loottable_entries SET probability = 7.47 WHERE loottable_id = 268 AND lootdrop_id = 1071; -- 1 row

-- A manticore: the mane
INSERT INTO lootdrop (name) SELECT '4681_A_Manticore_Mane' FROM lootdrop_entries WHERE lootdrop_id = 18723 AND item_id = 30091; -- 1 row
SET @ld = (SELECT MAX(id) FROM lootdrop WHERE name = '4681_A_Manticore_Mane');
INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier) VALUES (@ld, 30091, 1, 0, 100, 1); -- 1 row
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (4681, @ld, 1, 1, 1, @mane); -- 1 row
DELETE FROM lootdrop_entries WHERE lootdrop_id = 18723 AND item_id = 30091; -- 1 row
UPDATE loottable_entries SET probability = 8.46 WHERE loottable_id = 4681 AND lootdrop_id = 18723; -- 1 row

COMMIT;

-- Undo:
-- START TRANSACTION;
-- UPDATE npc_types SET loottable_id = 0 WHERE id = 116535 AND loottable_id = 267;
-- DELETE FROM loottable_entries WHERE lootdrop_id IN (SELECT id FROM lootdrop WHERE name IN ('267_An_Elder_Snow_Griffin_Egg', '268_A_Snow_Griffin_Egg', '4681_A_Manticore_Mane'));
-- DELETE FROM lootdrop_entries WHERE lootdrop_id IN (SELECT id FROM lootdrop WHERE name IN ('267_An_Elder_Snow_Griffin_Egg', '268_A_Snow_Griffin_Egg', '4681_A_Manticore_Mane'));
-- DELETE FROM lootdrop WHERE name IN ('267_An_Elder_Snow_Griffin_Egg', '268_A_Snow_Griffin_Egg', '4681_A_Manticore_Mane');
-- INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier) VALUES (1067, 1429, 1, 0, 50, 1), (1071, 1429, 1, 0, 17, 1), (18723, 30091, 1, 0, 6, 1);
-- UPDATE loottable_entries SET probability = 9 WHERE (loottable_id, lootdrop_id) IN ((267, 1067), (268, 1071), (4681, 18723));
-- COMMIT;
