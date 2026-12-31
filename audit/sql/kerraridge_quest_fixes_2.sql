-- Kerra Isle (kerraridge), second part: drops, spawns and faction for the quests that had open questions, run on the live
-- database on 2026-12-31. The first part, kerraridge_quest_fixes.sql (Sentinel Creot), ran on the live database on 2026-12-31. Values: user's choice, same day.
--
-- 1. Feskr's Supplies, finding kerraridge-79202b: Thunderhoof Mushroom (14914) can be foraged in South Karana (zone 14), as often as
--    the other item there. P2002 has the same row.
-- 2. First Test of Kejaar, finding kerraridge-79433b: killing an Erudin Emissary changes the five factions the wiki lists. The
--    amounts are Sentinel Creot's. Only the three emissaries (38049, 38056, 38147) use npc_faction 17118.
-- 3. Fish Dinner, finding kerraridge-c3a865: a darkwater piranha (25159) always drops the Raw Darkwater Piranha (wiki, P2002).
-- 4. Gnomish Toy, finding kerraridge-060ed0: Nilit's contraption (56050) gets its own loot table 2273, which no NPC uses, and the
--    toy in it goes from 19% to always (P2002; the wiki says "always?").
-- 5. Razortooth, findings kerraridge-2d7603 and kerraridge-0f935f: #Razorfish (74543) becomes Razortooth with the wiki's level, HP,
--    AC and damage, and gets loot table 87537, where the Razor Tooth always drops. He takes 5% of the spawns on the four fish spots
--    (P2002) instead of 50%.
-- 6. Priestess Mitty, finding kerraridge-29fbf6: Khonza_Mitty_of_Kerra (74116) takes 50% of the spawns on the throne (wiki), the two
--    amira priestesses keep 25% each. 30% of the time she has one of the three Rings of Opolla, so 10% per ring; that rate is a
--    guess, the wiki only says "rare". Her coin is from the wiki.
--
-- Every change only touches rows that still have the old value, so it is safe to run twice. If the first run shows another number than
-- the comment behind it, look at the live row first.
--
-- Afterwards: restart the zones kerraridge, tox, nektulos, steamfont and southkarana. NPCs that are already up stay as they are.

-- Before
SELECT id, name, level, hp, AC, mindmg, maxdmg, loottable_id FROM npc_types WHERE id IN (25159, 56050, 74116, 74543) ORDER BY id;
  -- loottable_id 0, 0, 0, 7770
SELECT spawngroupID, npcID, chance FROM spawnentry WHERE spawngroupID IN (73050, 73084) ORDER BY 1, 2; -- 4 rows, all 50
SELECT COUNT(*) AS users_2273_87537 FROM npc_types WHERE loottable_id IN (2273, 87537); -- 0

-- 1. Mushroom
INSERT INTO forage (zoneid, Itemid, level, chance, min_expansion, max_expansion)
SELECT 14, 14914, 0, 100, -1, -1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM forage f WHERE f.zoneid = 14 AND f.Itemid = 14914);
SELECT ROW_COUNT() AS mushroom; -- 1

-- 2. Emissaries: Heretics, Kerra Isle, High Council, High Guard, Merchants of Erudin
INSERT IGNORE INTO npc_faction_entries (npc_faction_id, faction_id, value, npc_value, temp) VALUES
  (17118, 265, 1, 0, 0), (17118, 382, 1, 0, 0), (17118, 266, -30, 0, 0), (17118, 267, -30, 0, 0), (17118, 289, -30, 0, 0);
SELECT ROW_COUNT() AS emissary_hits; -- 5

-- 3. Darkwater piranha
INSERT INTO loottable (name)
SELECT 'a_darkwater_piranha' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable x WHERE x.name = 'a_darkwater_piranha');
SELECT ROW_COUNT() AS piranha_table; -- 1
SET @lt = (SELECT MIN(id) FROM loottable WHERE name = 'a_darkwater_piranha');
INSERT INTO lootdrop (name)
SELECT 'a_darkwater_piranha' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'a_darkwater_piranha');
SELECT ROW_COUNT() AS piranha_drop; -- 1
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'a_darkwater_piranha');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 12318, 1, 0, 100);
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (@lt, @ld, 1, 1, 1, 100);
UPDATE npc_types SET loottable_id = @lt WHERE id = 25159 AND name = 'a_darkwater_piranha' AND loottable_id = 0;
SELECT ROW_COUNT() AS piranha; -- 1

-- 4. Nilit's contraption
UPDATE loottable_entries SET probability = 100 WHERE loottable_id = 2273 AND lootdrop_id = 9092 AND probability = 19;
SELECT ROW_COUNT() AS toy_always; -- 1
UPDATE npc_types SET loottable_id = 2273 WHERE id = 56050 AND name = 'Nilit`s_contraption' AND loottable_id = 0;
SELECT ROW_COUNT() AS contraption; -- 1

-- 5. Razortooth
UPDATE npc_types SET name = 'Razortooth', level = 25, hp = 907, AC = 107, mindmg = 2, maxdmg = 54, loottable_id = 87537
WHERE id = 74543 AND name = '#Razorfish' AND loottable_id = 7770;
SELECT ROW_COUNT() AS razortooth; -- 1
UPDATE spawnentry SET chance = 95 WHERE spawngroupID = 73050 AND npcID = 74029 AND chance = 50;
SELECT ROW_COUNT() AS spikefish_chance; -- 1
UPDATE spawnentry SET chance = 5 WHERE spawngroupID = 73050 AND npcID = 74543 AND chance = 50;
SELECT ROW_COUNT() AS razortooth_chance; -- 1

-- 6. Priestess Mitty
INSERT INTO loottable (name, mincash, maxcash)
SELECT 'Khonza_Mitty_of_Kerra', 324, 2889 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable x WHERE x.name = 'Khonza_Mitty_of_Kerra');
SELECT ROW_COUNT() AS mitty_table; -- 1
SET @lt = (SELECT MIN(id) FROM loottable WHERE name = 'Khonza_Mitty_of_Kerra');
INSERT INTO lootdrop (name)
SELECT 'Khonza_Mitty_of_Kerra_rings' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'Khonza_Mitty_of_Kerra_rings');
SELECT ROW_COUNT() AS mitty_drop; -- 1
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'Khonza_Mitty_of_Kerra_rings');
-- Silver, Gold and Copper Ring; with mindrop 1 the chances are only weights, so exactly one ring drops
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES
  (@ld, 13731, 1, 0, 10), (@ld, 13732, 1, 0, 10), (@ld, 13733, 1, 0, 10);
SELECT ROW_COUNT() AS rings; -- 3
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (@lt, @ld, 1, 1, 1, 30);
UPDATE npc_types SET loottable_id = @lt WHERE id = 74116 AND name = 'Khonza_Mitty_of_Kerra' AND loottable_id = 0;
SELECT ROW_COUNT() AS mitty_loot; -- 1
UPDATE spawnentry SET chance = 25 WHERE spawngroupID = 73084 AND npcID IN (74052, 74092) AND chance = 50;
SELECT ROW_COUNT() AS priestesses_chance; -- 2
INSERT IGNORE INTO spawnentry (spawngroupID, npcID, chance) VALUES (73084, 74116, 50);
SELECT ROW_COUNT() AS mitty_spawn; -- 1

-- After
SELECT n.id, n.name, n.level, l.name AS loottable, e.probability, i.item_id, i.chance FROM npc_types n
JOIN loottable l ON l.id = n.loottable_id JOIN loottable_entries e ON e.loottable_id = l.id
JOIN lootdrop_entries i ON i.lootdrop_id = e.lootdrop_id WHERE n.id IN (25159, 56050, 74116, 74543) ORDER BY n.id, i.item_id;
  -- 12318, 6344, the three rings (30, weight 10 each), then 6348 at 100 and Fish Scales 13076 at 15
SELECT * FROM spawnentry WHERE spawngroupID IN (73050, 73084) ORDER BY spawngroupID, npcID; -- 95, 5 and 25, 25, 50; other columns alike
SELECT faction_id, value FROM npc_faction_entries WHERE npc_faction_id = 17118 ORDER BY faction_id; -- 6 rows with 1003
SELECT * FROM forage WHERE zoneid = 14; -- 12832 and 14914

-- To undo:
-- DELETE FROM forage WHERE zoneid = 14 AND Itemid = 14914;
-- DELETE FROM npc_faction_entries WHERE npc_faction_id = 17118 AND faction_id IN (265, 266, 267, 289, 382);
-- UPDATE npc_types SET loottable_id = 0 WHERE id IN (25159, 56050, 74116);
-- UPDATE loottable_entries SET probability = 19 WHERE loottable_id = 2273 AND lootdrop_id = 9092;
-- UPDATE npc_types SET name = '#Razorfish', level = 7, hp = 165, AC = 21, mindmg = 1, maxdmg = 10, loottable_id = 7770 WHERE id = 74543;
-- DELETE FROM spawnentry WHERE spawngroupID = 73084 AND npcID = 74116;
-- UPDATE spawnentry SET chance = 50 WHERE spawngroupID IN (73050, 73084);
-- DELETE e FROM loottable_entries e JOIN loottable l ON l.id = e.loottable_id WHERE l.name IN ('a_darkwater_piranha', 'Khonza_Mitty_of_Kerra');
-- DELETE FROM loottable WHERE name IN ('a_darkwater_piranha', 'Khonza_Mitty_of_Kerra');
-- DELETE e FROM lootdrop_entries e JOIN lootdrop l ON l.id = e.lootdrop_id WHERE l.name IN ('a_darkwater_piranha', 'Khonza_Mitty_of_Kerra_rings');
-- DELETE FROM lootdrop WHERE name IN ('a_darkwater_piranha', 'Khonza_Mitty_of_Kerra_rings');
