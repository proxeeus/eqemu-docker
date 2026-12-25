-- Slave Keys (crushbone), finding crushbone-7daf75. Run on the live database on 2026-12-25.
-- One transaction, to be run once: a second run stops at the insert (duplicate key) and changes nothing.
--
-- Shackle Keys 17, 19 and 20 have no source, so the female dwarf, the female wood elf and the male high elf can't be freed.
-- They go on the orc slavers next to the other keys: lootdrop 22660, used by loottable 5665 alone (npc_types 58011, 58012,
-- 58016, 58029, 58033, 58034, 58039, 58053). The wiki has all ten keys on the orc slaver (wiki:Orc_Slaver).
-- Weight 7, the same as keys 15, 16, 18 and 21-24. P2002 also gives the ten keys about equal weights.
--
-- The table drops one item, 88% of the time (droplimit 1, mindrop 1), picked by weight (server/zone/loot.cpp), so the sum
-- may pass 100. It goes from 100 to 121:              before   after
--   each key, and each other item of weight 7          6.2%     5.1%
--   the two items of weight 8 (13791, 19564)           7.0%     5.8%
--   any key at all                                    43.1%    50.9%
--
-- Afterwards: zones load loot when they boot, so a running crushbone needs a restart. NPCs already up keep their loot.

-- Before: 14 rows, sum 100, no 20017, 20019 or 20020
SELECT item_id, chance FROM lootdrop_entries WHERE lootdrop_id = 22660;

START TRANSACTION;

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier) VALUES
  (22660, 20017, 1, 0, 7, 1),
  (22660, 20019, 1, 0, 7, 1),
  (22660, 20020, 1, 0, 7, 1); -- 3 rows

COMMIT;

-- After: 17 rows, sum 121
SELECT COUNT(*), SUM(chance) FROM lootdrop_entries WHERE lootdrop_id = 22660;

-- To undo:
-- DELETE FROM lootdrop_entries WHERE lootdrop_id = 22660 AND item_id IN (20017, 20019, 20020);
