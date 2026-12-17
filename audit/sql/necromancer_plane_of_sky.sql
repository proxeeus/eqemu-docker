-- Necromancer Plane of Sky Tests, finding airplane-4907c0. Run on the live database on 2026-12-17.
--
-- The Spiroc Lord (npc 71012, loottable 768) never drops Fine Cloth Raiment (20785), so the Test of Mind can't be done.
-- Lootdrop 88063 is his class item and only he uses it. It always gives one item, each with the same weight of 10.
-- Adding a seventh lowers the share of each from about 17% to about 14%.
--
-- Afterwards: #reload loot in the zone, or restart it. The next Spiroc Lord to spawn can then have the item.

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier)
VALUES (88063, 20785, 1, 0, 10, 1);

-- To undo:
-- DELETE FROM lootdrop_entries WHERE lootdrop_id = 88063 AND item_id = 20785;
