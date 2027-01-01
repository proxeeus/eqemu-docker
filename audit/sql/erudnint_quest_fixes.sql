-- The Erudin Palace (erudnint): Ilanic's Scroll, Titan Samples (good). Run on the live database on 2027-01-01.
--
-- 1. The kobold caster 38146 in Toxxulia Forest, finding erudnint-dbfd96 (Ilanic's Scroll)
--    The only source of Half of a Spell 12207, which he always drops. Level 5, wizard, 171 hp, 1-18 damage and that drop are from the wiki.
--    The rest is copied from the kobold shaman 38145, with the wizard spells 2. So he belongs to Clan Kolbok like the shaman and attacks like
--    him; the wiki has no faction for him.
--    He takes 50% of the spawn point (-457, -1006), the wiki's place; the watcher 38008 and the shaman 38145 share the rest. The shaman has
--    other spawn points, and so has the watcher.
-- 2. Giang Yin 100208 in the Stonebrunt Mountains, findings erudnint-52d823 and erudnint-e2a460 (Titan Samples (good))
--    He gets his loot table 652 and 34% (wiki) of the mature panda's three spawn points, group 99107. His spawn_limit of 1 keeps him unique.
--    Faction list 6049 is Slyder's: Kejek Village and Peace Keepers -30, as on the wiki.
--    The loot rates are P2002's, by user choice, each rolled by itself: pelt 75%, claws 50%, robe 25%. Before: one of the three in 7% of the kills.
--    Old Ghostback and Prowler of the Jungle are live since 2026-12-31 (paineel_quest_fixes_2.sql).
--    This also covers Giang Yin for Spirit Aid in stonebrunt (stonebrunt-818b75): don't run that audit's SQL for him again.
--
-- The spawn tables are MyISAM: a transaction doesn't cover them, so there is none here. Every statement checks for itself whether it still
-- has something to do, so the file is safe to run twice: a second run changes 0 rows. If the first run shows another number than the comment
-- behind it, stop and look at the live rows first.
--
-- Afterwards: restart the zones tox and stonebrunt.

-- Before
SELECT id, name FROM npc_types WHERE id = 38146; -- no rows
SELECT COUNT(*) AS half_spell_drops FROM lootdrop_entries WHERE item_id = 12207; -- 0
SELECT id, name, loottable_id, npc_faction_id, spawn_limit FROM npc_types WHERE id = 100208 OR loottable_id = 652; -- 1 row: #Giang_Yin, 0, 0, 1
SELECT loottable_id, lootdrop_id, droplimit, mindrop, probability FROM loottable_entries WHERE loottable_id = 652 OR lootdrop_id = 2605; -- 1 row: 652/2605, 1, 1, 7
SELECT spawngroupID, npcID, chance FROM spawnentry WHERE spawngroupID IN (37130, 99107) ORDER BY 1, 2; -- 3 rows: 38008 with 50, 38145 with 50, 100063 with 100

-- 1. The kobold caster
INSERT INTO lootdrop (name) SELECT 'tox_kobold_caster_half_spell' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop x WHERE x.name = 'tox_kobold_caster_half_spell');
SELECT ROW_COUNT() AS spell_drop; -- 1
SET @d = (SELECT id FROM lootdrop WHERE name = 'tox_kobold_caster_half_spell');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@d, 12207, 1, 0, 100);
SELECT ROW_COUNT() AS spell_item; -- 1
INSERT INTO loottable (name) SELECT 'tox_kobold_caster' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable x WHERE x.name = 'tox_kobold_caster');
SELECT ROW_COUNT() AS caster_table; -- 1
SET @t = (SELECT id FROM loottable WHERE name = 'tox_kobold_caster');
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (@t, @d, 1, 1, 1, 100);
SELECT ROW_COUNT() AS caster_table_entry; -- 1
INSERT INTO npc_types (id, name, level, race, class, bodytype, hp, gender, texture, helmtexture, size, hp_regen_rate, mana_regen_rate, loottable_id, npc_spells_id, npc_faction_id, mindmg, maxdmg, attack_count, special_abilities, aggroradius, luclin_eyecolor2, ammo_idfile, prim_melee_type, sec_melee_type, ranged_type, runspeed, MR, CR, DR, FR, PR, see_invis, see_invis_undead, AC, attack_delay, STR, STA, DEX, AGI, _INT, WIS, CHA, trackable, exclude, Accuracy, version, scalerate, show_name, flymode, exp_mod, keeps_sold_items)
SELECT 38146, 'a_kobold_caster', 5, race, 12, bodytype, 171, gender, texture, helmtexture, size, hp_regen_rate, mana_regen_rate, @t, 2, npc_faction_id, 1, 18, attack_count, special_abilities, aggroradius, luclin_eyecolor2, ammo_idfile, prim_melee_type, sec_melee_type, ranged_type, runspeed, MR, CR, DR, FR, PR, see_invis, see_invis_undead, AC, attack_delay, STR, STA, DEX, AGI, _INT, WIS, CHA, trackable, exclude, Accuracy, version, scalerate, show_name, flymode, exp_mod, keeps_sold_items
FROM npc_types n WHERE n.id = 38145 AND NOT EXISTS (SELECT 1 FROM npc_types x WHERE x.id = 38146);
SELECT ROW_COUNT() AS caster; -- 1
INSERT IGNORE INTO spawnentry (spawngroupID, npcID, chance) VALUES (37130, 38146, 50);
SELECT ROW_COUNT() AS caster_entry; -- 1
UPDATE spawnentry SET chance = 25 WHERE spawngroupID = 37130 AND npcID IN (38008, 38145) AND chance = 50;
SELECT ROW_COUNT() AS watcher_and_shaman; -- 2

-- 2. Giang Yin
UPDATE npc_types SET loottable_id = 652, npc_faction_id = 6049 WHERE id = 100208 AND loottable_id = 0;
SELECT ROW_COUNT() AS giang_yin; -- 1
INSERT IGNORE INTO spawnentry (spawngroupID, npcID, chance) VALUES (99107, 100208, 34);
SELECT ROW_COUNT() AS giang_yin_entry; -- 1
UPDATE spawnentry SET chance = 66 WHERE spawngroupID = 99107 AND npcID = 100063 AND chance = 100;
SELECT ROW_COUNT() AS pandas; -- 1
UPDATE loottable_entries SET droplimit = 0, mindrop = 0, probability = 100 WHERE loottable_id = 652 AND lootdrop_id = 2605 AND probability = 7; -- 0 and 0: each item rolls by itself
SELECT ROW_COUNT() AS giang_yin_loot; -- 1
UPDATE lootdrop_entries SET chance = CASE item_id WHEN 6964 THEN 75 WHEN 6963 THEN 50 ELSE 25 END WHERE lootdrop_id = 2605 AND ((item_id = 2572 AND chance = 34) OR (item_id IN (6963, 6964) AND chance = 33));
SELECT ROW_COUNT() AS giang_yin_rates; -- 3

-- After
SELECT id, name, level, hp, race, class, mindmg, maxdmg, AC, loottable_id, npc_faction_id, npc_spells_id, spawn_limit FROM npc_types WHERE id IN (38146, 100208) ORDER BY id; -- 2 rows
SELECT e.spawngroupID, n.name, e.chance FROM spawnentry e JOIN npc_types n ON n.id = e.npcID WHERE e.spawngroupID IN (37130, 99107) ORDER BY 1, 3; -- 5 rows, each group adds up to 100
SELECT n.name, t.droplimit, t.mindrop, t.probability, i.Name, e.chance FROM npc_types n JOIN loottable_entries t ON t.loottable_id = n.loottable_id
JOIN lootdrop_entries e ON e.lootdrop_id = t.lootdrop_id JOIN items i ON i.id = e.item_id WHERE n.id IN (38146, 100208) ORDER BY 1, 6; -- 4 rows: half spell 100; robe 25, claws 50, pelt 75

-- To undo:
-- DELETE FROM spawnentry WHERE (spawngroupID = 37130 AND npcID = 38146) OR (spawngroupID = 99107 AND npcID = 100208);
-- UPDATE spawnentry SET chance = 50 WHERE spawngroupID = 37130 AND npcID IN (38008, 38145);
-- UPDATE spawnentry SET chance = 100 WHERE spawngroupID = 99107 AND npcID = 100063;
-- DELETE FROM npc_types WHERE id = 38146;
-- DELETE e FROM loottable_entries e JOIN loottable t ON t.id = e.loottable_id WHERE t.name = 'tox_kobold_caster';
-- DELETE FROM loottable WHERE name = 'tox_kobold_caster';
-- DELETE e FROM lootdrop_entries e JOIN lootdrop d ON d.id = e.lootdrop_id WHERE d.name = 'tox_kobold_caster_half_spell';
-- DELETE FROM lootdrop WHERE name = 'tox_kobold_caster_half_spell';
-- UPDATE npc_types SET loottable_id = 0, npc_faction_id = 0 WHERE id = 100208;
-- UPDATE loottable_entries SET droplimit = 1, mindrop = 1, probability = 7 WHERE loottable_id = 652 AND lootdrop_id = 2605;
-- UPDATE lootdrop_entries SET chance = IF(item_id = 2572, 34, 33) WHERE lootdrop_id = 2605;
