-- Barnacle Breastplate Quest (erudnext): the diseased shark and her skin, findings erudnext-f360b5 and erudnext-c250f5.
-- Run on the live database on 2026-12-26 (NPC 24120, loot table 88454).
--
-- 1. a_diseased_shark, new NPC 24120. She has the same id in the P2002 database, and it is free here. (An automatic id would land
--    at 5,000,097, among the PlayerBots.) Copied from a_shark 24012, except:
--      level 9            the wiki only says "blue to 13". By this client's con colours only level 9 is blue up to 13 and green
--                         from 14 on. P2002 has level 8, which is already green at 12.
--      hp 200, maxdmg 20  from the wiki (P2002: 177 and 19)
--      the rest           what the other level 9 warriors here have: AC 27, resists 27, stats 93, mindmg 1, hp_regen_rate 9
-- 2. She drops the quest's own lore Shark Skin 13875 in 75% of the kills (P2002's value; the wiki says "not always").
-- 3. She takes the place of the lone young shark at -22, 67 (spawn2 25680, every 10 minutes). The wiki has an ordinary shark as
--    her placeholder and gives no rate: 50% her, 50% a_shark 24012, chosen by the user on 2026-12-26.
--    The young sharks (24110) now come from content/quests/erudnext/a_diseased_shark.lua when she dies.
-- 4. The combine takes 13875 instead of the ordinary Shark Skin 13075.
--
-- Run it once. A second run stops at the NPC with a duplicate key error and changes nothing. Checked against the shareable
-- dump of 2026-12-26 in a throwaway database.
--
-- Afterwards: restart the erudnext zone, with a_diseased_shark.lua in place. The recipe is read at every combine.

-- Before: no row, then one row (24110, 100), then one row (13075)
SELECT id, name FROM npc_types WHERE id = 24120;
SELECT spawngroupID, npcID, chance FROM spawnentry WHERE spawngroupID = 129103;
SELECT id, item_id FROM tradeskill_recipe_entries WHERE id = 124041;

START TRANSACTION;

INSERT INTO loottable (name) VALUES ('a_diseased_shark');
SET @lt = LAST_INSERT_ID();
INSERT INTO lootdrop (name) VALUES ('a_diseased_shark_skin');
SET @ld = LAST_INSERT_ID();
INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 13875, 1, 0, 75);
-- mindrop 0, because with 1 the skin would always drop
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (@lt, @ld, 1, 1, 0, 100);

INSERT INTO npc_types
  (id, name, level, hp, mindmg, maxdmg, loottable_id, AC, hp_regen_rate, MR, CR, DR, FR, PR, STR, STA, DEX, AGI, _INT, WIS, CHA,
   lastname, race, class, bodytype, gender, texture, helmtexture, size, mana_regen_rate, npc_faction_id, attack_count, special_abilities,
   aggroradius, d_melee_texture1, d_melee_texture2, ammo_idfile, prim_melee_type, sec_melee_type, ranged_type, runspeed,
   see_invis_undead, attack_delay, trackable, exclude, light, flymode, exp_mod, show_name)
SELECT
   24120, 'a_diseased_shark', 9, 200, 1, 20, @lt, 27, 9, 27, 27, 27, 27, 27, 93, 93, 93, 93, 20, 20, 93,
   lastname, race, class, bodytype, gender, texture, helmtexture, size, mana_regen_rate, npc_faction_id, attack_count, special_abilities,
   aggroradius, d_melee_texture1, d_melee_texture2, ammo_idfile, prim_melee_type, sec_melee_type, ranged_type, runspeed,
   see_invis_undead, attack_delay, trackable, exclude, light, flymode, exp_mod, show_name
FROM npc_types WHERE id = 24012; -- 1 row

UPDATE tradeskill_recipe_entries SET item_id = 13875 WHERE id = 124041 AND recipe_id = 9706 AND item_id = 13075; -- 1 row

COMMIT;

-- spawnentry is MyISAM and can't be rolled back, so it comes last
UPDATE spawnentry SET npcID = 24120, chance = 50 WHERE spawngroupID = 129103 AND npcID = 24110; -- 1 row
INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (129103, 24012, 50);                -- 1 row

-- After
SELECT n.id, n.name, n.level, n.hp, n.mindmg, n.maxdmg, le.droplimit, le.mindrop, de.item_id, de.chance
FROM npc_types n JOIN loottable_entries le ON le.loottable_id = n.loottable_id
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id WHERE n.id = 24120;                 -- 13875, 75
SELECT spawngroupID, npcID, chance FROM spawnentry WHERE spawngroupID = 129103;                 -- 24012 and 24120, 50 each
SELECT item_id, componentcount, iscontainer, successcount FROM tradeskill_recipe_entries WHERE recipe_id = 9706; -- 13875

-- Undo:
-- DELETE FROM spawnentry WHERE spawngroupID = 129103 AND npcID = 24012;
-- UPDATE spawnentry SET npcID = 24110, chance = 100 WHERE spawngroupID = 129103 AND npcID = 24120;
-- UPDATE tradeskill_recipe_entries SET item_id = 13075 WHERE id = 124041 AND item_id = 13875;
-- DELETE de FROM lootdrop_entries de JOIN lootdrop d ON d.id = de.lootdrop_id WHERE d.name = 'a_diseased_shark_skin';
-- DELETE le FROM loottable_entries le JOIN loottable t ON t.id = le.loottable_id WHERE t.name = 'a_diseased_shark';
-- DELETE FROM lootdrop WHERE name = 'a_diseased_shark_skin';
-- DELETE FROM loottable WHERE name = 'a_diseased_shark';
-- DELETE FROM npc_types WHERE id = 24120;
