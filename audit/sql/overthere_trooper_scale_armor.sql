-- Trooper Scale Armor (overthere), Breastplate and Xlixinar. Findings overthere-19061d and overthere-285fb2.
-- Run on the live database on 2026-12-19 (new npc 84412, loot table 88453, lootdrop 89472).
--
-- Afterwards: zones load loot when they boot (server/zone/zone_loot.cpp:8), so restart firiona.
-- (On 2026-12-19 firiona, overthere and cabeast were not booted, so nothing needed a restart.)
-- Run it once: the npc_types insert is skipped if 84412 exists, but a second run adds a second loot table,
-- a second lootdrop and a second faction row.
--
-- overthere-19061d: Commander Streaven doesn't exist, so Streaven's Head 14819 (Grik's hand-in,
-- swampofnohope/Grik_the_Exile.pl:24) has no source.
--   New npc 84412 Commander_Streaven, copied from Sergeant_Daelione 84228. firiona/Vekis.lua spawns him on the
--   bridge at the outpost (2130, -2571, -78) when she gets Daelione's Implant 14815; firiona/Commander_Streaven.lua
--   removes him after 30 minutes if nobody is fighting him. Both scripts use the id 84412.
--   Differences from 84228:
--     name Commander_Streaven, level 45, race 1 (human), class 3 (paladin), gender 0   (from the wiki)
--     maxdmg 75                                                                         (from the wiki: 75 per hit)
--     hp 6709, hp_regen_rate 45, AC 169, mindmg 45, attack_delay 22, stats 156, resists 135
--                                                     (as the level-45 NPCs of firiona: 84130, 84131, 84028)
--     loottable_id: new loot table 'Commander_Streaven', Streaven's Head 14819 at 100%
--   Kept: npc_faction_id 19233 (Inhabitants of Firiona Vie, as the wiki's faction hits), npc_spells_id 8, the rest.
--   The wiki also lists Falchion of the Koada'Vie 5379 as his loot ("rarity?"); left out, Daelione already drops it.

INSERT INTO lootdrop (name, min_expansion, max_expansion) VALUES ('Commander_Streaven', -1, -1);
SET @ld = LAST_INSERT_ID();
INSERT INTO lootdrop_entries
  (lootdrop_id, item_id, item_charges, equip_item, chance, disabled_chance, trivial_min_level, trivial_max_level,
   multiplier, npc_min_level, npc_max_level, min_expansion, max_expansion)
VALUES (@ld, 14819, 1, 0, 100, 0, 0, 0, 1, 0, 0, -1, -1);

INSERT INTO loottable (name, mincash, maxcash, avgcoin, done, min_expansion, max_expansion)
VALUES ('Commander_Streaven', 0, 0, 0, 0, -1, -1);
SET @lt = LAST_INSERT_ID();
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (@lt, @ld, 1, 1, 1, 100);

INSERT INTO npc_types
 (`id`, `name`, `lastname`, `level`, `race`, `class`, `bodytype`, `hp`, `mana`, `gender`,
  `texture`, `helmtexture`, `herosforgemodel`, `size`, `hp_regen_rate`, `hp_regen_per_second`, `mana_regen_rate`, `loottable_id`, `merchant_id`, `greed`,
  `alt_currency_id`, `npc_spells_id`, `npc_spells_effects_id`, `npc_faction_id`, `adventure_template_id`, `trap_template`, `mindmg`, `maxdmg`, `attack_count`, `npcspecialattks`,
  `special_abilities`, `aggroradius`, `assistradius`, `face`, `luclin_hairstyle`, `luclin_haircolor`, `luclin_eyecolor`, `luclin_eyecolor2`, `luclin_beardcolor`, `luclin_beard`,
  `drakkin_heritage`, `drakkin_tattoo`, `drakkin_details`, `armortint_id`, `armortint_red`, `armortint_green`, `armortint_blue`, `d_melee_texture1`, `d_melee_texture2`, `ammo_idfile`,
  `prim_melee_type`, `sec_melee_type`, `ranged_type`, `runspeed`, `MR`, `CR`, `DR`, `FR`, `PR`, `Corrup`,
  `PhR`, `see_invis`, `see_invis_undead`, `qglobal`, `AC`, `npc_aggro`, `spawn_limit`, `attack_speed`, `attack_delay`, `findable`,
  `STR`, `STA`, `DEX`, `AGI`, `_INT`, `WIS`, `CHA`, `see_hide`, `see_improved_hide`, `trackable`,
  `isbot`, `exclude`, `ATK`, `Accuracy`, `Avoidance`, `slow_mitigation`, `version`, `maxlevel`, `scalerate`, `private_corpse`,
  `unique_spawn_by_name`, `underwater`, `isquest`, `emoteid`, `spellscale`, `healscale`, `no_target_hotkey`, `raid_target`, `armtexture`, `bracertexture`,
  `handtexture`, `legtexture`, `feettexture`, `light`, `walkspeed`, `peqid`, `unique_`, `fixed`, `ignore_despawn`, `show_name`,
  `untargetable`, `charm_ac`, `charm_min_dmg`, `charm_max_dmg`, `charm_attack_delay`, `charm_accuracy_rating`, `charm_avoidance_rating`, `charm_atk`, `skip_global_loot`, `rare_spawn`,
  `stuck_behavior`, `flymode`, `model`, `always_aggro`, `exp_mod`, `heroic_strikethrough`, `faction_amount`, `keeps_sold_items`, `is_parcel_merchant`, `multiquest_enabled`)
SELECT
  84412, 'Commander_Streaven', `lastname`, 45, 1, 3, `bodytype`, 6709, `mana`, 0,
  `texture`, `helmtexture`, `herosforgemodel`, `size`, 45, `hp_regen_per_second`, `mana_regen_rate`, @lt, `merchant_id`, `greed`,
  `alt_currency_id`, `npc_spells_id`, `npc_spells_effects_id`, `npc_faction_id`, `adventure_template_id`, `trap_template`, 45, 75, `attack_count`, `npcspecialattks`,
  `special_abilities`, `aggroradius`, `assistradius`, `face`, `luclin_hairstyle`, `luclin_haircolor`, `luclin_eyecolor`, `luclin_eyecolor2`, `luclin_beardcolor`, `luclin_beard`,
  `drakkin_heritage`, `drakkin_tattoo`, `drakkin_details`, `armortint_id`, `armortint_red`, `armortint_green`, `armortint_blue`, `d_melee_texture1`, `d_melee_texture2`, `ammo_idfile`,
  `prim_melee_type`, `sec_melee_type`, `ranged_type`, `runspeed`, 135, 135, 135, 135, 135, `Corrup`,
  `PhR`, `see_invis`, `see_invis_undead`, `qglobal`, 169, `npc_aggro`, `spawn_limit`, `attack_speed`, 22, `findable`,
  156, 156, 156, 156, 156, 156, 156, `see_hide`, `see_improved_hide`, `trackable`,
  `isbot`, `exclude`, `ATK`, `Accuracy`, `Avoidance`, `slow_mitigation`, `version`, `maxlevel`, `scalerate`, `private_corpse`,
  `unique_spawn_by_name`, `underwater`, `isquest`, `emoteid`, `spellscale`, `healscale`, `no_target_hotkey`, `raid_target`, `armtexture`, `bracertexture`,
  `handtexture`, `legtexture`, `feettexture`, `light`, `walkspeed`, `peqid`, `unique_`, `fixed`, `ignore_despawn`, `show_name`,
  `untargetable`, `charm_ac`, `charm_min_dmg`, `charm_max_dmg`, `charm_attack_delay`, `charm_accuracy_rating`, `charm_avoidance_rating`, `charm_atk`, `skip_global_loot`, `rare_spawn`,
  `stuck_behavior`, `flymode`, `model`, `always_aggro`, `exp_mod`, `heroic_strikethrough`, `faction_amount`, `keeps_sold_items`, `is_parcel_merchant`, `multiquest_enabled`
FROM npc_types
WHERE id = 84228 AND NOT EXISTS (SELECT 1 FROM npc_types WHERE id = 84412);

-- overthere-285fb2: Xlixinar Arcut (npc 93090) has npc_faction 7387 with no primary faction; his brother Drixiv
-- (npc 93091, npc_faction 12123) is Legion of Cabilis 441 with a -30 hit. The wiki puts both on Legion of Cabilis.
-- 7387 is used only by Xlixinar.
UPDATE npc_faction SET primaryfaction = 441 WHERE id = 7387 AND primaryfaction = 0;
INSERT INTO npc_faction_entries (npc_faction_id, faction_id, value, npc_value, temp)
VALUES (7387, 441, -30, 1, 0);
