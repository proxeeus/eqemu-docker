-- Chief Kalan (cobaltscar), Bulthar Trunks, finding cobaltscar-8e97c8. Run on the live database on 2026-12-20.
--
-- Normal bulthars (a_bulthar 117009/117010/117016, loottable 3529) drop the Herd Leaders Trunk 30068,
-- which Chief Kalan exchanges for the Runed Othmir Spear 22817. wiki:Bulthar_Trunks gives that trunk to
-- a bulthar herdleader (117015, lootdrop 87940, 20%) only. This takes it out of the normal bulthars'
-- misc lootdrop. The herdleader and the enthralled bulthars in sirens (lootdrop 25452) are left alone.
--
-- Lootdrop 14116 has droplimit 1, mindrop 1, probability 90: one item is picked by weight out of the
-- remaining entries (server/zone/loot.cpp:196). Removing the 16-weight entry leaves a total weight of 84,
-- so each remaining item becomes more likely:
--
--   Bulthar Trunk 30067 and 25819/25820/25825 (weight 17):  15.3% -> about 18.2%
--   30097 (weight 16):                                      14.4% -> about 17.1%
--
-- Afterwards: the zone keeps loot tables in memory (server/zone/zone_loot.cpp); run #reload loot in game
-- or restart cobaltscar. Bulthars already up keep the loot they spawned with.

DELETE FROM lootdrop_entries WHERE lootdrop_id = 14116 AND item_id = 30068;
