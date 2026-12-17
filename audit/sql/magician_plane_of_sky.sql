-- Magician Plane of Sky Tests, findings airplane-9a05fa and airplane-1541f2. Run on the live database on 2026-12-17.

-- airplane-9a05fa: the click on the Duennan Shielding Ring (11687) points at spell 7254, which doesn't exist. The wiki
-- says Harmshield, which is spell 199 here. Only the spell changes: the ring already has 1 charge, must be worn and
-- casts instantly, as on the wiki. It isn't expendable, so it stays in the inventory when the charge is used up.
--
-- Afterwards: ./eqctl shared-memory (reloads the items and restarts the zones). Rings that players already have get
-- the new click too.

UPDATE items SET clickeffect = 199 WHERE id = 11687 AND clickeffect = 7254;

-- airplane-1541f2: the Efreeti Magi Staff (20870) dropped only from the Overseer of Air. The wiki also has it on Noble
-- Dojorn (npc 71057, lootdrop 88067) and the Hand of Veeshan (npc 71060, lootdrop 3093). Only they use these lootdrops.
-- Each always gives one item, so the others get a little rarer: the staff is about 10% on Noble Dojorn and 11% on the
-- Hand of Veeshan.
--
-- Afterwards: #reload loot in the zone, or restart it.

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier)
VALUES (88067, 20870, 1, 0, 13, 1), (3093, 20870, 1, 0, 10, 1);

-- To undo:
-- UPDATE items SET clickeffect = 7254 WHERE id = 11687 AND clickeffect = 199;
-- DELETE FROM lootdrop_entries WHERE lootdrop_id IN (88067, 3093) AND item_id = 20870;
