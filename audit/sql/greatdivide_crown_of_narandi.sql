-- Crown of Narandi (item 1746), class list from the wiki, finding greatdivide-677ad5. Run on the live database on 2026-12-24 (1 row).
--
-- Churn the Axeman's reward after the Ring War (10th Coldain Ring Quest).
--
--   item  name              before                                              now, from wiki:Crown_of_Narandi
--   1746  Crown of Narandi  16412 = Paladin, Ranger, Shadow Knight, Beastlord   20 = Paladin 4 + Shadow Knight 16
--
-- Known before deciding: the P2002 database has 16412 as well. Rangers (players and bots) can no longer equip the crown.
--
-- The statement only changes the row while it still has the old value, so 0 rows changed means that the live row differs:
-- look at it first.
--
-- Afterwards: items are read from shared memory, so the change shows after the stack is restarted.

-- Before
SELECT id, Name, classes FROM items WHERE id = 1746;

UPDATE items SET classes = 20 WHERE id = 1746 AND classes = 16412; -- 1 row

-- Undo:
-- UPDATE items SET classes = 16412 WHERE id = 1746;
