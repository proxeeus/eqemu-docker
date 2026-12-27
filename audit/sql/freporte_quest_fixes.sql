-- East Freeport (freporte): the database half of the quest fixes.
-- Run on the live database on 2026-12-27 (loot table 88455).
--
-- 1. Groflah Steadirt's Death, finding freporte-8cfced
--    Groflah had no loot. The one in the bar at night (10204, East Freeport) now always drops the Tattered Flier 18818. The wiki
--    names that version for this quest. P2002 has the same drop at 100%, there on the shop version in North Freeport (8001) too;
--    that one stays without loot here.
-- 2. Message Intercept, finding freporte-75f967
--    Mojax Hikspin (21050 and 21120, West Commonlands) had no loot. He now always drops the Note 18822, as on the wiki. He shares
--    loot table 88167 with Duggin Scumber, which holds only that note and no coin. P2002 does it the same way.
-- 3. Orc Centurion and Rigg Nostra, findings freporte-94f6ce and freporte-42bc78
--    The orc who takes the crate (10202) leaves the Deathfist faction, so he no longer attacks the player who should trade with
--    him. Only Rigg's script spawns him; the ordinary orc centurions have other ids and stay hostile.
-- 4. Jerra Renlock, findings freporte-03e5d0 and freporte-74f73d
--    Recipe 10038 (Refined Dismal Flail) becomes blacksmithing instead of alchemy, like the sword 10074, and recipe 10039 (Dismal
--    Priest Helm) takes two Sand Scarab Hatchling Eyes, as she says. P2002 has both the same way.
-- 5. Marv Orilis, finding freporte-d02ecf
--    Recipes 10063 (sleeves) and 10064 (pantaloons) take Young Gila Monster Bile 19876, and 10066 (robe) takes Gila Monster
--    Bile 19877, as he says. All three wanted the hatchling bile 19875. P2002 has all three the same way.
--
-- Every change only touches rows that still have the old value, so it is safe to run twice: a second run changes 0 rows. If the
-- first run shows another number than the comment behind it, the live row differs: look at it first.
--
-- Afterwards: restart the freporte and commons zones. NPCs that are already up keep what they spawned with. The recipes work at once.

-- Before: 10202 faction 17143; 10204, 21050 and 21120 loot table 0
SELECT id, name, loottable_id, npc_faction_id FROM npc_types WHERE id IN (10202, 10204, 21050, 21120);
-- Before: one row, item 18822, chance 100
SELECT le.loottable_id, le.probability, de.item_id, de.chance FROM loottable_entries le
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id WHERE le.loottable_id = 88167;
-- Before: 59
SELECT id, name, tradeskill FROM tradeskill_recipe WHERE id = 10038;
-- Before: 19860 x1 in 10039, 19875 x1 in the other three
SELECT recipe_id, item_id, componentcount FROM tradeskill_recipe_entries
WHERE recipe_id IN (10039, 10063, 10064, 10066) AND item_id IN (19860, 19875, 19876, 19877) ORDER BY recipe_id;

START TRANSACTION;

-- 1. Groflah's flier
INSERT INTO loottable (name, mincash, maxcash, avgcoin, done)
SELECT 'freporte_Groflah_Steadirt', 0, 0, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM loottable WHERE name = 'freporte_Groflah_Steadirt');
SELECT ROW_COUNT() AS new_loottable; -- 1
SET @lt = (SELECT MIN(id) FROM loottable WHERE name = 'freporte_Groflah_Steadirt');

INSERT INTO lootdrop (name)
SELECT 'freporte_Groflah_Steadirt_flier' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'freporte_Groflah_Steadirt_flier');
SELECT ROW_COUNT() AS new_lootdrop; -- 1
SET @ld = (SELECT MIN(id) FROM lootdrop WHERE name = 'freporte_Groflah_Steadirt_flier');

INSERT IGNORE INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance) VALUES (@ld, 18818, 1, 0, 100);
INSERT IGNORE INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (@lt, @ld, 1, 1, 1, 100);
UPDATE npc_types SET loottable_id = @lt WHERE id = 10204 AND name = 'Groflah_Steadirt' AND loottable_id = 0;
SELECT ROW_COUNT() AS groflah; -- 1

-- 2. Mojax's note
UPDATE npc_types SET loottable_id = 88167 WHERE id IN (21050, 21120) AND name = 'Mojax_Hikspin' AND loottable_id = 0;
SELECT ROW_COUNT() AS mojax; -- 2

-- 3. The quest orc
UPDATE npc_types SET npc_faction_id = 0 WHERE id = 10202 AND name = 'Orc_Centurion' AND npc_faction_id = 17143;
SELECT ROW_COUNT() AS quest_orc; -- 1

-- 4. Jerra's flail and helm
UPDATE tradeskill_recipe SET tradeskill = 63 WHERE id = 10038 AND tradeskill = 59;
SELECT ROW_COUNT() AS flail; -- 1
UPDATE tradeskill_recipe_entries SET componentcount = 2 WHERE recipe_id = 10039 AND item_id = 19860 AND componentcount = 1;
SELECT ROW_COUNT() AS helm; -- 1

-- 5. Marv's sleeves, pantaloons and robe
UPDATE tradeskill_recipe_entries SET item_id = 19876 WHERE recipe_id IN (10063, 10064) AND item_id = 19875;
SELECT ROW_COUNT() AS sleeves_and_pantaloons; -- 2
UPDATE tradeskill_recipe_entries SET item_id = 19877 WHERE recipe_id = 10066 AND item_id = 19875;
SELECT ROW_COUNT() AS robe; -- 1

COMMIT;

-- After: 10202 faction 0; 10204 the new loot table; 21050 and 21120 loot table 88167
SELECT id, name, loottable_id, npc_faction_id FROM npc_types WHERE id IN (10202, 10204, 21050, 21120);
-- After: three rows: 10204 with 18818, 21050 and 21120 with 18822, all probability 100, chance 100
SELECT n.id, n.name, de.item_id, le.probability, de.chance FROM npc_types n
JOIN loottable_entries le ON le.loottable_id = n.loottable_id
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id WHERE n.id IN (10204, 21050, 21120) ORDER BY n.id;
-- After: 63
SELECT id, name, tradeskill FROM tradeskill_recipe WHERE id = 10038;
-- After: 19860 x2 in 10039, 19876 x1 in 10063 and 10064, 19877 x1 in 10066
SELECT recipe_id, item_id, componentcount FROM tradeskill_recipe_entries
WHERE recipe_id IN (10039, 10063, 10064, 10066) AND item_id IN (19860, 19875, 19876, 19877) ORDER BY recipe_id;

-- To undo (then restart freporte and commons):
-- UPDATE npc_types n JOIN loottable l ON l.id = n.loottable_id SET n.loottable_id = 0 WHERE n.id = 10204 AND l.name = 'freporte_Groflah_Steadirt';
-- DELETE le FROM loottable_entries le JOIN loottable l ON l.id = le.loottable_id WHERE l.name = 'freporte_Groflah_Steadirt';
-- DELETE de FROM lootdrop_entries de JOIN lootdrop l ON l.id = de.lootdrop_id WHERE l.name = 'freporte_Groflah_Steadirt_flier';
-- DELETE FROM loottable WHERE name = 'freporte_Groflah_Steadirt';
-- DELETE FROM lootdrop WHERE name = 'freporte_Groflah_Steadirt_flier';
-- UPDATE npc_types SET loottable_id = 0 WHERE id IN (21050, 21120) AND loottable_id = 88167;
-- UPDATE npc_types SET npc_faction_id = 17143 WHERE id = 10202 AND npc_faction_id = 0;
-- UPDATE tradeskill_recipe SET tradeskill = 59 WHERE id = 10038 AND tradeskill = 63;
-- UPDATE tradeskill_recipe_entries SET componentcount = 1 WHERE recipe_id = 10039 AND item_id = 19860 AND componentcount = 2;
-- UPDATE tradeskill_recipe_entries SET item_id = 19875 WHERE recipe_id IN (10063, 10064) AND item_id = 19876;
-- UPDATE tradeskill_recipe_entries SET item_id = 19875 WHERE recipe_id = 10066 AND item_id = 19877;
