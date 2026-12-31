-- Northern Felwithe (felwithea): the database half of the quest fixes. Run on the live database on 2026-12-31.
--
-- Bandit Sisters, findings felwithea-1687b5 and c05531
--    Tayla's Necklace 13349 dropped nowhere, and each sister dropped any of the other three. Now each sister drops only her own:
--      Tayla  lootdrop 10245 -> 13349      Jayla  lootdrop 10249 -> 13350
--      Shayla lootdrop 21869 -> 13348      Kayla  lootdrop 21873 -> 13347
--    The weights of the removed necklaces go to the one that stays, so a sister drops a necklace as often as before: Tayla 16.5%, Jayla 7.9%,
--    Shayla 25%, Kayla 22% of her kills. The other loot keeps its rates. Each lootdrop belongs to one loot table, and each table only to the
--    two versions of that sister (npcs 57006 to 57009 and 57086 to 57089).
--
-- lootdrop_entries is InnoDB, so this runs as one transaction. Every statement checks for itself whether it still has something to do, so
-- the file is safe to run twice: a second run changes 0 rows. If the first run shows another number than the comment behind it, stop and
-- look at the live rows first.
--
-- Afterwards: restart the zone lfaydark (a zone reads its loot from the database when it starts).

-- Before
SELECT d.lootdrop_id, d.item_id, i.lore, d.chance FROM lootdrop_entries d JOIN items i ON i.id = d.item_id
WHERE d.lootdrop_id IN (10245, 10249, 21869, 21873) ORDER BY 1, 2; -- 18 rows, none with 13349

START TRANSACTION;

-- Tayla: Kayla's necklace becomes her own
UPDATE lootdrop_entries SET item_id = 13349, chance = 75 WHERE lootdrop_id = 10245 AND item_id = 13347;
SELECT ROW_COUNT() AS tayla_own; -- 1
DELETE FROM lootdrop_entries WHERE lootdrop_id = 10245 AND item_id IN (13348, 13350);
SELECT ROW_COUNT() AS tayla_others; -- 2

-- Jayla
UPDATE lootdrop_entries SET chance = 36 WHERE lootdrop_id = 10249 AND item_id = 13350;
SELECT ROW_COUNT() AS jayla_own; -- 1
DELETE FROM lootdrop_entries WHERE lootdrop_id = 10249 AND item_id IN (13347, 13348);
SELECT ROW_COUNT() AS jayla_others; -- 2

-- Shayla
UPDATE lootdrop_entries SET chance = 100 WHERE lootdrop_id = 21869 AND item_id = 13348;
SELECT ROW_COUNT() AS shayla_own; -- 1
DELETE FROM lootdrop_entries WHERE lootdrop_id = 21869 AND item_id IN (13347, 13350);
SELECT ROW_COUNT() AS shayla_others; -- 2

-- Kayla
UPDATE lootdrop_entries SET chance = 100 WHERE lootdrop_id = 21873 AND item_id = 13347;
SELECT ROW_COUNT() AS kayla_own; -- 1
DELETE FROM lootdrop_entries WHERE lootdrop_id = 21873 AND item_id IN (13348, 13350);
SELECT ROW_COUNT() AS kayla_others; -- 2

COMMIT;

-- After
SELECT d.lootdrop_id, d.item_id, i.lore, d.chance FROM lootdrop_entries d JOIN items i ON i.id = d.item_id
WHERE d.lootdrop_id IN (10245, 10249, 21869, 21873) ORDER BY 1, 2;
-- 10 rows: 10245: 7013 25, 13349 75 | 10249: 7013 13, 7014 13, 7015 13, 10008 13, 13350 36, 13732 12 | 21869: 13348 100 | 21873: 13347 100

-- Rollback
-- UPDATE lootdrop_entries SET item_id = 13347, chance = 25 WHERE lootdrop_id = 10245 AND item_id = 13349;
-- UPDATE lootdrop_entries SET chance = 12 WHERE lootdrop_id = 10249 AND item_id = 13350;
-- UPDATE lootdrop_entries SET chance = 33 WHERE lootdrop_id = 21869 AND item_id = 13348;
-- UPDATE lootdrop_entries SET chance = 34 WHERE lootdrop_id = 21873 AND item_id = 13347;
-- INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES
--   (10245, 13348, 1, 1, 25), (10245, 13350, 1, 1, 25), (10249, 13347, 1, 1, 12), (10249, 13348, 1, 1, 12),
--   (21869, 13347, 1, 1, 34), (21869, 13350, 1, 1, 33), (21873, 13348, 1, 1, 33), (21873, 13350, 1, 1, 33);
