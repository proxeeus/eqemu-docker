-- Rogue Redemption (soltemple, cross-zone): sources for the two missing items, and Kizdean Gix's note.
-- Run on the live database on 2026-12-19 (note lootdrop id 89471).
--
-- Afterwards: merchant lists and loot tables are read when a zone boots, so restart commons and rivervale.
-- Run it once: a second run fails on the merchant slots (primary key) and adds a second note lootdrop to Kizdean.

-- soltemple-169a55: Sparkling Sapphire 12353 has no source. Noresa Sparkle (npc 21069, commons, merchant 500360,
-- slots 1-19 used) sells it in the P2002 DB (merchant 21069, slot 20). Base price 5000 cp x sell rate 50 = 250 pp.
-- P2002 had faction_required -100; Noresa has no primary faction (npc_faction 17134), so it makes no difference.
INSERT INTO merchantlist (merchantid, slot, item, faction_required, classes_required, probability)
VALUES (500360, 20, 12353, -1100, 65535, 100);

-- soltemple-fc54f7: Lendel's Grand Lager 12331 has no source. The wiki has it on Mac Deeppockets (npc 19087,
-- merchant 500332) and Flyndia Deeppockets (npc 19089, merchant 500333) in Rivervale; P2002 has it on Flyndia.
-- Both lists use slots 1-14.
INSERT INTO merchantlist (merchantid, slot, item, faction_required, classes_required, probability)
VALUES (500332, 15, 12331, -1100, 65535, 100),
       (500333, 15, 12331, -1100, 65535, 100);

-- soltemple-196d80: Kizdean Gix (npc 21006, commons, loottable 5562) drops the Sealed Note 18954 from lootdrop 22248,
-- which is rolled at probability 22 and then picks the note or the Rune of Nagafen 16054 50/50 (mindrop 1): ~11% each.
-- The wiki and P2002 (lootdrop 10515, chance 100) have the note always. Give it a lootdrop of its own at 100% on both
-- loottables that use 22248 (5562, and 87940 of #The_Fabled_Kizdean_Gix), take it out of 22248, and roll 22248 at 11
-- so the rune keeps its ~11%.
INSERT INTO lootdrop (name, min_expansion, max_expansion) VALUES ('5562_Kizdean_Gix_Note', -1, -1);
SET @ld = LAST_INSERT_ID();

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier, min_expansion, max_expansion)
VALUES (@ld, 18954, 1, 0, 100, 1, -1, -1);

INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (5562, @ld, 1, 1, 1, 100),
       (87940, @ld, 1, 1, 1, 100);

DELETE FROM lootdrop_entries WHERE lootdrop_id = 22248 AND item_id = 18954;
UPDATE loottable_entries SET probability = 11
WHERE lootdrop_id = 22248 AND loottable_id IN (5562, 87940) AND probability = 22;

-- Checks
SELECT merchantid, slot, item FROM merchantlist
WHERE (merchantid = 500360 AND item = 12353) OR (merchantid IN (500332, 500333) AND item = 12331);

SELECT lte.loottable_id, lte.lootdrop_id, lte.droplimit, lte.mindrop, lte.probability, lde.item_id, lde.chance
FROM loottable_entries lte JOIN lootdrop_entries lde ON lde.lootdrop_id = lte.lootdrop_id
WHERE lte.loottable_id IN (5562, 87940);
