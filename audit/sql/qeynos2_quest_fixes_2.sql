-- North Qeynos (qeynos2): the database half of the eight quests that had open questions. Run on the live DB on 2026-12-31.
--
-- 1. Frostbite's Fish, qeynos2-1e3763: both Frostbites (12082, 12154) drop the Koalindl Fish 25% of the time (wiki). They had no loot.
-- 2. Package from Lomarc, qeynos2-4a6fc0: Lomarc (1190) always drops the Kerran Doll. He had no loot.
-- 3. Putrid Skeletons, qeynos2-7be48d: three new items with the wiki's stats: Pouch of Evidence 13720, Shield of Nife 13721, Skullcap of
--    Rodcet Nife 13723. Icons and looks are borrowed from Rat Head, Round Shield and Cloth Cap.
-- 4. Badge 1, qeynos2-144753 and dbf9b7: Donally (1197) always drops his head. Guard Sylus gets his second self for Willie (1314), and the
--    walks of the guards and the prisoners (grids 64 to 67) are there. NPC and grids from P2002.
-- 5. Badge 3, qeynos2-865552 and 026c11: the NPCs of the rat test (2177 to 2181, from P2002), and the gnome always has all three jars (wiki).
--    The client has no fourth rat skin, so the enchanted rat uses the second one. The tiles are bigger than in P2002, to click them easily.
-- 6. Badge 4, qeynos2-636ea0: Guard Helminth, the corrupt one, the sentry, the necromancer and Azibelle (45206 to 45210). Levels, damage and
--    loot from P2002. From the wiki: the sentry and Azibelle are shadow knights, she has a pet and 5000 hit points (P2002: 3000), and the
--    faction hits of the sentry and Azibelle. The investigator in the sewers lies on the ground.
--
-- Safe to run twice: a second run changes 0 rows. spawn2, grid and grid_entries are MyISAM, so there is no transaction around this.
--
-- Afterwards: ./eqctl shared-memory (new items; it restarts the zones too).

-- Before
SELECT COUNT(*) AS ids_that_must_be_free FROM npc_types WHERE id IN (1314, 2177, 2178, 2179, 2180, 2181, 45206, 45207, 45208, 45209, 45210); -- 0
SELECT COUNT(*) AS items_that_must_be_free FROM items WHERE id IN (13720, 13721, 13723); -- 0
SELECT COUNT(*) AS grids_that_must_be_free FROM grid WHERE zoneid = 1 AND id BETWEEN 64 AND 67; -- 0
SELECT COUNT(*) AS waypoints_that_must_be_free FROM grid_entries WHERE zoneid = 1 AND gridid BETWEEN 64 AND 67; -- 0
SELECT id, name, loottable_id FROM npc_types WHERE id IN (1190, 1197, 12082, 12154); -- all 0
SELECT loottable_id, lootdrop_id, droplimit, mindrop, probability FROM loottable_entries WHERE loottable_id IN (516, 596, 654); -- 19, 19, 50
SELECT id, zone, animation FROM spawn2 WHERE id = 1155; -- qcat, 0

-- 1. Frostbite's fish. Lootdrop 21943 is the Koalindl's: only the fish.
INSERT INTO loottable (name, mincash, maxcash, avgcoin, done)
SELECT 'Frostbite_Koalindl_Fish', 0, 0, 0, 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable WHERE name = 'Frostbite_Koalindl_Fish');
SELECT ROW_COUNT() AS frostbite_loottable; -- 1
SET @fish = (SELECT id FROM loottable WHERE name = 'Frostbite_Koalindl_Fish');
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
SELECT @fish, 21943, 1, 1, 1, 25 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable_entries WHERE loottable_id = @fish);
SELECT ROW_COUNT() AS frostbite_entry; -- 1
UPDATE npc_types SET loottable_id = @fish WHERE id IN (12082, 12154) AND name = 'Frostbite' AND loottable_id = 0;
SELECT ROW_COUNT() AS frostbites; -- 2

-- 2. Lomarc's doll
INSERT INTO lootdrop (name)
SELECT 'Lomarc_Kerran_Doll' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'Lomarc_Kerran_Doll');
SELECT ROW_COUNT() AS lomarc_lootdrop; -- 1
SET @doll_drop = (SELECT id FROM lootdrop WHERE name = 'Lomarc_Kerran_Doll');
INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance)
SELECT @doll_drop, 13716, 1, 0, 100 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop_entries WHERE lootdrop_id = @doll_drop);
SELECT ROW_COUNT() AS lomarc_doll; -- 1
INSERT INTO loottable (name, mincash, maxcash, avgcoin, done)
SELECT 'Lomarc_Kerran_Doll', 0, 0, 0, 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable WHERE name = 'Lomarc_Kerran_Doll');
SELECT ROW_COUNT() AS lomarc_loottable; -- 1
SET @doll = (SELECT id FROM loottable WHERE name = 'Lomarc_Kerran_Doll');
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
SELECT @doll, @doll_drop, 1, 1, 1, 100 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable_entries WHERE loottable_id = @doll);
SELECT ROW_COUNT() AS lomarc_entry; -- 1
UPDATE npc_types SET loottable_id = @doll WHERE id = 1190 AND name = 'Lomarc' AND loottable_id = 0;
SELECT ROW_COUNT() AS lomarcs; -- 1

-- 3. The three items of Putrid Skeletons
DROP TEMPORARY TABLE IF EXISTS q2_items;
CREATE TEMPORARY TABLE q2_items AS SELECT * FROM items WHERE id IN (13717, 9002, 1001);
UPDATE q2_items SET id = 13720, Name = 'Pouch of Evidence', lore = 'Pouch of Evidence', magic = 1, loregroup = -1, nodrop = 1, norent = 1,
  weight = 50, size = 3, classes = 65535, races = 65535, slots = 0, ac = 0, acha = -5, dr = -10 WHERE id = 13717;
UPDATE q2_items SET id = 13721, Name = 'Shield of Nife', lore = 'Shield of Nife', magic = 1, loregroup = -1, nodrop = 1, norent = 1,
  weight = 75, size = 3, classes = 6, races = 65, slots = 16384, ac = 11, astr = -1, asta = 1, awis = 1, acha = 1, hp = 10, dr = 3, mr = 10, pr = 3
  WHERE id = 9002;
UPDATE q2_items SET id = 13723, Name = 'Skullcap of Rodcet Nife', lore = 'Skullcap of Rodcet Nife', magic = 0, loregroup = -1, nodrop = 1, norent = 1,
  weight = 2, size = 1, classes = 15343, races = 80, slots = 4, ac = 1, hp = 4, dr = 4 WHERE id = 1001;
INSERT INTO items SELECT q.* FROM q2_items q WHERE q.id IN (13720, 13721, 13723) AND NOT EXISTS (SELECT 1 FROM items i WHERE i.id = q.id);
SELECT ROW_COUNT() AS new_items; -- 3
DROP TEMPORARY TABLE q2_items;

-- 4. Badge 1: Donally's head, the second Guard Sylus, the walks
UPDATE loottable_entries SET probability = 100 WHERE loottable_id = 516 AND lootdrop_id = 2064 AND probability = 19;
SELECT ROW_COUNT() AS donally_head_certain; -- 1
UPDATE npc_types SET loottable_id = 516 WHERE id = 1197 AND name = '#Donally_Stultz' AND loottable_id = 0;
SELECT ROW_COUNT() AS donallys; -- 1

DROP TEMPORARY TABLE IF EXISTS q2_npcs;
CREATE TEMPORARY TABLE q2_npcs AS SELECT * FROM npc_types WHERE id = 1182;
UPDATE q2_npcs SET id = 1314, name = 'Guard_Sylus';
INSERT INTO npc_types SELECT q.* FROM q2_npcs q WHERE NOT EXISTS (SELECT 1 FROM npc_types n WHERE n.id = q.id);
SELECT ROW_COUNT() AS second_sylus; -- 1
DROP TEMPORARY TABLE q2_npcs;

-- type 6: one way, then gone. type2 1: full pauses.
INSERT INTO grid (id, zoneid, type, type2)
SELECT n.id, 1, 6, 1 FROM (SELECT 64 AS id UNION SELECT 65 UNION SELECT 66 UNION SELECT 67) n
WHERE NOT EXISTS (SELECT 1 FROM grid g WHERE g.zoneid = 1 AND g.id = n.id);
SELECT ROW_COUNT() AS new_grids; -- 4
SET @walks = (SELECT COUNT(*) FROM grid_entries WHERE zoneid = 1 AND gridid BETWEEN 64 AND 67);
INSERT INTO grid_entries (gridid, zoneid, number, x, y, z, heading, pause)
SELECT w.* FROM (
  SELECT 64 AS gridid, 1 AS zoneid, 1 AS number, -246 AS x, 145 AS y, 3 AS z, -1 AS heading, 0 AS pause
  UNION ALL SELECT 64, 1, 2, -272, 147, 3.1, -1, 0
  UNION ALL SELECT 64, 1, 3, -273, 189, 3.1, -1, 0
  UNION ALL SELECT 64, 1, 4, -292, 190, 3.1, -1, 0
  UNION ALL SELECT 64, 1, 5, -298, 203, 3.1, -1, 5
  UNION ALL SELECT 64, 1, 6, -292, 190, 3.1, -1, 0
  UNION ALL SELECT 64, 1, 7, -273, 189, 3.1, -1, 0
  UNION ALL SELECT 64, 1, 8, -272, 147, 3.1, -1, 0
  UNION ALL SELECT 64, 1, 9, -215, 151, 3.1, -1, 0
  UNION ALL SELECT 64, 1, 10, -225, 312, 3.1, -1, 0
  UNION ALL SELECT 64, 1, 11, -272, 311, 2.1, -1, 0
  UNION ALL SELECT 64, 1, 12, -286, 303, 3.1, -1, 0
  UNION ALL SELECT 64, 1, 13, -341, 303, 3.1, -1, 0
  UNION ALL SELECT 64, 1, 14, -342, 355, 3.1, -1, 0
  UNION ALL SELECT 64, 1, 15, -409, 426, 3.1, -1, 0
  UNION ALL SELECT 65, 1, 1, -298, 203, 3.1, -1, 5
  UNION ALL SELECT 65, 1, 2, -292, 190, 3.1, -1, 0
  UNION ALL SELECT 65, 1, 3, -273, 189, 3.1, -1, 0
  UNION ALL SELECT 65, 1, 4, -272, 147, 3.1, -1, 0
  UNION ALL SELECT 65, 1, 5, -215, 151, 3.1, -1, 0
  UNION ALL SELECT 65, 1, 6, -225, 312, 3.1, -1, 0
  UNION ALL SELECT 65, 1, 7, -272, 311, 2.1, -1, 0
  UNION ALL SELECT 65, 1, 8, -286, 303, 3.1, -1, 0
  UNION ALL SELECT 65, 1, 9, -341, 303, 3.1, -1, 0
  UNION ALL SELECT 65, 1, 10, -342, 355, 3.1, -1, 0
  UNION ALL SELECT 65, 1, 11, -409, 426, 3.1, -1, 0
  UNION ALL SELECT 66, 1, 1, -413, 50, -25, -1, 0
  UNION ALL SELECT 66, 1, 2, -413, 76, -25, -1, 0
  UNION ALL SELECT 66, 1, 3, -437, 76, -25, -1, 0
  UNION ALL SELECT 66, 1, 4, -440, 3, -25, -1, 0
  UNION ALL SELECT 66, 1, 5, -431, 3, -25, -1, 5
  UNION ALL SELECT 66, 1, 6, -440, 3, -25, -1, 0
  UNION ALL SELECT 66, 1, 7, -437, 76, -25, -1, 0
  UNION ALL SELECT 66, 1, 8, -413, 76, -24, -1, 0
  UNION ALL SELECT 66, 1, 9, -413, 50, -24, -1, 0
  UNION ALL SELECT 66, 1, 10, -387, 50, -24, -1, 0
  UNION ALL SELECT 66, 1, 11, -366, 123, -10, -1, 0
  UNION ALL SELECT 66, 1, 12, -435, 117, 4, -1, 0
  UNION ALL SELECT 66, 1, 13, -435, 54, 4, -1, 0
  UNION ALL SELECT 66, 1, 14, -285, 31, 4, -1, 0
  UNION ALL SELECT 66, 1, 15, -272, 147, 3.1, -1, 0
  UNION ALL SELECT 66, 1, 16, -215, 151, 3.1, -1, 0
  UNION ALL SELECT 66, 1, 17, -225, 312, 3.1, -1, 0
  UNION ALL SELECT 66, 1, 18, -272, 311, 2.1, -1, 0
  UNION ALL SELECT 66, 1, 19, -286, 303, 3.1, -1, 0
  UNION ALL SELECT 66, 1, 20, -341, 303, 3.1, -1, 0
  UNION ALL SELECT 66, 1, 21, -342, 355, 3.1, -1, 0
  UNION ALL SELECT 66, 1, 22, -409, 426, 3.1, -1, 0
  UNION ALL SELECT 67, 1, 1, -431, 3, -25, -1, 0
  UNION ALL SELECT 67, 1, 2, -440, 3, -24, -1, 0
  UNION ALL SELECT 67, 1, 3, -437, 76, -24, -1, 0
  UNION ALL SELECT 67, 1, 4, -413, 76, -24, -1, 0
  UNION ALL SELECT 67, 1, 5, -413, 50, -24, -1, 0
  UNION ALL SELECT 67, 1, 6, -387, 50, -24, -1, 0
  UNION ALL SELECT 67, 1, 7, -366, 123, -10, -1, 0
  UNION ALL SELECT 67, 1, 8, -435, 117, 4, -1, 0
  UNION ALL SELECT 67, 1, 9, -435, 54, 4, -1, 0
  UNION ALL SELECT 67, 1, 10, -285, 31, 4, -1, 0
  UNION ALL SELECT 67, 1, 11, -272, 147, 3.1, -1, 0
  UNION ALL SELECT 67, 1, 12, -215, 151, 3.1, -1, 0
  UNION ALL SELECT 67, 1, 13, -225, 312, 3.1, -1, 0
  UNION ALL SELECT 67, 1, 14, -272, 311, 2.1, -1, 0
  UNION ALL SELECT 67, 1, 15, -286, 303, 3.1, -1, 0
  UNION ALL SELECT 67, 1, 16, -341, 303, 3.1, -1, 0
  UNION ALL SELECT 67, 1, 17, -342, 355, 3.1, -1, 0
  UNION ALL SELECT 67, 1, 18, -409, 426, 3.1, -1, 0
) w WHERE @walks = 0;
SELECT ROW_COUNT() AS new_waypoints; -- 66

-- 5. Badge 3: the rat test and the gnome's jars
CREATE TEMPORARY TABLE q2_npcs AS SELECT * FROM npc_types WHERE id = 2011; -- a_large_rat
UPDATE q2_npcs SET level = 10, class = 1, gender = 2, texture = 0, helmtexture = 0, size = 6, hp = 228, hp_regen_rate = 10, mana = 0, loottable_id = 0,
  npc_spells_id = 0, npc_faction_id = 0, merchant_id = 0, mindmg = 1, maxdmg = 22, AC = 37, qglobal = 0, npc_aggro = 0, emoteid = 0, runspeed = 1.25,
  special_abilities = '19,1^20,1^21,1^22,1^23,1^24,1^25,1^28,1^35,1', skip_global_loot = 1, trackable = 0;
CREATE TEMPORARY TABLE q2_rats AS SELECT * FROM q2_npcs;
UPDATE q2_rats SET id = 2177, name = '#tile', race = 127, bodytype = 1, gender = 0, size = 5;
INSERT INTO npc_types SELECT q.* FROM q2_rats q WHERE NOT EXISTS (SELECT 1 FROM npc_types n WHERE n.id = q.id);
SELECT ROW_COUNT() AS tile; -- 1
UPDATE q2_rats SET id = 2178, name = '#game_spawner', race = 127, bodytype = 67, gender = 2, size = 6, level = 60;
INSERT INTO npc_types SELECT q.* FROM q2_rats q WHERE NOT EXISTS (SELECT 1 FROM npc_types n WHERE n.id = q.id);
SELECT ROW_COUNT() AS game_spawner; -- 1
UPDATE q2_npcs SET id = 2179, name = '#Diseased_Rat', race = 36, bodytype = 1, texture = 2;
INSERT INTO npc_types SELECT q.* FROM q2_npcs q WHERE NOT EXISTS (SELECT 1 FROM npc_types n WHERE n.id = q.id);
SELECT ROW_COUNT() AS diseased_rat; -- 1
UPDATE q2_npcs SET id = 2180, name = '#Healthy_Rat', texture = 0;
INSERT INTO npc_types SELECT q.* FROM q2_npcs q WHERE NOT EXISTS (SELECT 1 FROM npc_types n WHERE n.id = q.id);
SELECT ROW_COUNT() AS healthy_rat; -- 1
UPDATE q2_npcs SET id = 2181, name = '#Enchanted_Rat', texture = 1;
INSERT INTO npc_types SELECT q.* FROM q2_npcs q WHERE NOT EXISTS (SELECT 1 FROM npc_types n WHERE n.id = q.id);
SELECT ROW_COUNT() AS enchanted_rat; -- 1
DROP TEMPORARY TABLE q2_npcs;
DROP TEMPORARY TABLE q2_rats;

UPDATE loottable_entries SET droplimit = 0, mindrop = 0, probability = 100 WHERE loottable_id = 654 AND lootdrop_id = 2616 AND probability = 50;
SELECT ROW_COUNT() AS gnome_table; -- 1
UPDATE lootdrop_entries SET chance = 100 WHERE lootdrop_id = 2616 AND item_id IN (2584, 2585, 2586) AND chance < 100;
SELECT ROW_COUNT() AS gnome_jars; -- 3

-- 6. Badge 4: the five NPCs, their loot, and the investigator on the ground
UPDATE loottable_entries SET probability = 100 WHERE loottable_id = 596 AND lootdrop_id = 2384 AND probability = 19;
SELECT ROW_COUNT() AS azibelle_head_certain; -- 1
INSERT INTO lootdrop (name) SELECT n.name FROM (SELECT 'Badge4_Rotting_Sentry' AS name UNION SELECT 'Badge4_Necromancer') n
WHERE NOT EXISTS (SELECT 1 FROM lootdrop l WHERE l.name = n.name);
SELECT ROW_COUNT() AS badge4_lootdrops; -- 2
INSERT INTO loottable (name, mincash, maxcash, avgcoin, done)
SELECT n.name, 0, 0, 0, 0 FROM (SELECT 'Badge4_Rotting_Sentry' AS name UNION SELECT 'Badge4_Necromancer') n
WHERE NOT EXISTS (SELECT 1 FROM loottable l WHERE l.name = n.name);
SELECT ROW_COUNT() AS badge4_loottables; -- 2
INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance)
SELECT l.id, IF(l.name = 'Badge4_Necromancer', 1334, 24707), 1, 1, 100 FROM lootdrop l WHERE l.name IN ('Badge4_Rotting_Sentry', 'Badge4_Necromancer')
AND NOT EXISTS (SELECT 1 FROM lootdrop_entries e WHERE e.lootdrop_id = l.id); -- Damask Robe, Ivory Handled Falchion
SELECT ROW_COUNT() AS badge4_items; -- 2
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
SELECT t.id, l.id, 1, 1, 1, 100 FROM loottable t JOIN lootdrop l ON l.name = t.name WHERE t.name IN ('Badge4_Rotting_Sentry', 'Badge4_Necromancer')
AND NOT EXISTS (SELECT 1 FROM loottable_entries e WHERE e.loottable_id = t.id);
SELECT ROW_COUNT() AS badge4_entries; -- 2
SET @sentry = (SELECT id FROM loottable WHERE name = 'Badge4_Rotting_Sentry');
SET @necro = (SELECT id FROM loottable WHERE name = 'Badge4_Necromancer');

CREATE TEMPORARY TABLE q2_npcs AS SELECT * FROM npc_types WHERE id = 45015; -- Argyn_Shieldstan
UPDATE q2_npcs SET id = 45206, name = '#Guard_Helminth', level = 35, race = 71, class = 1, texture = 1, helmtexture = 1, size = 6, hp = 1715,
  hp_regen_rate = 35, mindmg = 15, maxdmg = 75, AC = 153, attack_delay = 29, loottable_id = 0, npc_faction_id = 0, special_abilities = '10,1', aggroradius = 70;
INSERT INTO npc_types SELECT q.* FROM q2_npcs q WHERE NOT EXISTS (SELECT 1 FROM npc_types n WHERE n.id = q.id);
SELECT ROW_COUNT() AS helminth; -- 1
UPDATE q2_npcs SET id = 45207, name = '#Corrupt_Guard_Helminth', level = 50, hp = 4000, hp_regen_rate = 50, mindmg = 45, maxdmg = 133, AC = 200,
  attack_delay = 20, npc_faction_id = 19471; -- KOS, no faction hits
INSERT INTO npc_types SELECT q.* FROM q2_npcs q WHERE NOT EXISTS (SELECT 1 FROM npc_types n WHERE n.id = q.id);
SELECT ROW_COUNT() AS corrupt_helminth; -- 1
UPDATE q2_npcs SET id = 45208, name = '#a_rotting_sentry', level = 32, race = 70, class = 5, bodytype = 3, texture = 0, helmtexture = 0, hp = 1800,
  hp_regen_rate = 32, mindmg = 15, maxdmg = 69, AC = 150, attack_delay = 29, see_invis = 1, loottable_id = @sentry, npc_faction_id = 20081,
  npc_spells_id = 9; -- shadow knight spells without a pet
INSERT INTO npc_types SELECT q.* FROM q2_npcs q WHERE NOT EXISTS (SELECT 1 FROM npc_types n WHERE n.id = q.id);
SELECT ROW_COUNT() AS sentry; -- 1
UPDATE q2_npcs SET id = 45209, name = '#a_necromancer', level = 34, race = 1, class = 1, bodytype = 1, texture = 3, hp = 1604, hp_regen_rate = 34,
  mindmg = 14, maxdmg = 71, see_invis = 0, loottable_id = @necro, npc_spells_id = 0;
INSERT INTO npc_types SELECT q.* FROM q2_npcs q WHERE NOT EXISTS (SELECT 1 FROM npc_types n WHERE n.id = q.id);
SELECT ROW_COUNT() AS necromancer; -- 1
UPDATE q2_npcs SET id = 45210, name = '#Azibelle_Spavin', level = 45, class = 5, gender = 1, texture = 1, hp = 5000, hp_regen_rate = 45, mindmg = 35,
  maxdmg = 134, AC = 200, attack_delay = 25, loottable_id = 596, npc_spells_id = 221; -- shadow knight spells with a pet
INSERT INTO npc_types SELECT q.* FROM q2_npcs q WHERE NOT EXISTS (SELECT 1 FROM npc_types n WHERE n.id = q.id);
SELECT ROW_COUNT() AS azibelle; -- 1
DROP TEMPORARY TABLE q2_npcs;

UPDATE spawn2 SET animation = 3 WHERE id = 1155 AND zone = 'qcat' AND animation = 0; -- 3 = lying down
SELECT ROW_COUNT() AS investigator_lies_down; -- 1

-- After
SELECT id, name, level, race, class, texture, size, hp, mindmg, maxdmg, loottable_id, npc_spells_id, npc_faction_id FROM npc_types
WHERE id IN (1190, 1197, 1314, 2177, 2178, 2179, 2180, 2181, 12082, 12154, 45206, 45207, 45208, 45209, 45210);
SELECT n.name, te.probability, te.droplimit, de.chance, i.Name AS item FROM npc_types n JOIN loottable_entries te ON te.loottable_id = n.loottable_id
JOIN lootdrop_entries de ON de.lootdrop_id = te.lootdrop_id JOIN items i ON i.id = de.item_id
WHERE n.id IN (1190, 1197, 12008, 12082, 12154, 45208, 45209, 45210); -- 10 rows
SELECT id, Name, icon, ac, hp, slots, classes, races, weight FROM items WHERE id IN (13720, 13721, 13723);
SELECT gridid, COUNT(*) AS waypoints FROM grid_entries WHERE zoneid = 1 AND gridid BETWEEN 64 AND 67 GROUP BY gridid; -- 15, 11, 22, 18

-- Undo
-- UPDATE npc_types SET loottable_id = 0 WHERE id IN (1190, 1197, 12082, 12154);
-- DELETE FROM npc_types WHERE id IN (1314, 2177, 2178, 2179, 2180, 2181, 45206, 45207, 45208, 45209, 45210);
-- DELETE FROM items WHERE id IN (13720, 13721, 13723);
-- DELETE FROM grid WHERE zoneid = 1 AND id BETWEEN 64 AND 67;
-- DELETE FROM grid_entries WHERE zoneid = 1 AND gridid BETWEEN 64 AND 67;
-- DELETE e FROM lootdrop_entries e JOIN lootdrop l ON l.id = e.lootdrop_id WHERE l.name IN ('Lomarc_Kerran_Doll', 'Badge4_Rotting_Sentry', 'Badge4_Necromancer');
-- DELETE FROM lootdrop WHERE name IN ('Lomarc_Kerran_Doll', 'Badge4_Rotting_Sentry', 'Badge4_Necromancer');
-- DELETE e FROM loottable_entries e JOIN loottable t ON t.id = e.loottable_id
--   WHERE t.name IN ('Frostbite_Koalindl_Fish', 'Lomarc_Kerran_Doll', 'Badge4_Rotting_Sentry', 'Badge4_Necromancer');
-- DELETE FROM loottable WHERE name IN ('Frostbite_Koalindl_Fish', 'Lomarc_Kerran_Doll', 'Badge4_Rotting_Sentry', 'Badge4_Necromancer');
-- UPDATE loottable_entries SET probability = 19 WHERE loottable_id = 516 AND lootdrop_id = 2064 OR loottable_id = 596 AND lootdrop_id = 2384;
-- UPDATE loottable_entries SET droplimit = 1, mindrop = 1, probability = 50 WHERE loottable_id = 654 AND lootdrop_id = 2616;
-- UPDATE lootdrop_entries SET chance = IF(item_id = 2584, 34, 33) WHERE lootdrop_id = 2616;
-- UPDATE spawn2 SET animation = 0 WHERE id = 1155;
