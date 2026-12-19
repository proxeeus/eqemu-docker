-- Red V Clockwork (akanon), findings akanon-8d3119 and akanon-a8e928. Run on the live database on 2026-12-19
-- (recipe id 10117, new lootdrop 89465, new loottable 88450). akanon was not booted when this ran.
--
-- Afterwards: restart akanon. Zones load loot when they boot (server/zone/zone_loot.cpp:8) and keep the npc_types rows they
-- have loaded; shared memory has neither. The recipe needs no restart: each combine queries the recipe tables
-- (server/zone/tradeskills.cpp:1291). An obsolete model or Red V already up keeps the loot it spawned with.
--
-- The quest per the wiki and EverQuest.chm: Red V drops the Incomplete Blackbox 17921 (4 slots, bagtype 13), the obsolete
-- models in the mines drop Blackbox Fragments 13218, and 4 fragments combined in the box make the Rusted Blackbox 13215
-- that Manik Compolten takes (content/quests/akanon/Manik_Compolten.lua:44). Before this, Red V dropped 13215 itself,
-- nothing gave 17921, no recipe used it, and the akanon obsolete models had no loot table.

-- 1. Red V (npcs 55167, 55224; loot table 88133, only he uses it, and lootdrop 88736 is only in that table).
--    The table always drops one item of lootdrop 88736 (mindrop 1), so the box alone there means it drops on every kill.
--    Decided on 2026-12-19: 100%. The wiki lists only the box and fragments as his loot, so the Spiny, Rusty and
--    Fine Steel Warhammers and the Bull Smasher come off him; Manik still gives the Bull Smasher (akanon-a8e928).
--    Note: Spiny Warhammer 2898 then has no source that spawns (its other two droppers never spawn); Rusty and
--    Fine Steel Warhammers keep other sources.

DELETE FROM lootdrop_entries
WHERE lootdrop_id = 88736 AND item_id IN (2898, 6014, 6350, 13219); -- 4 rows

UPDATE lootdrop_entries SET item_id = 17921, chance = 100, equip_item = 0
WHERE lootdrop_id = 88736 AND item_id = 13215; -- 1 row: Rusted Blackbox -> Incomplete Blackbox

-- 2. The combine: 4 Blackbox Fragments in the Incomplete Blackbox -> Rusted Blackbox. Settings as the other quest
--    containers: tradeskill 75, skill 0, trivial 0, no fail, and the box is used up (replace_container).

INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, enabled)
VALUES ('Red V Rusted Blackbox', 75, 0, 0, 1, 1, 1);
SET @r = LAST_INSERT_ID();

INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer) VALUES
  (@r, 13215, 1, 0, 0, 0, 0), -- result: Rusted Blackbox
  (@r, 13218, 0, 0, 4, 0, 0), -- 4 Blackbox Fragments
  (@r, 17921, 0, 0, 0, 0, 1); -- container: Incomplete Blackbox

-- 3. Every obsolete_model in akanon drops one Blackbox Fragment on each kill. Decided on 2026-12-19: all six at 100%.
--    The wiki's Red V page says his placeholders (male or rat model: 55160, 55225 male; 55162, 55168 rat, all in his
--    spawn group 54215) "always drop" one. Its obsolete model page (clockwork gnome, a 100% and a 50% spawn: 55174 at
--    spawn2 15589 and 55034 at spawn2 15458) lists the fragment as loot without a rate. None of the six has a loot table.

INSERT INTO lootdrop (name, min_expansion, max_expansion) VALUES ('obsolete_model_akanon_Blackbox_Fragment', -1, -1);
SET @ld = LAST_INSERT_ID();

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier)
VALUES (@ld, 13218, 1, 0, 100, 1); -- 1 row

INSERT INTO loottable (name, mincash, maxcash, avgcoin, done, min_expansion, max_expansion)
VALUES ('obsolete_model_akanon', 0, 0, 0, 0, -1, -1);
SET @lt = LAST_INSERT_ID();

INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (@lt, @ld, 1, 1, 1, 100); -- 1 row

UPDATE npc_types SET loottable_id = @lt
WHERE id IN (55034, 55160, 55162, 55168, 55174, 55225) AND name = 'obsolete_model' AND loottable_id = 0; -- 6 rows
