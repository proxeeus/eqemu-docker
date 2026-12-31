-- Grobb (grobb): the database half of the quest fixes for Hukulk's Love.
-- Run on the live database on 2026-12-31 (new lootdrops: see neriaka_Guard_Lumpin_head and neriakc_Ratraz_head).
--
-- Hukulk's Love, finding grobb-a11640
-- 1. Guard Lumpin (40067, Neriak Foreign Quarter) always drops his own Troll Head 12201. So far only weapons.
-- 2. Ratraz (42002, Neriak Third Gate) always drops his own Troll Head 12200, the wrong head of the quest.
-- 3. Rungupp (38023 and 38134, Toxxulia Forest) loses these two heads. His own head 13895, for Vasile Jahnir's quest in Erudin,
--    goes from 33% to the 35% of the wiki. His Troll Parts stay as they are.
-- 4. Ratraz always drops the Happy Love Bracers 12202, instead of 13%. This one is the cosmetic finding grobb-b6fe8e, which the
--    report fixes in the same step. Leave part 4 out if you want to keep the 13%.
--
-- The wiki has 100% for both heads and the bracers, and so does P2002.
--
-- Only these NPCs use loot tables 88277, 4892 and 4893 and lootdrops 19568 and 19569. The weapons of Lumpin (88961 and 89052)
-- are shared with other guards and stay untouched.
--
-- Every change only touches rows that still have the old value, so it is safe to run twice: a second run changes 0 rows. If the
-- first run shows another number than the comment behind it, the live row differs: look at it first.
--
-- Afterwards: restart the zones neriaka, neriakc and tox. NPCs that are already up keep what they spawned with.

-- Before: 4892 with 19567 and 19568 (both 100), 4893 with 19569 (13), 88277 with 88961 and 89052 (both 90)
SELECT loottable_id, lootdrop_id, droplimit, mindrop, probability FROM loottable_entries
WHERE loottable_id IN (4892, 4893, 88277) ORDER BY loottable_id, lootdrop_id;
-- Before: 12200 (34), 12201 (33) and 13895 (33) in 19568, 12202 (100) in 19569
SELECT lootdrop_id, item_id, chance FROM lootdrop_entries WHERE lootdrop_id IN (19568, 19569) ORDER BY lootdrop_id, item_id;

START TRANSACTION;

-- 1. Lumpin's head
INSERT INTO lootdrop (name)
SELECT 'neriaka_Guard_Lumpin_head' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'neriaka_Guard_Lumpin_head');
SELECT ROW_COUNT() AS lumpin_lootdrop; -- 1
SET @lumpin = (SELECT MIN(id) FROM lootdrop WHERE name = 'neriaka_Guard_Lumpin_head');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@lumpin, 12201, 1, 0, 100);
SELECT ROW_COUNT() AS lumpin_head; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (88277, @lumpin, 1, 1, 1, 100);
SELECT ROW_COUNT() AS lumpin_loottable; -- 1

-- 2. Ratraz's head
INSERT INTO lootdrop (name)
SELECT 'neriakc_Ratraz_head' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'neriakc_Ratraz_head');
SELECT ROW_COUNT() AS ratraz_lootdrop; -- 1
SET @ratraz = (SELECT MIN(id) FROM lootdrop WHERE name = 'neriakc_Ratraz_head');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ratraz, 12200, 1, 0, 100);
SELECT ROW_COUNT() AS ratraz_head; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (4893, @ratraz, 1, 1, 1, 100);
SELECT ROW_COUNT() AS ratraz_loottable; -- 1

-- 3. Rungupp keeps only his own head. The 35% goes on the loot table entry: with mindrop 1 the entry's chance is only a weight
DELETE FROM lootdrop_entries WHERE lootdrop_id = 19568 AND item_id IN (12200, 12201);
SELECT ROW_COUNT() AS rungupp_wrong_heads; -- 2
UPDATE lootdrop_entries SET chance = 100 WHERE lootdrop_id = 19568 AND item_id = 13895 AND chance = 33;
SELECT ROW_COUNT() AS rungupp_head; -- 1
UPDATE loottable_entries SET probability = 35 WHERE loottable_id = 4892 AND lootdrop_id = 19568 AND probability = 100;
SELECT ROW_COUNT() AS rungupp_rate; -- 1

-- 4. The bracers (cosmetic finding grobb-b6fe8e)
UPDATE loottable_entries SET probability = 100 WHERE loottable_id = 4893 AND lootdrop_id = 19569 AND probability = 13;
SELECT ROW_COUNT() AS ratraz_bracers; -- 1

COMMIT;

-- After, one row each: Rungupp 13413 (100) and 13895 (35), Ratraz 12200 and 12202 (both 100), Guard Lumpin 12201 (100)
SELECT n.id, n.name, de.item_id, le.droplimit, le.mindrop, le.probability, de.chance FROM npc_types n
JOIN loottable_entries le ON le.loottable_id = n.loottable_id
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id
WHERE n.id IN (38023, 38134, 40067, 42002) AND de.item_id IN (12200, 12201, 12202, 13413, 13895) ORDER BY n.id, de.item_id;
