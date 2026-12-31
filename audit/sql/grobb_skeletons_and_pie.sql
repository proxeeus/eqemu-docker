-- Grobb (grobb): the database half of two more quests.
-- Run on the live database on 2026-12-31.
--
-- 1. Urako's Big Mistake, findings grobb-1228f0, grobb-1bedd0 and grobb-77e8a0
--    The four skeletons that trade the skulls: The Baker 52111, The Butcher 52112 and The Minstrel 52113 in Grobb, The Captain
--    46105 in Innothule. They are exact copies of the a_skeleton in Grobb (52056), only without loot. No spawn points: the quest
--    scripts of Urako, Basher Nanrum, Basher Sklama and Basher Avisk spawn them, and each one leaves after its trade. Their own
--    scripts are grobb/52111.lua, 52112.lua, 52113.lua and innothule/46105.lua.
--    The four ids were free in the live database on 2026-12-31.
-- 2. Help Hergor Get Fatter, finding grobb-2bdfae
--    The Fungus Spore Pie 12210 gets the wiki's name, Fungus Dung Pie. It had no source and no use before Carver Cagrek gave it out.
--
-- Safe to run twice: a second run changes 0 rows. If the first run shows another number than the comment behind it, look at the
-- live rows first.
--
-- Afterwards: restart the stack. Items are read from shared memory, so the new name only shows after that. The skeletons need at
-- most a restart of the zones grobb and innothule.
--
-- To undo: DELETE FROM npc_types WHERE id IN (52111, 52112, 52113, 46105) AND name = 'a_skeleton';
--          UPDATE items SET Name = 'Fungus Spore Pie' WHERE id = 12210;

-- Before: only 52056, a_skeleton, loot table 607
SELECT id, name, level, loottable_id FROM npc_types WHERE id IN (52056, 52111, 52112, 52113, 46105);
-- Before: Fungus Spore Pie
SELECT id, Name FROM items WHERE id = 12210;

START TRANSACTION;

-- 1. The skeletons
INSERT INTO npc_types (id, loottable_id,
	`name`, `lastname`, `level`, `race`, `class`, `bodytype`, `hp`, `mana`, `gender`, `texture`, `helmtexture`,
	`herosforgemodel`, `size`, `hp_regen_rate`, `hp_regen_per_second`, `mana_regen_rate`, `merchant_id`, `greed`,
	`alt_currency_id`, `npc_spells_id`, `npc_spells_effects_id`, `npc_faction_id`, `adventure_template_id`, `trap_template`,
	`mindmg`, `maxdmg`, `attack_count`, `npcspecialattks`, `special_abilities`, `aggroradius`, `assistradius`, `face`,
	`luclin_hairstyle`, `luclin_haircolor`, `luclin_eyecolor`, `luclin_eyecolor2`, `luclin_beardcolor`, `luclin_beard`,
	`drakkin_heritage`, `drakkin_tattoo`, `drakkin_details`, `armortint_id`, `armortint_red`, `armortint_green`,
	`armortint_blue`, `d_melee_texture1`, `d_melee_texture2`, `ammo_idfile`, `prim_melee_type`, `sec_melee_type`,
	`ranged_type`, `runspeed`, `MR`, `CR`, `DR`, `FR`, `PR`, `Corrup`, `PhR`, `see_invis`, `see_invis_undead`, `qglobal`,
	`AC`, `npc_aggro`, `spawn_limit`, `attack_speed`, `attack_delay`, `findable`, `STR`, `STA`, `DEX`, `AGI`, `_INT`, `WIS`,
	`CHA`, `see_hide`, `see_improved_hide`, `trackable`, `isbot`, `exclude`, `ATK`, `Accuracy`, `Avoidance`,
	`slow_mitigation`, `version`, `maxlevel`, `scalerate`, `private_corpse`, `unique_spawn_by_name`, `underwater`, `isquest`,
	`emoteid`, `spellscale`, `healscale`, `no_target_hotkey`, `raid_target`, `armtexture`, `bracertexture`, `handtexture`,
	`legtexture`, `feettexture`, `light`, `walkspeed`, `peqid`, `unique_`, `fixed`, `ignore_despawn`, `show_name`,
	`untargetable`, `charm_ac`, `charm_min_dmg`, `charm_max_dmg`, `charm_attack_delay`, `charm_accuracy_rating`,
	`charm_avoidance_rating`, `charm_atk`, `skip_global_loot`, `rare_spawn`, `stuck_behavior`, `flymode`, `model`,
	`always_aggro`, `exp_mod`, `heroic_strikethrough`, `faction_amount`, `keeps_sold_items`, `is_parcel_merchant`,
	`multiquest_enabled`)
SELECT i.id, 0,
	n.`name`, n.`lastname`, n.`level`, n.`race`, n.`class`, n.`bodytype`, n.`hp`, n.`mana`, n.`gender`, n.`texture`,
	n.`helmtexture`, n.`herosforgemodel`, n.`size`, n.`hp_regen_rate`, n.`hp_regen_per_second`, n.`mana_regen_rate`,
	n.`merchant_id`, n.`greed`, n.`alt_currency_id`, n.`npc_spells_id`, n.`npc_spells_effects_id`, n.`npc_faction_id`,
	n.`adventure_template_id`, n.`trap_template`, n.`mindmg`, n.`maxdmg`, n.`attack_count`, n.`npcspecialattks`,
	n.`special_abilities`, n.`aggroradius`, n.`assistradius`, n.`face`, n.`luclin_hairstyle`, n.`luclin_haircolor`,
	n.`luclin_eyecolor`, n.`luclin_eyecolor2`, n.`luclin_beardcolor`, n.`luclin_beard`, n.`drakkin_heritage`,
	n.`drakkin_tattoo`, n.`drakkin_details`, n.`armortint_id`, n.`armortint_red`, n.`armortint_green`, n.`armortint_blue`,
	n.`d_melee_texture1`, n.`d_melee_texture2`, n.`ammo_idfile`, n.`prim_melee_type`, n.`sec_melee_type`, n.`ranged_type`,
	n.`runspeed`, n.`MR`, n.`CR`, n.`DR`, n.`FR`, n.`PR`, n.`Corrup`, n.`PhR`, n.`see_invis`, n.`see_invis_undead`,
	n.`qglobal`, n.`AC`, n.`npc_aggro`, n.`spawn_limit`, n.`attack_speed`, n.`attack_delay`, n.`findable`, n.`STR`, n.`STA`,
	n.`DEX`, n.`AGI`, n.`_INT`, n.`WIS`, n.`CHA`, n.`see_hide`, n.`see_improved_hide`, n.`trackable`, n.`isbot`, n.`exclude`,
	n.`ATK`, n.`Accuracy`, n.`Avoidance`, n.`slow_mitigation`, n.`version`, n.`maxlevel`, n.`scalerate`, n.`private_corpse`,
	n.`unique_spawn_by_name`, n.`underwater`, n.`isquest`, n.`emoteid`, n.`spellscale`, n.`healscale`, n.`no_target_hotkey`,
	n.`raid_target`, n.`armtexture`, n.`bracertexture`, n.`handtexture`, n.`legtexture`, n.`feettexture`, n.`light`,
	n.`walkspeed`, n.`peqid`, n.`unique_`, n.`fixed`, n.`ignore_despawn`, n.`show_name`, n.`untargetable`, n.`charm_ac`,
	n.`charm_min_dmg`, n.`charm_max_dmg`, n.`charm_attack_delay`, n.`charm_accuracy_rating`, n.`charm_avoidance_rating`,
	n.`charm_atk`, n.`skip_global_loot`, n.`rare_spawn`, n.`stuck_behavior`, n.`flymode`, n.`model`, n.`always_aggro`,
	n.`exp_mod`, n.`heroic_strikethrough`, n.`faction_amount`, n.`keeps_sold_items`, n.`is_parcel_merchant`,
	n.`multiquest_enabled`
FROM npc_types n
JOIN (SELECT 52111 AS id UNION ALL SELECT 52112 UNION ALL SELECT 52113 UNION ALL SELECT 46105) i
WHERE n.id = 52056 AND n.name = 'a_skeleton' AND NOT EXISTS (SELECT 1 FROM npc_types t WHERE t.id = i.id);
SELECT ROW_COUNT() AS skeletons; -- 4

-- 2. The pie
UPDATE items SET Name = 'Fungus Dung Pie' WHERE id = 12210 AND Name = 'Fungus Spore Pie';
SELECT ROW_COUNT() AS pie; -- 1

COMMIT;

-- After: five rows, all a_skeleton of level 30; 52056 with loot table 607, the other four with 0
SELECT id, name, level, loottable_id FROM npc_types WHERE id IN (52056, 52111, 52112, 52113, 46105);
-- After: Fungus Dung Pie
SELECT id, Name FROM items WHERE id = 12210;
