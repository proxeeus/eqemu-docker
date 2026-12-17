-- Ranger Plane of Sky Tests, finding airplane-174d49. Run on the live database on 2026-12-17.
--
-- The Spiroc Lord (npc 71012, loottable 768) never drops the Spiroc Earth totem (20855), so the Test of the Earth can't
-- be done. The wiki has it on him only. Lootdrop 88063 is his class item and only he uses it. It always gives one item,
-- each with the same weight of 10.
--
-- necromancer_plane_of_sky.sql already added a seventh item (20785). The totem is the eighth, which lowers the share of
-- each from about 14% to 12.5%.
--
-- Afterwards: #reload loot in the zone, or restart it. The next Spiroc Lord to spawn can then have the totem.

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier)
VALUES (88063, 20855, 1, 0, 10, 1);

-- To undo:
-- DELETE FROM lootdrop_entries WHERE lootdrop_id = 88063 AND item_id = 20855;
