-- Paineel (paineel): Azraxs' Legacy, Cat Courier, Cold Iron, The Summoning of Terror, Titan Samples (evil), Tunic of Ridossan. Run on the live database on 2026-12-31.
--
-- 1. Azraxs' Legacy, findings paineel-df4aca and paineel-92c6a6
--    The Completed Soul Trap 7114 (magic, lore, no drop, weight 0, small, as on the wiki; the icon is the Soul Trap's, the real one is unknown)
--    and its combine in the Soul Trap 17803: Bloody Mantle, Heart of the Pure Druid, Empty Crystal Sphere. It can't fail and uses up the bag.
--    Jalen Goldsinger joins the Gate Callers, so the wiki's "dubious or better" means something. Side effect: players whom the Gate Callers
--    hate on sight, which includes most heretics, have to raise that faction or charm him, as on the wiki.
-- 2. Cat Courier, finding paineel-01a324
--    Kirran Mirrah 74557: level 15, 759 hp, 1-50 damage and armor class 46 are from the wiki, the rest is copied from the awrat 74000, with the
--    wizard spells 2. He has 25% (P2002) of the awrat's place in the hut; the two awrats share the rest. No loot: he hands the head over.
-- 3. Cold Iron, findings paineel-f758d7 and paineel-7dd0db
--    Eichvul always drops the Supplier's Head and the right Sealed Letter 18174, as on the wiki. The letter 1717 he had before still comes from
--    its other sources. Only he uses loot table 379 and lootdrop 1516.
-- 4. The Summoning of Terror, finding paineel-d489b0
--    The Avatar of Terror 75170, with the same P2002 values as the avatars 75168 and 75169. The Plane of Fear's avatar 48421 is not touched.
-- 5. Titan Samples (evil), findings paineel-f7de98 and paineel-a47682
--    #Old_Ghostback 100209 gets his loot table 2469 and 34% in the graniteback group 99391 in the north, fang 31.5% and hide 58.5%, all from the wiki.
--    #Prowler_of_the_Jungle 100205 gets his loot table 651 and the wiki's 15% in the leopard group 99058, fang 30% (P2002) and hide 30%.
--    Their spawn_limit of 1 keeps each of them unique. Faction list 6049 is Slyder's: Kejek Village and Peace Keepers -30, as on the wiki.
--    This also covers the same two titans of Titan Samples (good) in erudnint: don't run that audit's SQL for them again.
-- 6. Tunic of Ridossan, findings paineel-f910c5, paineel-5921b3 and paineel-8c3b93
--    The Sealed Jar's combine in the Thick Glass Jar 17060. The green river sludge on the bed of the Greenblood at the wiki's (705, 135), z -155:
--    the bed is at -155.85 in the zone map. The kobold water supply 101136 can be targeted: the flag alone is not enough, since the server refuses
--    body type 66 as a target, so it gets P2002's body type 1. It stays invisible and can't be hurt.
--
-- The spawn tables and ground_spawns are MyISAM: a transaction doesn't cover them, so there is none here. Every statement checks for itself whether
-- it still has something to do, so the file is safe to run twice: a second run changes 0 rows. If the first run shows another number than the
-- comment behind it, stop and look at the live rows first.
--
-- Afterwards: ./eqctl shared-memory (new item; it restarts the zones too).

-- Before
SELECT id, Name FROM items WHERE id = 7114 UNION SELECT id, name FROM npc_types WHERE id IN (74557, 75170); -- no rows
SELECT id, name, loottable_id, npc_faction_id, untargetable, bodytype FROM npc_types WHERE id IN (38066, 100205, 100209, 101136) ORDER BY id; -- 4 rows: 17524; 0/19470; 0/0; untargetable 1, body type 66
SELECT id, name FROM npc_types WHERE loottable_id IN (379, 651, 2469); -- 1 row: Eichvul
SELECT loottable_id, lootdrop_id FROM loottable_entries WHERE lootdrop_id IN (1516, 2604, 9876); -- 3 rows: 379, 651, 2469
SELECT spawngroupID, npcID, chance FROM spawnentry WHERE spawngroupID IN (73026, 99058, 99391) ORDER BY 1, 2; -- 4 rows: 73026 with 50 and 50, 99058 with 100, 99391 with 100
SELECT COUNT(*) AS recipes FROM tradeskill_recipe_entries WHERE item_id IN (17803, 17060); -- 0
SELECT COUNT(*) AS sludge FROM ground_spawns WHERE item = 1796; -- 0

-- 1. Azraxs' Legacy
INSERT INTO items (id, Name, lore, idfile, icon, color, itemclass, itemtype, magic, nodrop, norent, loregroup, weight, size, classes, races, slots, stackable, stacksize, clickeffect, proceffect, worneffect, scrolleffect, focuseffect, bardeffect, skillmodtype)
SELECT 7114, 'Completed Soul Trap', 'Completed Soul Trap', 'IT63', i.icon, i.color, 0, 11, 1, 0, 1, -1, 0, 1, 0, 0, 0, 0, 1, -1, -1, -1, -1, -1, -1, -1
FROM items i WHERE i.id = 17803 AND NOT EXISTS (SELECT 1 FROM items x WHERE x.id = 7114);
SELECT ROW_COUNT() AS completed_trap; -- 1
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled)
SELECT 'Completed Soul Trap', 75, 0, 0, 1, 1, 'Azraxs Legacy (paineel)', 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe x WHERE x.name = 'Completed Soul Trap');
SELECT ROW_COUNT() AS trap_recipe; -- 1
SET @r = (SELECT id FROM tradeskill_recipe WHERE name = 'Completed Soul Trap');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.* FROM (SELECT 17803 AS item, 0 AS s, 0 AS f, 0 AS c, 0 AS sa, 1 AS box -- Soul Trap
	UNION ALL SELECT 7110, 0, 0, 1, 0, 0    -- Bloody Mantle
	UNION ALL SELECT 14113, 0, 0, 1, 0, 0   -- Heart of the Pure Druid
	UNION ALL SELECT 7112, 0, 0, 1, 0, 0    -- Empty Crystal Sphere
	UNION ALL SELECT 7114, 1, 0, 0, 0, 0) v -- Completed Soul Trap
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries x WHERE x.recipe_id = @r);
SELECT ROW_COUNT() AS trap_entries; -- 5
UPDATE npc_types SET npc_faction_id = 20171 WHERE id = 38066 AND npc_faction_id = 17524;
SELECT ROW_COUNT() AS jalen_faction; -- 1

-- 2. Cat Courier
INSERT INTO npc_types (id, name, level, race, class, bodytype, hp, gender, texture, helmtexture, size, hp_regen_rate, mana_regen_rate, loottable_id, npc_spells_id, npc_faction_id, mindmg, maxdmg, attack_count, special_abilities, aggroradius, prim_melee_type, sec_melee_type, ranged_type, runspeed, MR, CR, DR, FR, PR, AC, attack_delay, STR, STA, DEX, AGI, _INT, WIS, CHA)
SELECT 74557, 'Kirran_Mirrah', 15, race, 12, bodytype, 759, 0, texture, helmtexture, size, hp_regen_rate, mana_regen_rate, 0, 2, npc_faction_id, 1, 50, attack_count, special_abilities, aggroradius, prim_melee_type, sec_melee_type, ranged_type, runspeed, MR, CR, DR, FR, PR, 46, attack_delay, STR, STA, DEX, AGI, _INT, WIS, CHA
FROM npc_types n WHERE n.id = 74000 AND NOT EXISTS (SELECT 1 FROM npc_types x WHERE x.id = 74557);
SELECT ROW_COUNT() AS kirran; -- 1
INSERT IGNORE INTO spawnentry (spawngroupID, npcID, chance) VALUES (73026, 74557, 25);
SELECT ROW_COUNT() AS kirran_entry; -- 1
UPDATE spawnentry SET chance = IF(npcID = 74000, 38, 37) WHERE spawngroupID = 73026 AND npcID IN (74000, 74009) AND chance = 50;
SELECT ROW_COUNT() AS awrats; -- 2

-- 3. Cold Iron
UPDATE lootdrop_entries SET item_id = 18174, chance = 100 WHERE lootdrop_id = 1516 AND item_id = 1717;
SELECT ROW_COUNT() AS right_letter; -- 1
DELETE FROM lootdrop_entries WHERE lootdrop_id = 1516 AND item_id = 1778;
SELECT ROW_COUNT() AS head_out; -- 1
UPDATE loottable_entries SET probability = 100 WHERE loottable_id = 379 AND lootdrop_id = 1516 AND probability = 22;
SELECT ROW_COUNT() AS letter_always; -- 1
INSERT INTO lootdrop (name) SELECT 'everfrost_eichvul_head' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'everfrost_eichvul_head');
SELECT ROW_COUNT() AS head_drop; -- 1
SET @d = (SELECT id FROM lootdrop WHERE name = 'everfrost_eichvul_head');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@d, 1778, 1, 0, 100);
SELECT ROW_COUNT() AS head_item; -- 1
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (379, @d, 1, 1, 1, 100);
SELECT ROW_COUNT() AS head_table; -- 1

-- 4. The Avatar of Terror. The name must stay as it is: it picks Avatar_of_Terror.lua.
INSERT INTO npc_types (id, name, level, loottable_id, race, class, bodytype, hp, gender, texture, helmtexture, size, hp_regen_rate, mana_regen_rate, npc_faction_id, mindmg, maxdmg, attack_count, special_abilities, aggroradius, prim_melee_type, sec_melee_type, ranged_type, runspeed, MR, CR, DR, FR, PR, see_invis, see_invis_undead, AC, attack_delay, STR, STA, DEX, AGI, _INT, WIS, CHA)
SELECT 75170, 'Avatar_of_Terror', 40, 0, n.race, n.class, n.bodytype, 3250, n.gender, n.texture, n.helmtexture, 10, 40, 40, 0, 30, 119, n.attack_count, '10,1', n.aggroradius, n.prim_melee_type, n.sec_melee_type, n.ranged_type, n.runspeed, n.MR, n.CR, n.DR, n.FR, n.PR, n.see_invis, n.see_invis_undead, 168, 30, 127, 127, 127, 127, 127, 127, 127
FROM npc_types n WHERE n.id = 48421 AND NOT EXISTS (SELECT 1 FROM npc_types x WHERE x.id = 75170);
SELECT ROW_COUNT() AS avatar; -- 1

-- 5. The titans
UPDATE npc_types SET loottable_id = 2469, npc_faction_id = 6049 WHERE id = 100209 AND loottable_id = 0;
SELECT ROW_COUNT() AS ghostback; -- 1
UPDATE npc_types SET loottable_id = 651, npc_faction_id = 6049 WHERE id = 100205 AND loottable_id = 0;
SELECT ROW_COUNT() AS prowler; -- 1
INSERT IGNORE INTO spawnentry (spawngroupID, npcID, chance) VALUES (99391, 100209, 34), (99058, 100205, 15);
SELECT ROW_COUNT() AS titan_entries; -- 2
UPDATE spawnentry SET chance = 66 WHERE spawngroupID = 99391 AND npcID = 100060 AND chance = 100;
SELECT ROW_COUNT() AS granitebacks; -- 1
UPDATE spawnentry SET chance = 85 WHERE spawngroupID = 99058 AND npcID = 100039 AND chance = 100;
SELECT ROW_COUNT() AS leopards; -- 1
UPDATE loottable_entries SET probability = 90 WHERE loottable_id = 2469 AND lootdrop_id = 9876 AND probability = 19;
SELECT ROW_COUNT() AS ghostback_loot; -- 1
UPDATE lootdrop_entries SET chance = IF(item_id = 6957, 35, 65) WHERE lootdrop_id = 9876 AND item_id IN (6957, 6958) AND chance = 50;
SELECT ROW_COUNT() AS fang_and_hide; -- 2
UPDATE loottable_entries SET probability = 60 WHERE loottable_id = 651 AND lootdrop_id = 2604 AND probability = 19;
SELECT ROW_COUNT() AS prowler_loot; -- 1

-- 6. Tunic of Ridossan
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled)
SELECT 'Sealed Jar', 75, 0, 0, 1, 1, 'Tunic of Ridossan (paineel, qcat)', 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe x WHERE x.name = 'Sealed Jar');
SELECT ROW_COUNT() AS jar_recipe; -- 1
SET @r = (SELECT id FROM tradeskill_recipe WHERE name = 'Sealed Jar');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.* FROM (SELECT 17060 AS item, 0 AS s, 0 AS f, 0 AS c, 0 AS sa, 1 AS box -- Thick Glass Jar
	UNION ALL SELECT 1794, 0, 0, 2, 0, 0    -- Vile Substance x 2
	UNION ALL SELECT 1796, 0, 0, 1, 0, 0    -- Green river sludge
	UNION ALL SELECT 1793, 0, 0, 1, 0, 0    -- Putrid substance
	UNION ALL SELECT 1795, 1, 0, 0, 0, 0) v -- Sealed Jar
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries x WHERE x.recipe_id = @r);
SELECT ROW_COUNT() AS jar_entries; -- 5
INSERT INTO ground_spawns (zoneid, version, max_x, max_y, max_z, min_x, min_y, heading, name, item, max_allowed, comment, respawn_timer, fix_z)
SELECT 47, 0, 705, 135, -155, 705, 135, 0, 'IT63_ACTORDEF', 1796, 1, 'Green river sludge', 300, 1 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM ground_spawns x WHERE x.zoneid = 47 AND x.item = 1796);
SELECT ROW_COUNT() AS sludge_spawn; -- 1
UPDATE npc_types SET untargetable = 0, bodytype = 1 WHERE id = 101136 AND name = 'river_source' AND untargetable = 1;
SELECT ROW_COUNT() AS water_supply; -- 1

-- After
SELECT r.name, e.item_id, i.Name, e.componentcount, e.successcount, e.iscontainer FROM tradeskill_recipe r JOIN tradeskill_recipe_entries e ON e.recipe_id = r.id
JOIN items i ON i.id = e.item_id WHERE r.name IN ('Completed Soul Trap', 'Sealed Jar') ORDER BY r.name, e.id; -- 10 rows
SELECT id, name, level, hp, race, class, bodytype, untargetable, loottable_id, npc_faction_id, npc_spells_id FROM npc_types WHERE id IN (38066, 74557, 75170, 100205, 100209, 101136) ORDER BY id; -- 6 rows
SELECT e.spawngroupID, n.name, e.chance FROM spawnentry e JOIN npc_types n ON n.id = e.npcID WHERE e.spawngroupID IN (73026, 99058, 99391) ORDER BY 1, 3; -- 7 rows, each group adds up to 100
SELECT t.loottable_id, i.Name, e.chance, t.probability FROM loottable_entries t JOIN lootdrop_entries e ON e.lootdrop_id = t.lootdrop_id
JOIN items i ON i.id = e.item_id WHERE t.loottable_id IN (379, 651, 2469) ORDER BY 1, 2; -- 8 rows
SELECT id, max_x, max_y, max_z, item FROM ground_spawns WHERE item = 1796; -- 1 row

-- To undo (then ./eqctl shared-memory again):
-- DELETE e FROM tradeskill_recipe_entries e JOIN tradeskill_recipe r ON r.id = e.recipe_id WHERE r.name IN ('Completed Soul Trap', 'Sealed Jar');
-- DELETE FROM tradeskill_recipe WHERE name IN ('Completed Soul Trap', 'Sealed Jar');
-- DELETE FROM items WHERE id = 7114;
-- UPDATE npc_types SET npc_faction_id = 17524 WHERE id = 38066;
-- DELETE FROM spawnentry WHERE (spawngroupID = 73026 AND npcID = 74557) OR (spawngroupID = 99391 AND npcID = 100209) OR (spawngroupID = 99058 AND npcID = 100205);
-- UPDATE spawnentry SET chance = 50 WHERE spawngroupID = 73026 AND npcID IN (74000, 74009);
-- UPDATE spawnentry SET chance = 100 WHERE (spawngroupID = 99391 AND npcID = 100060) OR (spawngroupID = 99058 AND npcID = 100039);
-- DELETE FROM npc_types WHERE id IN (74557, 75170);
-- UPDATE lootdrop_entries SET item_id = 1717, chance = 50 WHERE lootdrop_id = 1516 AND item_id = 18174;
-- INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (1516, 1778, 1, 0, 50);
-- UPDATE loottable_entries SET probability = 22 WHERE loottable_id = 379 AND lootdrop_id = 1516;
-- DELETE t FROM loottable_entries t JOIN lootdrop d ON d.id = t.lootdrop_id WHERE d.name = 'everfrost_eichvul_head';
-- DELETE e FROM lootdrop_entries e JOIN lootdrop d ON d.id = e.lootdrop_id WHERE d.name = 'everfrost_eichvul_head';
-- DELETE FROM lootdrop WHERE name = 'everfrost_eichvul_head';
-- UPDATE npc_types SET loottable_id = 0, npc_faction_id = 0 WHERE id = 100209;
-- UPDATE npc_types SET loottable_id = 0, npc_faction_id = 19470 WHERE id = 100205;
-- UPDATE loottable_entries SET probability = 19 WHERE (loottable_id = 2469 AND lootdrop_id = 9876) OR (loottable_id = 651 AND lootdrop_id = 2604);
-- UPDATE lootdrop_entries SET chance = 50 WHERE lootdrop_id = 9876;
-- DELETE FROM ground_spawns WHERE zoneid = 47 AND item = 1796 AND comment = 'Green river sludge';
-- UPDATE npc_types SET untargetable = 1, bodytype = 66 WHERE id = 101136;
