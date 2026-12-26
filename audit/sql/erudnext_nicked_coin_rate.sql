-- Cleanse the Ocean (erudnext): the Nicked Coin 13881 becomes an uncommon drop, finding erudnext-1f46b4.
-- Run on the live database on 2026-12-26 (6 rows changed).
--
-- Six swimmers carry the coin. Four always had it (100%), Grendin Maze and Megan Tiglin had it 19% of the time. The wiki says
-- "uncommon drop" without a number. All six get 35%, the value the P2002 database has for this coin (user's choice 2026-12-26).
--
-- Each swimmer has its own loot table with nothing but the coin in it, and no other NPC uses these tables. The rate is
-- loottable_entries.probability: the server rolls it first, and mindrop 1 then gives the coin for certain. So mindrop and
-- lootdrop_entries.chance stay as they are.
--
-- It is safe to run twice: a second run changes 0 rows.
--
-- Afterwards: restart the erudnext zone. Swimmers that are already up keep the loot they spawned with.

-- Before: 19, 19, 100, 100, 100, 100
SELECT n.id, n.name, le.loottable_id, le.lootdrop_id, le.probability
FROM npc_types n JOIN loottable_entries le ON le.loottable_id = n.loottable_id
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id WHERE de.item_id = 13881 ORDER BY le.loottable_id;

UPDATE loottable_entries SET probability = 35
WHERE (loottable_id = 12419 AND lootdrop_id = 49676)  -- Megan Tiglin 24104, was 19
   OR (loottable_id = 12420 AND lootdrop_id = 49680)  -- Grendin Maze 24002, was 19
   OR (loottable_id = 88279 AND lootdrop_id = 89055)  -- Genna Lostin 24106, was 100
   OR (loottable_id = 88280 AND lootdrop_id = 89056)  -- Lenya Wisk 24000, was 100
   OR (loottable_id = 88282 AND lootdrop_id = 89059)  -- Taler Bilge 24111, was 100
   OR (loottable_id = 88284 AND lootdrop_id = 89060); -- Zip Fendil 24109, was 100
SELECT ROW_COUNT() AS changed; -- 6

-- After: 35 on all six
SELECT n.id, n.name, le.loottable_id, le.lootdrop_id, le.probability
FROM npc_types n JOIN loottable_entries le ON le.loottable_id = n.loottable_id
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id WHERE de.item_id = 13881 ORDER BY le.loottable_id;

-- To undo:
-- UPDATE loottable_entries SET probability = 19  WHERE loottable_id IN (12419, 12420) AND lootdrop_id IN (49676, 49680);
-- UPDATE loottable_entries SET probability = 100 WHERE loottable_id IN (88279, 88280, 88282, 88284) AND lootdrop_id IN (89055, 89056, 89059, 89060);
