-- Rogue Plane of Sky Tests, finding airplane-f97e70. Run on the live database on 2026-12-17.
--
-- Nothing drops the Fine Wool Cloak (20991), so the Test of Stealth can't be done. The wiki has it on Bazzt Zzzt only
-- (npc 71072, loottable 87618), as "Rare" and without a number. Lootdrop 88006 holds her Bixie Stinger, and only she uses
-- it. It always gives one item, and the chances are only weights: they added up to 100 before.
--
-- The weight of 8 is a guess, copied from the Bixie Stinger. It gives the cloak about 7.4% (8 of 108) per kill. The
-- others get a little rarer: the Bixie Stinger and the Wind Tablet go from 8% to 7.4%, the rest from 7% to 6.5%.
--
-- Afterwards: #reload loot in the zone, or restart it. The next Bazzt Zzzt to spawn can then have the cloak.

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier)
VALUES (88006, 20991, 1, 0, 8, 1);

-- To undo:
-- DELETE FROM lootdrop_entries WHERE lootdrop_id = 88006 AND item_id = 20991;
