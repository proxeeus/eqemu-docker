-- Crusader's Tests (cabeast, cross-zone): drops matched to the wiki. Run on the live database on 2026-12-19 (mirror lootdrop id 89470).
--
-- Afterwards: loot tables are read when a zone boots, so restart charasis and mistmoore (an NPC already up keeps
-- the loot it spawned with). Run it once: a second run adds a second mirror lootdrop to Drusella.

-- cabeast-4e9667 (1/2): Drusella Sathir (npc 105153, charasis, loottable 1017) drops either the Mirror of Self-loathing
-- 3889 or the Spirit Wracked Urn 6477 from lootdrop 4068 (mindrop 1, weights 34/33: mirror 51%). The wiki has the
-- mirror always, the urn rare. Give the mirror a lootdrop of its own at 100%, and let the urn roll on its own:
-- with mindrop 0 and droplimit 1, its chance of 33 is a real 33% (server/zone/loot.cpp:180).
-- The urn's 33% is the value already in the table; the wiki only says "Rare".
INSERT INTO lootdrop (name, min_expansion, max_expansion) VALUES ('1017_Drusella_Sathir_Mirror', -1, -1);
SET @ld = LAST_INSERT_ID();

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier, min_expansion, max_expansion)
VALUES (@ld, 3889, 1, 0, 100, 1, -1, -1);

INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (1017, @ld, 1, 1, 1, 100);

DELETE FROM lootdrop_entries WHERE lootdrop_id = 4068 AND item_id = 3889;
UPDATE loottable_entries SET mindrop = 0 WHERE loottable_id = 1017 AND lootdrop_id = 4068 AND mindrop = 1;

-- cabeast-4e9667 (2/2): Scroll V 12719 drops from a_dark_librarian (npc 59019, mistmoore, loottable 87695, the only
-- NPC on it) through lootdrop 87711 at probability 22. The wiki (A_Dark_Librarian) has 35%.
UPDATE loottable_entries SET probability = 35 WHERE loottable_id = 87695 AND lootdrop_id = 87711 AND probability = 22;

-- Checks
SELECT lte.loottable_id, lte.lootdrop_id, lte.droplimit, lte.mindrop, lte.probability, lde.item_id, lde.chance
FROM loottable_entries lte JOIN lootdrop_entries lde ON lde.lootdrop_id = lte.lootdrop_id
WHERE (lte.loottable_id = 1017 AND lte.lootdrop_id <> 4065) OR (lte.loottable_id = 87695 AND lte.lootdrop_id = 87711);
