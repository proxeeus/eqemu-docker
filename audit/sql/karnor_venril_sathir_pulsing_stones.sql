-- Venril Sathir (karnor), Pulsing Green Stone, finding burningwood-113485 (Ranger Epic Quest; the druid epic uses the stone too).
-- Run on the live database on 2026-12-24 (7 rows).
--
-- wiki:Venril_Sathir_(Triggered): the one raised from Venril Sathirs remains always drops two Pulsing Green Stones and
-- nothing else, and the normal one no longer drops the stone. The user chose the wiki's version on 2026-12-24.
--
--   loot table   NPC                                       before                       now
--   21050        Venril_Sathir (102126, triggered)         1 stone + 5 other lootdrops  2 stones, nothing else
--   1129         #Venril_Sathir (102112, every 3 days)     1 stone + 6 other lootdrops  the 6 other lootdrops
--
-- Each loot table belongs to that one NPC. Two stones: multiplier 2 rolls the lootdrop twice (server/zone/loot.cpp:101), and
-- it holds only the stone, at 100%. The stone is lore, so the two are for two different characters.
--
-- Consequence: the triggered one becomes the only source of the stone. It takes the Firefly Globe (10295) for the remains and
-- the Resurrection scroll (15392) for the spirit. The remains respawn 24 hours after a hand-in, with the depop_withtimer
-- fix in content/quests/karnor/Venril_Sathirs_remains.pl. Everything removed from 21050 still drops from the normal one.
-- The coin of 21050 (30 to 6450 copper) stays: the wiki doesn't mention coin.
--
-- A statement that changes fewer rows than noted means that the live rows differ: look first.
--
-- Afterwards: zones load loot when they boot (server/zone/zone_loot.cpp:8), so a running karnor needs a restart. A Venril
-- Sathir already up keeps the loot he spawned with.

-- Before
SELECT * FROM loottable_entries WHERE loottable_id IN (1129, 21050) ORDER BY loottable_id, lootdrop_id;

UPDATE loottable_entries SET multiplier = 2 WHERE loottable_id = 21050 AND lootdrop_id = 81939 AND multiplier = 1; -- 1 row
DELETE FROM loottable_entries WHERE loottable_id = 21050 AND lootdrop_id IN (4513, 4514, 4516, 80306, 89131); -- 5 rows
DELETE FROM loottable_entries WHERE loottable_id = 1129 AND lootdrop_id = 81939; -- 1 row

-- Undo:
-- UPDATE loottable_entries SET multiplier = 1 WHERE loottable_id = 21050 AND lootdrop_id = 81939;
-- INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES
--   (21050, 4513, 1, 1, 1, 100), (21050, 4514, 1, 1, 1, 100), (21050, 4516, 1, 1, 1, 100),
--   (21050, 80306, 1, 1, 1, 100), (21050, 89131, 1, 1, 1, 100), (1129, 81939, 1, 1, 1, 100);
