-- Bozinite Pestle Quest (akanon), finding akanon-737bed. Run on the live database on 2026-12-19 (new lootdrop 89464).
--
-- Afterwards: zones load loot when they boot (server/zone/zone_loot.cpp:8). kaladimb was not booted when this ran. Shared memory has no loot.
-- A Cleaner VII already up keeps the loot he spawned with.
--
-- akanon-737bed: Bozinite Pestle 13272 has no source, and Larkon Theardor takes it for the quest. The wiki names Cleaner VII
-- (npc 67088, kaladimb) as its only source and says he "does not always drop the pestle". His loot table 88170 rolls each of
-- its entries on its own probability (server/zone/loot.cpp:111):
--
--   lootdrop 88800 at 100%: Scrap Metal 13282 alone (unchanged)
--   new lootdrop      at 50%:  Bozinite Pestle 13272 alone  -> the pestle drops on half his kills, beside the scrap metal
--
-- PLACEHOLDER rate: the wiki gives none; 50% was chosen on 2026-12-19. Only Cleaner VII uses loot table 88170.

SET @chance = 50;

INSERT INTO lootdrop (name) VALUES ('88170_Cleaner_VII_Bozinite_Pestle'); -- 1 row
SET @ld = LAST_INSERT_ID();

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier)
VALUES (@ld, 13272, 1, 0, 100, 1); -- 1 row

INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (88170, @ld, 1, 1, 1, @chance); -- 1 row
