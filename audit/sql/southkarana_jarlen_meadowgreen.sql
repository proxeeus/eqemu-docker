-- The Bread Shipment quests: Jarlen Meadowgreen in South Karana, finding freporte-c574a9.
-- Run on the live database on 2026-12-27 (NPC 14170, spawn2 227655).
--
-- Jarlen sells the Bag of Bread Loaves 1838 for 2 gold (content/quests/southkarana/Jarlen_Meadowgreen.lua). All the Bread
-- Shipment quests need him, but so far only the one in East Freeport (Innkeep Nasumi) takes the bread.
--
-- NPC 14170, a free id. (An automatic id would land at 5,000,097, among the PlayerBots.) He is a copy of his brother Ulan 14073,
-- who is level 30 and has no faction, but as an ordinary warrior like Shakrn instead of a merchant.
--   place     x -2248.15, y 86.5, z -0.03 from the wiki. That is inside the brothers' tent, on the same floor as Ulan and Shakrn.
--   level 30  the wiki only says "less than 31"
--   heading 0 unknown; this way he faces his brothers
--   respawn   10 minutes, as his brothers have
--   Not built: his walk to the fire pit. The wiki has no path and no text for it.
--
-- Run it once. A second run stops at the NPC with a duplicate key error and changes nothing.
--
-- Afterwards: restart the southkarana zone, with Jarlen_Meadowgreen.lua in place.

-- Before: only 14073, and 0 spawn groups
SELECT id, name FROM npc_types WHERE id IN (14073, 14170) OR name = 'Jarlen_Meadowgreen';
SELECT COUNT(*) AS jarlen_groups FROM spawngroup WHERE name = 'southkarana_Jarlen_Meadowgreen';

INSERT INTO npc_types
  (id, name, class, merchant_id,
   lastname, level, race, bodytype, hp, gender, texture, helmtexture, size, hp_regen_rate, mana_regen_rate, npc_faction_id,
   mindmg, maxdmg, attack_count, special_abilities, aggroradius, face, luclin_eyecolor2, ammo_idfile, prim_melee_type, sec_melee_type,
   ranged_type, runspeed, MR, CR, DR, FR, PR, see_invis_undead, AC, attack_delay, STR, STA, DEX, AGI, _INT, WIS, CHA,
   trackable, exclude, flymode, exp_mod, show_name)
SELECT
   14170, 'Jarlen_Meadowgreen', 1, 0,
   lastname, level, race, bodytype, hp, gender, texture, helmtexture, size, hp_regen_rate, mana_regen_rate, npc_faction_id,
   mindmg, maxdmg, attack_count, special_abilities, aggroradius, face, luclin_eyecolor2, ammo_idfile, prim_melee_type, sec_melee_type,
   ranged_type, runspeed, MR, CR, DR, FR, PR, see_invis_undead, AC, attack_delay, STR, STA, DEX, AGI, _INT, WIS, CHA,
   trackable, exclude, flymode, exp_mod, show_name
FROM npc_types WHERE id = 14073;
SELECT ROW_COUNT() AS new_npc; -- 1

-- The spawn tables are MyISAM and can't be rolled back, so they come last
INSERT INTO spawngroup (name) VALUES ('southkarana_Jarlen_Meadowgreen');
SET @sg = LAST_INSERT_ID();
INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (@sg, 14170, 100);
INSERT INTO spawn2 (spawngroupID, zone, x, y, z, heading, respawntime) VALUES (@sg, 'southkarana', -2248.15, 86.5, -0.03, 0, 600);

-- After: one row, level 30, class 1, race 16, merchant 0, chance 100, the place above, 600
SELECT n.id, n.name, n.level, n.class, n.race, n.hp, n.merchant_id, e.chance, s.id AS spawn2, s.zone, s.x, s.y, s.z, s.heading, s.respawntime
FROM npc_types n JOIN spawnentry e ON e.npcID = n.id JOIN spawn2 s ON s.spawngroupID = e.spawngroupID WHERE n.id = 14170;

-- To undo (then restart southkarana):
-- DELETE s FROM spawn2 s JOIN spawngroup g ON g.id = s.spawngroupID WHERE g.name = 'southkarana_Jarlen_Meadowgreen';
-- DELETE FROM spawnentry WHERE npcID = 14170;
-- DELETE FROM spawngroup WHERE name = 'southkarana_Jarlen_Meadowgreen';
-- DELETE FROM npc_types WHERE id = 14170 AND name = 'Jarlen_Meadowgreen';
