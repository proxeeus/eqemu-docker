-- North Kaladim (kaladimb): the database half of the quest fixes. Run on the live database on 2026-12-31.
--
-- 1. Miners Guild 628, findings kaladimb-a6c3cb, 8142c7, 071b78, b9695b, 51fcff and 9c38ac
--    Jeet, Mater and Diggins have faction sets without a primary faction, so they treat every player as indifferent and never pass their
--    amiable checks. This makes Miners Guild 628 (322) their primary faction. Each set belongs to one of them only.
--    Side effect: they now also dislike whoever the guild dislikes, as Founy Jestands beside them already does. Trolls, ogres, iksar and
--    dark elves start low enough with the guild to be refused or attacked.
-- 2. Spawn points, findings kaladimb-f8dab0, b7c015, 8386a8, 9992a5, 809c78 and ad3122
--    Jeet, Mater and Exterminator Vin took turns on two spots. Now each has his own:
--      Jeet  keeps group 66035 (194, 563) for himself
--      Vin   keeps group 66027 (215, 504) for himself; Myre leaves it, she is always at her own spot (226, 562), group 66013
--      Mater gets a new spot beside Jeet at 203, 564. Place and heading are from P2002, the wiki says 202 to 205, 560 to 564. The zone map has
--            the same floor there as under Jeet and Myre.
-- 3. Cromil's Remains, finding kaladimb-dbeccc
--    Cromil, the putrid skeleton 14087 in South Karana, gets a loot table of his own: what he had (table 5636: lootdrop 22544 at 22%, 1 to
--    180 copper) plus the Dwarf Bones 13332 every time, as on the wiki. The other putrid skeletons keep table 5636.
--
-- spawn2, spawngroup, spawnentry and npc_faction are MyISAM: a transaction doesn't cover them, so there is none here. Every statement checks
-- for itself whether it still has something to do, so the file is safe to run twice: a second run changes 0 rows. If the first run shows
-- another number than the comment behind it, stop and look at the live rows first.
--
-- Afterwards: restart the zones kaladimb and southkarana.

-- Before
SELECT id, name, primaryfaction FROM npc_faction WHERE id IN (2339, 16788, 16820); -- 3 rows, all 0
SELECT spawngroupID, npcID, chance FROM spawnentry WHERE spawngroupID IN (66013, 66027, 66035) ORDER BY 1, 2;
-- 66013: 67016 100 | 66027: 67006 33, 67016 33, 67019 34 | 66035: 67018 50, 67019 50
SELECT id, name, loottable_id FROM npc_types WHERE id = 14087; -- 5636

-- 1. Primary faction
UPDATE npc_faction SET primaryfaction = 322 WHERE id IN (2339, 16788, 16820) AND primaryfaction = 0;
SELECT ROW_COUNT() AS primary_factions; -- 3

-- 2. Mater's own spot first, so that he is never without one
INSERT INTO spawngroup (name)
SELECT 'kaladimb_Mater' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM spawngroup x WHERE x.name = 'kaladimb_Mater');
SELECT ROW_COUNT() AS mater_group; -- 1
SET @g = (SELECT id FROM spawngroup WHERE name = 'kaladimb_Mater');
INSERT IGNORE INTO spawnentry (spawngroupID, npcID, chance) SELECT @g, 67019, 100 FROM DUAL WHERE @g IS NOT NULL;
SELECT ROW_COUNT() AS mater_entry; -- 1
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime)
SELECT @g, 'kaladimb', 0, 203, 564, -33.38, 122.4, 600 FROM DUAL
WHERE @g IS NOT NULL AND NOT EXISTS (SELECT 1 FROM spawn2 x WHERE x.spawngroupID = @g);
SELECT ROW_COUNT() AS mater_spot; -- 1

DELETE FROM spawnentry WHERE spawngroupID = 66035 AND npcID = 67019;
SELECT ROW_COUNT() AS mater_off_jeets_spot; -- 1
UPDATE spawnentry SET chance = 100 WHERE spawngroupID = 66035 AND npcID = 67018 AND chance = 50;
SELECT ROW_COUNT() AS jeet_always; -- 1
DELETE FROM spawnentry WHERE spawngroupID = 66027 AND npcID IN (67016, 67019);
SELECT ROW_COUNT() AS myre_and_mater_off_vins_spot; -- 2
UPDATE spawnentry SET chance = 100 WHERE spawngroupID = 66027 AND npcID = 67006 AND chance = 33;
SELECT ROW_COUNT() AS vin_always; -- 1

-- 3. Cromil
INSERT INTO loottable (name, mincash, maxcash, avgcoin, done)
SELECT 'southkarana_Cromil', 1, 180, 0, 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable x WHERE x.name = 'southkarana_Cromil');
SELECT ROW_COUNT() AS cromil_table; -- 1
SET @lt = (SELECT MIN(id) FROM loottable WHERE name = 'southkarana_Cromil');
INSERT INTO lootdrop (name)
SELECT 'southkarana_Cromil_Dwarf_Bones' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'southkarana_Cromil_Dwarf_Bones');
SELECT ROW_COUNT() AS cromil_drop; -- 1
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'southkarana_Cromil_Dwarf_Bones');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 13332, 1, 0, 100);
SELECT ROW_COUNT() AS cromil_bones; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (@lt, 22544, 1, 1, 1, 22), (@lt, @ld, 1, 1, 1, 100);
SELECT ROW_COUNT() AS cromil_table_entries; -- 2
UPDATE npc_types SET loottable_id = @lt WHERE id = 14087 AND loottable_id = 5636;
SELECT ROW_COUNT() AS cromil; -- 1

-- After
SELECT id, name, primaryfaction FROM npc_faction WHERE id IN (2339, 16788, 16820); -- 3 rows, all 322
SELECT n.name, e.chance, s.x, s.y, s.z, s.heading, s.respawntime FROM spawnentry e JOIN spawn2 s ON s.spawngroupID = e.spawngroupID
JOIN npc_types n ON n.id = e.npcID WHERE e.npcID IN (67006, 67016, 67018, 67019) ORDER BY n.name; -- 4 rows: Vin, Jeet, Mater, Myre, all 100
SELECT n.id, t.mincash, t.maxcash, e.lootdrop_id, e.probability, i.item_id, i.chance FROM npc_types n JOIN loottable t ON t.id = n.loottable_id
JOIN loottable_entries e ON e.loottable_id = t.id JOIN lootdrop_entries i ON i.lootdrop_id = e.lootdrop_id
WHERE n.id = 14087 ORDER BY e.lootdrop_id, i.item_id; -- 4 rows: three of lootdrop 22544 at 22, 13332 at 100

-- To undo (then restart both zones):
-- UPDATE npc_faction SET primaryfaction = 0 WHERE id IN (2339, 16788, 16820) AND primaryfaction = 322;
-- INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (66035, 67019, 50), (66027, 67016, 33), (66027, 67019, 34);
-- UPDATE spawnentry SET chance = 50 WHERE spawngroupID = 66035 AND npcID = 67018;
-- UPDATE spawnentry SET chance = 33 WHERE spawngroupID = 66027 AND npcID = 67006;
-- DELETE s FROM spawn2 s JOIN spawngroup g ON g.id = s.spawngroupID WHERE g.name = 'kaladimb_Mater';
-- DELETE e FROM spawnentry e JOIN spawngroup g ON g.id = e.spawngroupID WHERE g.name = 'kaladimb_Mater';
-- DELETE FROM spawngroup WHERE name = 'kaladimb_Mater';
-- UPDATE npc_types SET loottable_id = 5636 WHERE id = 14087;
-- DELETE e FROM loottable_entries e JOIN loottable l ON l.id = e.loottable_id WHERE l.name = 'southkarana_Cromil';
-- DELETE FROM loottable WHERE name = 'southkarana_Cromil';
-- DELETE e FROM lootdrop_entries e JOIN lootdrop l ON l.id = e.lootdrop_id WHERE l.name = 'southkarana_Cromil_Dwarf_Bones';
-- DELETE FROM lootdrop WHERE name = 'southkarana_Cromil_Dwarf_Bones';
