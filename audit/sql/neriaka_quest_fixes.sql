-- Neriak - Foreign Quarter (neriaka): three missing drops for the Necromancer Words quests of the Sisters Dark.
-- Run on the live database on 2026-12-31.
--
-- 1. Charred Dagger 7036, findings neriaka-2158c8 (X`Ta Tempi, Words of Possession) and neriaka-4cd878 (X`Ta Timpi, Words of
--    Detachment): from the carrion ghouls of Unrest (63008, 63018, 63048, 63072; loot table 4193), 2.1%.
--    The rate is the wiki's: 6% of a group that drops 35% of the time. P2002 has 15%; the user chose the 2.1%.
-- 2. Eye of Guk 10526, finding neriaka-7f4391 (X`Ta Tempi, Words of Collection (Caza)): from the Guk ghoul wizards of Lower Guk
--    (66157, 66158; loot table 3588), 25%. The rate is from P2002; the wiki has none, but gives the Eye of Kor 25% too.
-- 3. Eye of Urd 10523, finding neriaka-50344d (X`Ta Tompi, Words of Dark Paths): from the urd ghoul wizards of Lower Guk
--    (66010, 66015, 66087, 66089, 66112; loot table 3580), 20%, in both the wiki and P2002.
--    It is also finding paineel-0a6d7c (The Summoning of Terror): leave out the drop at 10% that the paineel report proposes.
--
-- Only these NPCs use the three loot tables. Each item gets a lootdrop of its own, so the drops they have now keep their rates.
-- The eyes are held by the NPC (equip_item 1), like the Eyes of Kor and Jin here. The dagger isn't, like the Ebon Dagger of Unrest.
--
-- Safe to run twice: a second run changes 0 rows. If the first run shows another number than the comment behind it, look at that
-- row first.
--
-- Afterwards: restart the zones unrest and gukbottom. NPCs that are already up keep what they spawned with.

-- Before: 3580 with 14319 and 14320, 3588 with 14351 and 14352, 4193 with 16772 and 88791
SELECT loottable_id, lootdrop_id, droplimit, mindrop, probability FROM loottable_entries
WHERE loottable_id IN (3580, 3588, 4193) ORDER BY loottable_id, lootdrop_id;
-- Before: no rows, the three items drop nowhere
SELECT lootdrop_id, item_id FROM lootdrop_entries WHERE item_id IN (7036, 10523, 10526);

START TRANSACTION;

-- 1. Charred Dagger
INSERT INTO lootdrop (name)
SELECT 'unrest_a_carrion_ghoul_Charred_Dagger' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'unrest_a_carrion_ghoul_Charred_Dagger');
SELECT ROW_COUNT() AS dagger_lootdrop; -- 1
SET @dagger = (SELECT MIN(id) FROM lootdrop WHERE name = 'unrest_a_carrion_ghoul_Charred_Dagger');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@dagger, 7036, 1, 0, 100);
SELECT ROW_COUNT() AS dagger_item; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (4193, @dagger, 1, 1, 1, 2.1);
SELECT ROW_COUNT() AS dagger_loottable; -- 1

-- 2. Eye of Guk
INSERT INTO lootdrop (name)
SELECT 'gukbottom_a_guk_ghoul_wizard_Eye_of_Guk' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'gukbottom_a_guk_ghoul_wizard_Eye_of_Guk');
SELECT ROW_COUNT() AS guk_lootdrop; -- 1
SET @guk = (SELECT MIN(id) FROM lootdrop WHERE name = 'gukbottom_a_guk_ghoul_wizard_Eye_of_Guk');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@guk, 10526, 1, 1, 100);
SELECT ROW_COUNT() AS guk_item; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (3588, @guk, 1, 1, 1, 25);
SELECT ROW_COUNT() AS guk_loottable; -- 1

-- 3. Eye of Urd
INSERT INTO lootdrop (name)
SELECT 'gukbottom_an_urd_ghoul_wizard_Eye_of_Urd' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'gukbottom_an_urd_ghoul_wizard_Eye_of_Urd');
SELECT ROW_COUNT() AS urd_lootdrop; -- 1
SET @urd = (SELECT MIN(id) FROM lootdrop WHERE name = 'gukbottom_an_urd_ghoul_wizard_Eye_of_Urd');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@urd, 10523, 1, 1, 100);
SELECT ROW_COUNT() AS urd_item; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (3580, @urd, 1, 1, 1, 20);
SELECT ROW_COUNT() AS urd_loottable; -- 1

COMMIT;

-- After, 11 rows: four carrion ghouls with 7036 (2.1), two Guk wizards with 10526 (25), five urd wizards with 10523 (20)
SELECT n.id, n.name, de.item_id, i.Name AS item, le.probability, de.chance, de.equip_item FROM npc_types n
JOIN loottable_entries le ON le.loottable_id = n.loottable_id
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id
JOIN items i ON i.id = de.item_id
WHERE de.item_id IN (7036, 10523, 10526) ORDER BY n.id;

-- To undo (then restart unrest and gukbottom):
-- DELETE le, de, d FROM lootdrop d
-- JOIN lootdrop_entries de ON de.lootdrop_id = d.id JOIN loottable_entries le ON le.lootdrop_id = d.id
-- WHERE d.name IN ('unrest_a_carrion_ghoul_Charred_Dagger', 'gukbottom_a_guk_ghoul_wizard_Eye_of_Guk',
--                  'gukbottom_an_urd_ghoul_wizard_Eye_of_Urd');
