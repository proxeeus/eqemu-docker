-- Misty Thicket (misty): a source for the Giant Wasp Wing of the Bug Collection. Run on the live database on 2026-12-31.
--
-- Finding misty-5d226f: the Giant Wasp Wing 13259 is only in lootdrop 26279, on loot table 6570, which no NPC uses. This adds that
-- lootdrop to loot table 87802, used only by the giant yellowjackets (33154 and 33155), at 30%. It holds one item per drop:
-- wing 34%, Giant Wasp Venom Sac 33%, Giant Wasp Stinger 33%, so each comes at about 10% per kill. 10% for the wing is the value
-- of P2002's giant yellowjacket and the user's choice. Their other loot, with the Pristine Stinger, doesn't change.
--
-- Safe to run twice: a second run adds 0 rows. If the first run shows another number than the comment behind it, look at the live
-- rows first.
--
-- Afterwards: restart the zone misty.

-- Before
SELECT loottable_id, lootdrop_id, mindrop, droplimit, probability FROM loottable_entries WHERE loottable_id = 87802; -- 88130 and 88578, both 88
SELECT id, name, level FROM npc_types WHERE loottable_id = 87802; -- 33154 and 33155
SELECT item_id, chance FROM lootdrop_entries WHERE lootdrop_id = 26279; -- 13259 34, 13260 33, 13261 33

INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (87802, 26279, 1, 1, 1, 30);
SELECT ROW_COUNT() AS new_loot; -- 1

-- After
SELECT loottable_id, lootdrop_id, mindrop, droplimit, probability FROM loottable_entries WHERE loottable_id = 87802; -- 3 rows, 26279 at 30

-- To undo:
-- DELETE FROM loottable_entries WHERE loottable_id = 87802 AND lootdrop_id = 26279;
