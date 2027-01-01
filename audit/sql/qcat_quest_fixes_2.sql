-- The Qeynos Aqueduct System (qcat): second SQL file, for the quests that had an open question. RUN on the live database 2027-01-01.
-- Values chosen by the user on 2027-01-01.
--
-- 1. Blackburrow Stout Delivery, finding qcat-b126f4: killing Mutt Rootlit (5026, highpass) also lowers the other four factions of the wiki.
--    The amounts are P2002's. The wiki's "Coalition of TradeFolk III" is Coalition of Tradefolk Underground (336) here, as on Barn Bloodstone and
--    in P2002. Carson McCabe stays at -30. Only Mutt uses faction set 2649.
-- 2. Paladin Hunting, finding qcat-de83f5: the paladins of West Karana drop what Garuc Anehm asks for, at the wiki's 12.5% each.
--    Kobot Dellin (12165) and Parcil Vinder (12171): Order of Thunder 13287 or Prayer Beads 13296, never both from one corpse.
--    Gomo, Lander, Grebin, Quegin and Tolony: the medal. They also carry up to 1 gold now, as Kobot does.
--    Kobot no longer drops Drosco's medal 13288; Drosco still does. Ronly, Habastash and Kyle have neither on the wiki and stay as they are.
-- 3. Paw of Opolla, finding qcat-7a50c1: Caninel (new NPC 12184) stands at the wiki's spot in West Karana, 20 minutes respawn. Level, hp, damage
--    and AC are the wiki's, the rest is copied from the level 45 human monk Dulcyna Blackhand (6180). The ground there is at z 88.7 in the
--    zone map; he spawns at 91.5, as high above it as his neighbours. His script qey2hh1/Caninel.lua already exists.
--
-- Safe to run twice: a second run changes 0 rows.
--
-- Afterwards: restart the zones qey2hh1 and highpass.

-- Before
SELECT faction_id, value FROM npc_faction_entries WHERE npc_faction_id = 2649 ORDER BY faction_id; -- 223, 329, 331, 332
SELECT id, name, loottable_id FROM npc_types WHERE id IN (12130, 12155, 12162, 12164, 12165, 12166, 12171); -- 12165 has 5461, the others 0
SELECT item_id, chance FROM lootdrop_entries WHERE lootdrop_id = 21841; -- 13287 and 13288, 50 each
SELECT id, name FROM npc_types WHERE id = 12184 OR name = 'Caninel'; -- no rows

-- 1. Mutt Rootlit
INSERT IGNORE INTO npc_faction_entries (npc_faction_id, faction_id, value, npc_value, temp) VALUES
	(2649, 330, -7, 1, 0),	-- The Freeport Militia
	(2649, 230, -2, 1, 0),	-- Corrupt Qeynos Guards
	(2649, 229, -50, 1, 0),	-- Coalition of Tradefolk
	(2649, 336, -50, 1, 0);	-- Coalition of Tradefolk Underground
SELECT ROW_COUNT() AS mutt_factions; -- 4

-- 2. The paladins
UPDATE lootdrop_entries SET item_id = 13296 WHERE lootdrop_id = 21841 AND item_id = 13288;
SELECT ROW_COUNT() AS prayer_beads; -- 1
UPDATE loottable_entries SET probability = 25 WHERE loottable_id = 5461 AND lootdrop_id = 21841 AND probability = 22;
SELECT ROW_COUNT() AS kobot_rate; -- 1
UPDATE npc_types SET loottable_id = 5461 WHERE id = 12171 AND loottable_id = 0;
SELECT ROW_COUNT() AS parcil; -- 1
INSERT INTO lootdrop (name) SELECT 'Thunder_Paladins_Medal' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'Thunder_Paladins_Medal');
SELECT ROW_COUNT() AS medal_lootdrop; -- 1
SET @ld = (SELECT id FROM lootdrop WHERE name = 'Thunder_Paladins_Medal');
INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 13287, 1, 1, 100);
SELECT ROW_COUNT() AS medal; -- 1
INSERT INTO loottable (name, mincash, maxcash) SELECT 'Thunder_Paladins', 1, 100 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM loottable WHERE name = 'Thunder_Paladins');
SELECT ROW_COUNT() AS paladin_loottable; -- 1
SET @lt = (SELECT id FROM loottable WHERE name = 'Thunder_Paladins');
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (@lt, @ld, 1, 1, 1, 12.5);
SELECT ROW_COUNT() AS medal_rate; -- 1
UPDATE npc_types SET loottable_id = @lt WHERE id IN (12130, 12155, 12162, 12164, 12166) AND loottable_id = 0;
SELECT ROW_COUNT() AS paladins; -- 5

-- 3. Caninel
INSERT INTO npc_types (
	`id`, `name`, `lastname`, `level`, `race`, `class`, `bodytype`, `hp`, `mana`, `gender`, `texture`, `helmtexture`, `herosforgemodel`, `size`,
	`hp_regen_rate`, `hp_regen_per_second`, `mana_regen_rate`, `loottable_id`, `merchant_id`, `greed`, `alt_currency_id`, `npc_spells_id`,
	`npc_spells_effects_id`, `npc_faction_id`, `adventure_template_id`, `trap_template`, `mindmg`, `maxdmg`, `attack_count`, `npcspecialattks`,
	`special_abilities`, `aggroradius`, `assistradius`, `face`, `luclin_hairstyle`, `luclin_haircolor`, `luclin_eyecolor`, `luclin_eyecolor2`,
	`luclin_beardcolor`, `luclin_beard`, `drakkin_heritage`, `drakkin_tattoo`, `drakkin_details`, `armortint_id`, `armortint_red`, `armortint_green`,
	`armortint_blue`, `d_melee_texture1`, `d_melee_texture2`, `ammo_idfile`, `prim_melee_type`, `sec_melee_type`, `ranged_type`, `runspeed`, `MR`, `CR`,
	`DR`, `FR`, `PR`, `Corrup`, `PhR`, `see_invis`, `see_invis_undead`, `qglobal`, `AC`, `npc_aggro`, `spawn_limit`, `attack_speed`, `attack_delay`,
	`findable`, `STR`, `STA`, `DEX`, `AGI`, `_INT`, `WIS`, `CHA`, `see_hide`, `see_improved_hide`, `trackable`, `isbot`, `exclude`, `ATK`, `Accuracy`,
	`Avoidance`, `slow_mitigation`, `version`, `maxlevel`, `scalerate`, `private_corpse`, `unique_spawn_by_name`, `underwater`, `isquest`, `emoteid`,
	`spellscale`, `healscale`, `no_target_hotkey`, `raid_target`, `armtexture`, `bracertexture`, `handtexture`, `legtexture`, `feettexture`, `light`,
	`walkspeed`, `peqid`, `unique_`, `fixed`, `ignore_despawn`, `show_name`, `untargetable`, `charm_ac`, `charm_min_dmg`, `charm_max_dmg`,
	`charm_attack_delay`, `charm_accuracy_rating`, `charm_avoidance_rating`, `charm_atk`, `skip_global_loot`, `rare_spawn`, `stuck_behavior`, `flymode`,
	`model`, `always_aggro`, `exp_mod`, `heroic_strikethrough`, `faction_amount`, `keeps_sold_items`, `is_parcel_merchant`, `multiquest_enabled`)
SELECT
	12184, 'Caninel', `lastname`, 45, `race`, `class`, `bodytype`, 6173, `mana`, 0, `texture`, `helmtexture`, `herosforgemodel`, `size`,
	`hp_regen_rate`, `hp_regen_per_second`, `mana_regen_rate`, 0, 0, `greed`, `alt_currency_id`, `npc_spells_id`, `npc_spells_effects_id`, 20062,
	`adventure_template_id`, `trap_template`, 25, 120, `attack_count`, `npcspecialattks`, `special_abilities`, `aggroradius`, `assistradius`, `face`,
	`luclin_hairstyle`, `luclin_haircolor`, `luclin_eyecolor`, `luclin_eyecolor2`, `luclin_beardcolor`, `luclin_beard`, `drakkin_heritage`,
	`drakkin_tattoo`, `drakkin_details`, `armortint_id`, `armortint_red`, `armortint_green`, `armortint_blue`, `d_melee_texture1`, `d_melee_texture2`,
	`ammo_idfile`, `prim_melee_type`, `sec_melee_type`, `ranged_type`, `runspeed`, `MR`, `CR`, `DR`, `FR`, `PR`, `Corrup`, `PhR`, `see_invis`,
	`see_invis_undead`, `qglobal`, 189, `npc_aggro`, `spawn_limit`, `attack_speed`, `attack_delay`, `findable`, `STR`, `STA`, `DEX`, `AGI`, `_INT`,
	`WIS`, `CHA`, `see_hide`, `see_improved_hide`, `trackable`, `isbot`, `exclude`, `ATK`, `Accuracy`, `Avoidance`, `slow_mitigation`, `version`,
	`maxlevel`, `scalerate`, `private_corpse`, `unique_spawn_by_name`, `underwater`, `isquest`, `emoteid`, `spellscale`, `healscale`,
	`no_target_hotkey`, `raid_target`, `armtexture`, `bracertexture`, `handtexture`, `legtexture`, `feettexture`, `light`, `walkspeed`, `peqid`,
	`unique_`, `fixed`, `ignore_despawn`, `show_name`, `untargetable`, `charm_ac`, `charm_min_dmg`, `charm_max_dmg`, `charm_attack_delay`,
	`charm_accuracy_rating`, `charm_avoidance_rating`, `charm_atk`, `skip_global_loot`, `rare_spawn`, `stuck_behavior`, `flymode`, `model`,
	`always_aggro`, `exp_mod`, `heroic_strikethrough`, `faction_amount`, `keeps_sold_items`, `is_parcel_merchant`, `multiquest_enabled`
FROM npc_types WHERE id = 6180 AND NOT EXISTS (SELECT 1 FROM npc_types WHERE id = 12184 OR name = 'Caninel');
SELECT ROW_COUNT() AS caninel; -- 1
INSERT INTO spawngroup (name) SELECT 'qey2hh1_Caninel' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM spawngroup WHERE name = 'qey2hh1_Caninel');
SELECT ROW_COUNT() AS caninel_group; -- 1
SET @sg = (SELECT id FROM spawngroup WHERE name = 'qey2hh1_Caninel');
INSERT IGNORE INTO spawnentry (spawngroupID, npcID, chance) VALUES (@sg, 12184, 100);
SELECT ROW_COUNT() AS caninel_entry; -- 1
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid)
SELECT @sg, 'qey2hh1', 0, -13371, 1340, 91.5, 0, 1200, 0, 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM spawn2 WHERE spawngroupID = @sg);
SELECT ROW_COUNT() AS caninel_spawn; -- 1

-- After
SELECT faction_id, value FROM npc_faction_entries WHERE npc_faction_id = 2649 ORDER BY faction_id; -- eight rows
SELECT n.id, n.name, lte.probability, lde.item_id, lde.chance FROM npc_types n JOIN loottable_entries lte ON lte.loottable_id = n.loottable_id
JOIN lootdrop_entries lde ON lde.lootdrop_id = lte.lootdrop_id WHERE n.id IN (12130, 12155, 12162, 12164, 12165, 12166, 12171)
ORDER BY n.id, lde.item_id; -- nine rows: 25 with 13287 and 13296 at 50 for 12165 and 12171, 12.5 with 13287 at 100 for the others
SELECT n.id, n.name, n.level, n.hp, s.zone, s.x, s.y, s.z, s.respawntime FROM npc_types n JOIN spawnentry e ON e.npcID = n.id
JOIN spawn2 s ON s.spawngroupID = e.spawngroupID WHERE n.id = 12184; -- one row

-- To undo
-- DELETE FROM npc_faction_entries WHERE npc_faction_id = 2649 AND faction_id IN (229, 230, 330, 336);
-- UPDATE lootdrop_entries SET item_id = 13288 WHERE lootdrop_id = 21841 AND item_id = 13296;
-- UPDATE loottable_entries SET probability = 22 WHERE loottable_id = 5461 AND lootdrop_id = 21841;
-- UPDATE npc_types SET loottable_id = 0 WHERE id IN (12130, 12155, 12162, 12164, 12166, 12171);
-- DELETE FROM loottable_entries WHERE loottable_id = (SELECT id FROM loottable WHERE name = 'Thunder_Paladins');
-- DELETE FROM lootdrop_entries WHERE lootdrop_id = (SELECT id FROM lootdrop WHERE name = 'Thunder_Paladins_Medal');
-- DELETE FROM loottable WHERE name = 'Thunder_Paladins';
-- DELETE FROM lootdrop WHERE name = 'Thunder_Paladins_Medal';
-- DELETE FROM spawn2 WHERE spawngroupID = (SELECT id FROM spawngroup WHERE name = 'qey2hh1_Caninel');
-- DELETE FROM spawnentry WHERE npcID = 12184;
-- DELETE FROM spawngroup WHERE name = 'qey2hh1_Caninel';
-- DELETE FROM npc_types WHERE id = 12184;
