-- Toko's Head (akanon), finding akanon-482e01. Run on the live database on 2026-12-19 (new lootdrop 89466).
--
-- Afterwards: zones load loot when they boot (server/zone/zone_loot.cpp:8). oot was not booted when this ran. Shared memory has no loot.
-- A Toko already up keeps the loot he spawned with.
--
-- akanon-482e01: Tergon Brenclog takes Teir`Dal Head 13388 for the Elemental Grimoire
-- (content/quests/akanon/Tergon_Brenclog.lua:49), but nothing gives the head. The wiki (Toko_Binlittle) has Toko
-- always drop it, in a loot group of its own. His loot table 5446 has two entries in the audit snapshot:
--
--   lootdrop 21783 '5446_Toko_Binlittle_Trade': 13418 (unchanged)
--   lootdrop 21784 '5446_Toko_Binlittle_Misc':  13138, 13139, 13140, 22528 (unchanged)
--   new lootdrop    '5446_Toko_Binlittle_Quest': Teir`Dal Head 13388 alone, chance 100, probability 100, mindrop 1
--
-- Only the three Toko_Binlittle (npcs 69042, 69101, 69121, one at a time on spawn2 12208 in oot) use loot table 5446.
-- Run it once: a second run adds a second head.

INSERT INTO lootdrop (name, min_expansion, max_expansion) VALUES ('5446_Toko_Binlittle_Quest', -1, -1);
SET @ld = LAST_INSERT_ID();

INSERT INTO lootdrop_entries
  (lootdrop_id, item_id, item_charges, equip_item, chance, disabled_chance, trivial_min_level, trivial_max_level,
   multiplier, npc_min_level, npc_max_level, min_expansion, max_expansion)
VALUES (@ld, 13388, 1, 0, 100, 0, 0, 0, 1, 0, 0, -1, -1);

INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (5446, @ld, 1, 1, 1, 100);

-- Check: three loot groups on 5446, the new one holding only 13388.
SELECT lte.lootdrop_id, ld.name, lde.item_id, lde.chance, lte.probability, lte.mindrop
FROM loottable_entries lte
JOIN lootdrop ld ON ld.id = lte.lootdrop_id
JOIN lootdrop_entries lde ON lde.lootdrop_id = lte.lootdrop_id
WHERE lte.loottable_id = 5446;
