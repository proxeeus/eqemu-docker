-- Shaman Plane of Sky Tests, findings airplane-137c13 and airplane-d79c75. Run on the live database on 2026-12-17.
--
-- Both lootdrops always give one item, and the chances are only weights: each adds up to 100 before this. The wiki
-- names the bosses but gives no drop rates, so the weights are copied from the neighbours.
--
-- Afterwards: #reload loot in the zone, or restart it. The next boss to spawn can then have the item.

-- airplane-137c13: nothing drops the Spiritualist's Ring (20844), so the Test of Snake can't be done. The wiki has it on
-- the Sister of the Spire only (npc 71076, loottable 6679). Lootdrop 87966 holds class items of hers (Sphinxian Ring,
-- Amethyst Amulet, Djinni Stave), and only she uses it. A weight of 9 gives the ring about 8.3% (9 of 109) per kill.

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier)
VALUES (87966, 20844, 1, 0, 9, 1);

-- airplane-d79c75: nothing drops the Symbol of Veeshan (20847), so the Test of the Witch Doctor can't be done. The wiki
-- has it on the Eye of Veeshan only (npc 71065, loottable 6673). Lootdrop 88040 holds class items of its own, and only it
-- uses it. A weight of 11 gives the symbol about 9.9% (11 of 111) per kill.

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier)
VALUES (88040, 20847, 1, 0, 11, 1);

-- To undo:
-- DELETE FROM lootdrop_entries WHERE lootdrop_id = 87966 AND item_id = 20844;
-- DELETE FROM lootdrop_entries WHERE lootdrop_id = 88040 AND item_id = 20847;
