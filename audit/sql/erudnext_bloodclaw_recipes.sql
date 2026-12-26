-- Collier's Weapon Treatment (erudnext): the Bloodclaw recipes, findings erudnext-a2c4dd and erudnext-bb28b1.
-- Run on the live database on 2026-12-26 (new recipes 10119 to 10122).
--
-- The Thick Caustic Liquid 22571 and one forged weapon in a forge make the Bloodclaw weapon, as on wiki:Collier's_Weapon_Treatment.
-- 1. The two recipes that exist (9707 long sword, 9708 scimitar) take the forged weapon instead of the plain one.
--    From then on a plain Long Sword 5002 or Scimitar 5009 no longer combines.
-- 2. Four new recipes: battle axe, dagger, mace and rapier. Settings as in 9707: blacksmithing, forge (container 17), can't fail.
--    The wiki knows no trivial (only "< 157" for the mace), so it stays 0 as in 9707.
--
-- It is safe to run twice: a second run changes 0 rows.
--
-- Afterwards: nothing to restart for this, recipes are read at every combine. Collier.lua (same change) needs a quest reload in erudnext.

-- Before: 9707 with 5002 and 9708 with 5009
SELECT r.id, r.name, e.item_id, i.name AS component FROM tradeskill_recipe r
JOIN tradeskill_recipe_entries e ON e.recipe_id = r.id AND e.componentcount > 0 JOIN items i ON i.id = e.item_id
WHERE r.name LIKE 'Bloodclaw %' ORDER BY r.id, e.item_id;

START TRANSACTION;

UPDATE tradeskill_recipe_entries SET item_id = 21511 WHERE recipe_id = 9707 AND item_id = 5002 AND componentcount = 1; -- Forged Long Sword
UPDATE tradeskill_recipe_entries SET item_id = 21505 WHERE recipe_id = 9708 AND item_id = 5009 AND componentcount = 1; -- Forged Scimitar

INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, enabled)
SELECT w.name, 63, 0, 0, 1, 0, 1
FROM (SELECT 'Bloodclaw Battle Axe' AS name UNION ALL SELECT 'Bloodclaw Dagger'
      UNION ALL SELECT 'Bloodclaw Mace' UNION ALL SELECT 'Bloodclaw Rapier') w
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe r WHERE r.name = w.name);
SELECT ROW_COUNT() AS new_recipes; -- 4

-- Four rows per recipe: the result, the liquid, the forged weapon, the forge
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT r.id, p.item_id, p.success, 0, p.component, 0, p.container
FROM (          SELECT 'Bloodclaw Battle Axe' AS name, 2563 AS item_id, 1 AS success, 0 AS component, 0 AS container
      UNION ALL SELECT 'Bloodclaw Battle Axe', 22571, 0, 1, 0
      UNION ALL SELECT 'Bloodclaw Battle Axe', 21503, 0, 1, 0 -- Forged Battle Axe
      UNION ALL SELECT 'Bloodclaw Battle Axe',    17, 0, 0, 1
      UNION ALL SELECT 'Bloodclaw Dagger',      2560, 1, 0, 0
      UNION ALL SELECT 'Bloodclaw Dagger',     22571, 0, 1, 0
      UNION ALL SELECT 'Bloodclaw Dagger',     21500, 0, 1, 0 -- Forged Dagger
      UNION ALL SELECT 'Bloodclaw Dagger',        17, 0, 0, 1
      UNION ALL SELECT 'Bloodclaw Mace',        2566, 1, 0, 0
      UNION ALL SELECT 'Bloodclaw Mace',       22571, 0, 1, 0
      UNION ALL SELECT 'Bloodclaw Mace',       21506, 0, 1, 0 -- Forged Mace
      UNION ALL SELECT 'Bloodclaw Mace',          17, 0, 0, 1
      UNION ALL SELECT 'Bloodclaw Rapier',      2561, 1, 0, 0
      UNION ALL SELECT 'Bloodclaw Rapier',     22571, 0, 1, 0
      UNION ALL SELECT 'Bloodclaw Rapier',     21501, 0, 1, 0 -- Forged Rapier
      UNION ALL SELECT 'Bloodclaw Rapier',        17, 0, 0, 1) p
JOIN tradeskill_recipe r ON r.name = p.name
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries e WHERE e.recipe_id = r.id);
SELECT ROW_COUNT() AS new_entries; -- 16

COMMIT;

-- After: six recipes, each with 22571 and its forged weapon
SELECT r.id, r.name, e.item_id, i.name AS component FROM tradeskill_recipe r
JOIN tradeskill_recipe_entries e ON e.recipe_id = r.id AND e.componentcount > 0 JOIN items i ON i.id = e.item_id
WHERE r.name LIKE 'Bloodclaw %' ORDER BY r.id, e.item_id;

-- To undo:
-- UPDATE tradeskill_recipe_entries SET item_id = 5002 WHERE recipe_id = 9707 AND item_id = 21511;
-- UPDATE tradeskill_recipe_entries SET item_id = 5009 WHERE recipe_id = 9708 AND item_id = 21505;
-- DELETE e FROM tradeskill_recipe_entries e JOIN tradeskill_recipe r ON r.id = e.recipe_id
--   WHERE r.name IN ('Bloodclaw Battle Axe', 'Bloodclaw Dagger', 'Bloodclaw Mace', 'Bloodclaw Rapier');
-- DELETE FROM tradeskill_recipe WHERE name IN ('Bloodclaw Battle Axe', 'Bloodclaw Dagger', 'Bloodclaw Mace', 'Bloodclaw Rapier');
