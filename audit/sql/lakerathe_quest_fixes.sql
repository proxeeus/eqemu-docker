-- Lake Rathetear (lakerathe): Princess Lenya and the fish food that frees her. Run on the live database on 2026-12-31 (recipe 10129).
--
-- 1. The princess, finding lakerathe-c0ace8 (the same as felwithea-cd9986)
--    lakerathe/a_royal_fish.pl spawns npc 51176, which doesn't exist. This adds it as Princess_Lenya_Thex, so her script
--    (lakerathe/Princess_Lenya_Thex.pl) runs. Every value is from P2002, which has her under the same id, except the faction id:
--    P2002's 365 (Clerics of Tunare first, then King Tearis Thex and Anti-Mage) is another faction here, so she gets 20129,
--    Tolon Nurbyte's, with the same three. P2002 has her at level 25, the wiki at 26.
--
-- 2. The fish food, finding felwithea-72e8ec
--    The fish wants Fish Food 12271, and nothing makes it. Without this part the princess can't be reached. New recipe in the
--    Fish Food Vial 17974: 3 Fairy Dust and 1 Sand of Ro, no skill, no fail, the vial is used up. All of it is as in P2002; the
--    wiki and Tyrana's note 18943 give the same ingredients.
--
-- Both parts only insert what is missing, so the file is safe to run twice: a second run adds 0 rows.
--
-- Afterwards: restart the zone lakerathe. The recipe works at once.

-- Before
SELECT id, name FROM npc_types WHERE id = 51176 OR name = 'Princess_Lenya_Thex'; -- 0 rows
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 20129; -- Tolon_Nurbyte, 226
SELECT recipe_id, item_id FROM tradeskill_recipe_entries WHERE item_id IN (12271, 17974); -- 0 rows

-- 1. Princess Lenya Thex
INSERT INTO npc_types (id, name, level, race, class, bodytype, gender, hp, mana, texture, face, size, hp_regen_rate, mana_regen_rate,
	npc_spells_id, npc_faction_id, mindmg, maxdmg, special_abilities, aggroradius, runspeed, walkspeed,
	MR, CR, DR, FR, PR, Corrup, PhR, see_invis_undead, AC, STR, STA, DEX, AGI, _INT, WIS, CHA, isquest)
SELECT 51176, 'Princess_Lenya_Thex', 25, 5, 2, 1, 1, 810, 1050, 2, 1, 6, 24, 32,
	1, 20129, 3, 52, '10,1', 70, 1.325, 1,
	25, 25, 25, 25, 25, 9, 10, 1, 107, 81, 81, 81, 81, 81, 81, 81, 1
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM npc_types WHERE id = 51176);
SELECT ROW_COUNT() AS new_npc; -- 1

-- 2. Fish Food
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled, must_learn, quest)
SELECT 'Fish Food', 75, 0, 0, 1, 1, 'lakerathe, Princess Lenya', 1, 0, 0 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE item_id = 12271 AND successcount > 0);
SELECT ROW_COUNT() AS new_recipe; -- 1
SET @r = (SELECT MIN(id) FROM tradeskill_recipe WHERE name = 'Fish Food' AND notes = 'lakerathe, Princess Lenya');
INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
SELECT @r, v.item_id, v.successcount, 0, v.componentcount, v.salvagecount, v.iscontainer FROM (
	SELECT 17974 AS item_id, 0 AS successcount, 0 AS componentcount, 0 AS salvagecount, 1 AS iscontainer
	UNION ALL SELECT 12106, 0, 3, 3, 0 UNION ALL SELECT 16904, 0, 1, 1, 0 UNION ALL SELECT 12271, 1, 0, 0, 0
) v WHERE @r IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tradeskill_recipe_entries WHERE recipe_id = @r);
SELECT ROW_COUNT() AS new_entries; -- 4

-- After
SELECT id, name, level, race, gender, class, hp, npc_faction_id FROM npc_types WHERE id = 51176; -- 1 row
SELECT r.id, r.name, r.nofail, r.replace_container, e.item_id, e.componentcount, e.successcount, e.iscontainer
FROM tradeskill_recipe r JOIN tradeskill_recipe_entries e ON e.recipe_id = r.id WHERE r.notes = 'lakerathe, Princess Lenya' ORDER BY e.id; -- 4 rows

-- To undo:
-- DELETE FROM npc_types WHERE id = 51176 AND name = 'Princess_Lenya_Thex';
-- DELETE e FROM tradeskill_recipe_entries e JOIN tradeskill_recipe r ON r.id = e.recipe_id WHERE r.notes = 'lakerathe, Princess Lenya';
-- DELETE FROM tradeskill_recipe WHERE notes = 'lakerathe, Princess Lenya';
