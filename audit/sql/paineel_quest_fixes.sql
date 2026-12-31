-- Paineel (paineel): The Fisherman, The Summoning of Dread, The Summoning of Fright. Run on the live database on 2026-12-31.
--
-- 1. No faction loss for killing Aglthin Dasmore, finding paineel-be30e1 (The Fisherman)
--    The kill cost a heretic 30 Heretics and the hand-in gives 10. The wiki has no faction hits for the kill. Only he uses npc_faction 17662.
-- 2. Khrix's Abomination 63111 in Unrest, finding paineel-2009a0 (The Summoning of Dread)
--    unrest/Khrix_Fritchoff.lua spawns him, and unrest/Khrixs_Abomination.lua removes him after 20 minutes. A copy of the crazed ghoul 63065.
--    Level 38, 2400 hp and 18-90 damage are from the wiki; size, armor class and stats are P2002's.
--    His loot table 5740 is already there. The powder goes from 19% to always: the wiki has "Always?" and P2002 has 100%.
-- 3. The avatar of dread 75168, finding paineel-053d9b, and the Avatar of Fright 75169, finding paineel-343eaa
--    The wiki has no stats. Level 40, 3250 hp, 30-119 damage and size 10 are those of P2002's avatars in Paineel. The rest is copied from the
--    Plane of Fear's avatars 48419 and 48420 (level 60, 32000 hp, size 18 and 16), which are not touched. No loot, no faction.
-- 4. The Mundane Helm 14101, finding paineel-343eaa (The Summoning of Fright)
--    A copy of the Fright Forged Helm 14100 without its stats and effect and, like the Mundane Shield, without a slot. AC 5, weight 5.5,
--    medium size, cleric, human and Erudite are from the wiki.
-- 5. Kalayia Woodwhisper 57109 in Lesser Faydark, finding paineel-050402 (The Summoning of Fright)
--    She always has the Vial of Tunare's Breath 14103, as on the wiki, and gets a spawn point at the wiki's place (1690, -720) with the wiki's
--    25% and 22 minutes; a fae drake 57023 holds the place otherwise. Her script makes her roam from there. The ground is at -6 in the zone map.
--
-- The spawn and faction tables are MyISAM: a transaction doesn't cover them, so there is none here. Every statement checks for itself whether
-- it still has something to do, so the file is safe to run twice: a second run changes 0 rows. If the first run shows another number than the
-- comment behind it, stop and look at the live rows first.
--
-- Afterwards: ./eqctl shared-memory (new item; it restarts the zones too).

-- Before
SELECT id, name FROM npc_types WHERE id IN (63111, 75168, 75169) UNION SELECT id, Name FROM items WHERE id = 14101; -- no rows
SELECT id, name FROM npc_types WHERE npc_faction_id = 17662; -- 1 row: 38038 #Aglthin_Dasmore
SELECT id, name, loottable_id FROM npc_types WHERE loottable_id IN (490, 5740); -- 1 row: 57109 Kalayia_Woodwhisper, 490
SELECT loottable_id, lootdrop_id, probability FROM loottable_entries WHERE loottable_id IN (490, 5740); -- 2 rows: 490/1957 at 22, 5740/22960 at 19
SELECT COUNT(*) AS kalayia_spawns FROM spawnentry WHERE npcID = 57109; -- 0

-- 1. Aglthin
DELETE FROM npc_faction_entries WHERE npc_faction_id = 17662;
SELECT ROW_COUNT() AS aglthin_hits; -- 5

-- 2. The abomination
INSERT INTO npc_types (id, name, level, loottable_id, race, class, bodytype, hp, gender, texture, helmtexture, size, hp_regen_rate, mana_regen_rate, npc_faction_id, mindmg, maxdmg, attack_count, special_abilities, aggroradius, prim_melee_type, sec_melee_type, ranged_type, runspeed, MR, CR, DR, FR, PR, see_invis, see_invis_undead, AC, attack_delay, STR, STA, DEX, AGI, _INT, WIS, CHA)
SELECT 63111, 'Khrixs_Abomination', 38, 5740, race, class, bodytype, 2400, gender, texture, helmtexture, 7, hp_regen_rate, mana_regen_rate, npc_faction_id, 18, 90, attack_count, special_abilities, aggroradius, prim_melee_type, sec_melee_type, ranged_type, runspeed, MR, CR, DR, FR, PR, 1, see_invis_undead, 148, attack_delay, 112, 112, 112, 112, 112, 112, 112
FROM npc_types n WHERE n.id = 63065 AND NOT EXISTS (SELECT 1 FROM npc_types x WHERE x.id = 63111);
SELECT ROW_COUNT() AS abomination; -- 1
UPDATE loottable_entries SET probability = 100 WHERE loottable_id = 5740 AND lootdrop_id = 22960 AND probability = 19;
SELECT ROW_COUNT() AS powder_always; -- 1

-- 3. The avatars. The names must stay as they are: they pick avatar_of_dread.lua and Avatar_of_Fright.lua.
INSERT INTO npc_types (id, name, level, loottable_id, race, class, bodytype, hp, gender, texture, helmtexture, size, hp_regen_rate, mana_regen_rate, npc_faction_id, mindmg, maxdmg, attack_count, special_abilities, aggroradius, prim_melee_type, sec_melee_type, ranged_type, runspeed, MR, CR, DR, FR, PR, see_invis, see_invis_undead, AC, attack_delay, STR, STA, DEX, AGI, _INT, WIS, CHA)
SELECT v.id, v.name, 40, 0, n.race, n.class, n.bodytype, 3250, n.gender, n.texture, n.helmtexture, 10, 40, 40, 0, 30, 119, n.attack_count, '10,1', n.aggroradius, n.prim_melee_type, n.sec_melee_type, n.ranged_type, n.runspeed, n.MR, n.CR, n.DR, n.FR, n.PR, n.see_invis, n.see_invis_undead, 168, 30, 127, 127, 127, 127, 127, 127, 127
FROM (SELECT 75168 AS id, 'avatar_of_dread' AS name, 48419 AS source UNION ALL SELECT 75169, 'Avatar_of_Fright', 48420) v
JOIN npc_types n ON n.id = v.source WHERE NOT EXISTS (SELECT 1 FROM npc_types x WHERE x.id = v.id);
SELECT ROW_COUNT() AS avatars; -- 2

-- 4. The helm
INSERT INTO items (id, Name, lore, ac, size, slots, idfile, icon, color, itemclass, itemtype, loregroup, nodrop, norent, weight, classes, races, stackable, stacksize, clickeffect, proceffect, worneffect, scrolleffect, focuseffect, bardeffect, skillmodtype)
SELECT 14101, 'Mundane Helm', 'Mundane Helm', 5, 2, 0, idfile, icon, color, itemclass, itemtype, loregroup, nodrop, norent, 55, classes, races, 0, 1, -1, -1, -1, -1, -1, -1, -1
FROM items i WHERE i.id = 14100 AND NOT EXISTS (SELECT 1 FROM items x WHERE x.id = 14101);
SELECT ROW_COUNT() AS mundane_helm; -- 1

-- 5. Kalayia
INSERT INTO lootdrop (name) SELECT 'lfaydark_kalayia_vial' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'lfaydark_kalayia_vial');
SELECT ROW_COUNT() AS vial_drop; -- 1
SET @d = (SELECT id FROM lootdrop WHERE name = 'lfaydark_kalayia_vial');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@d, 14103, 1, 0, 100);
SELECT ROW_COUNT() AS vial_item; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (490, @d, 1, 1, 1, 100);
SELECT ROW_COUNT() AS vial_table; -- 1
INSERT INTO spawngroup (name) SELECT 'lfaydark_Kalayia_Woodwhisper' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM spawngroup x WHERE x.name = 'lfaydark_Kalayia_Woodwhisper');
SELECT ROW_COUNT() AS kalayia_group; -- 1
SET @g = (SELECT id FROM spawngroup WHERE name = 'lfaydark_Kalayia_Woodwhisper');
INSERT IGNORE INTO spawnentry (spawngroupID, npcID, chance) VALUES (@g, 57109, 25), (@g, 57023, 75);
SELECT ROW_COUNT() AS kalayia_entries; -- 2
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime)
SELECT @g, 'lfaydark', 0, 1690, -720, -2.5, 0, 1320 FROM DUAL WHERE @g IS NOT NULL AND NOT EXISTS (SELECT 1 FROM spawn2 x WHERE x.spawngroupID = @g);
SELECT ROW_COUNT() AS kalayia_point; -- 1

-- After
SELECT COUNT(*) AS aglthin_hits_left FROM npc_faction_entries WHERE npc_faction_id = 17662; -- 0
SELECT id, name, level, hp, mindmg, maxdmg, AC, size, texture, loottable_id, npc_faction_id FROM npc_types WHERE id IN (63111, 75168, 75169) ORDER BY id; -- 3 rows
SELECT id, Name, ac, size, slots, weight, classes, races, clickeffect, nodrop, loregroup FROM items WHERE id = 14101; -- 1 row
SELECT t.loottable_id, e.item_id, i.Name, e.chance, t.probability FROM loottable_entries t JOIN lootdrop_entries e ON e.lootdrop_id = t.lootdrop_id
JOIN items i ON i.id = e.item_id WHERE t.loottable_id IN (490, 5740) ORDER BY 1, 2; -- 3 rows: 490/2142 at 22, 490/14103 at 100, 5740/14112 at 100
SELECT s.id, s.x, s.y, s.z, s.respawntime, e.npcID, n.name, e.chance FROM spawn2 s JOIN spawnentry e ON e.spawngroupID = s.spawngroupID
JOIN npc_types n ON n.id = e.npcID JOIN spawngroup g ON g.id = s.spawngroupID WHERE g.name = 'lfaydark_Kalayia_Woodwhisper' ORDER BY e.chance; -- 2 rows: 25, 75

-- To undo (then ./eqctl shared-memory again):
-- INSERT INTO npc_faction_entries (npc_faction_id, faction_id, value, npc_value, temp) VALUES (17662, 231, 1, 0, 0), (17662, 233, 1, 0, 0), (17662, 242, 1, 0, 0), (17662, 254, 1, 0, 0), (17662, 265, -30, 1, 0);
-- UPDATE loottable_entries SET probability = 19 WHERE loottable_id = 5740 AND lootdrop_id = 22960;
-- DELETE FROM npc_types WHERE id IN (63111, 75168, 75169);
-- DELETE FROM items WHERE id = 14101;
-- DELETE t FROM loottable_entries t JOIN lootdrop d ON d.id = t.lootdrop_id WHERE d.name = 'lfaydark_kalayia_vial';
-- DELETE e FROM lootdrop_entries e JOIN lootdrop d ON d.id = e.lootdrop_id WHERE d.name = 'lfaydark_kalayia_vial';
-- DELETE FROM lootdrop WHERE name = 'lfaydark_kalayia_vial';
-- DELETE s FROM spawn2 s JOIN spawngroup g ON g.id = s.spawngroupID WHERE g.name = 'lfaydark_Kalayia_Woodwhisper';
-- DELETE e FROM spawnentry e JOIN spawngroup g ON g.id = e.spawngroupID WHERE g.name = 'lfaydark_Kalayia_Woodwhisper';
-- DELETE FROM spawngroup WHERE name = 'lfaydark_Kalayia_Woodwhisper';
