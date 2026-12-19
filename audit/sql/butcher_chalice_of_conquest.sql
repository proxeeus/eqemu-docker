-- Chalice of Conquest Quest (butcher, cross-zone). Run on the live database on 2026-12-19 (recipe id 10118).
--
-- Afterwards: npc_types and npc_faction are read when an NPC spawns, so Nicholas, Datur and Klunga need a respawn
-- (or a zone restart of rathemtn, kaladimb and cauldron). Tradeskill recipes are read from the database at each combine.
-- Goes with the script changes in content/quests: cauldron/#Captain_Klunga.lua (turns him hostile with npc_faction 20207
-- once he drops the chalice) and kaladimb/Priestess_Ghalea.pl (faction checked before the Fairy Dust is taken).

-- butcher-28a066: Nicholas (rathemtn) uses npc_faction 2681, which has primary faction 0, so $faction is always 5
-- and his amiable gates for the stem 12276, Klunga's Bracelet 12280 and the Boots of Ro mold never pass.
-- Give him Nancine's npc_faction 2661 (the paladin in his camp): primary Clerics of Underfoot 227, hits
-- 227/274/293 at -30, the three factions the wiki lists for Nicholas.
UPDATE npc_types SET npc_faction_id = 2661 WHERE id IN (50100, 50163, 50183) AND npc_faction_id = 2681;

-- butcher-923c12: Datur Nightseer (kaladimb) uses npc_faction 16819, primary 0, so his '$faction <= 4' test for the
-- full Chalice Case never passes. Give him Brenthalion Aleslammer's npc_faction 18262 (same spawn): primary 227,
-- hits 227/274/297/216 at -30, exactly the four the wiki lists for Datur.
UPDATE npc_types SET npc_faction_id = 18262 WHERE id = 67029 AND npc_faction_id = 16819;

-- butcher-131df7: Captain Klunga (cauldron) spawns on npc_faction 20207 (primary General KOS) with aggro radius 70,
-- so he attacks before he can be given the shovel. With no faction he is indifferent to everyone
-- (server/zone/client.cpp:8113) and waits; his script sets 20207 when he drops the chalice.
UPDATE npc_types SET npc_faction_id = 0 WHERE id = 70070 AND npc_faction_id = 20207;

-- butcher-ee1d67: no recipe makes the full Chalice Case 12279. Chalice of Conquest 12274 + Candle of Bravery 12277
-- in the empty Chalice Case 17976 (bagtype 13, 2 slots) -> 12279. Set up like Dok's honeyjar, recipe 9919:
-- quest combine (tradeskill 75), no fail, the case is used up. Run it once: a second run adds a second recipe.
INSERT INTO tradeskill_recipe (name, tradeskill, skillneeded, trivial, nofail, replace_container, notes, enabled)
VALUES ('Full_Chalice_Case', 75, 0, 0, 1, 1, 'Chalice of Conquest quest, Dru Razbind in Butcherblock', 1);
SET @r = LAST_INSERT_ID();

INSERT INTO tradeskill_recipe_entries (recipe_id, item_id, successcount, failcount, componentcount, salvagecount, iscontainer)
VALUES (@r, 17976, 0, 0, 0, 0, 1),
       (@r, 12274, 0, 0, 1, 0, 0),
       (@r, 12277, 0, 0, 1, 0, 0),
       (@r, 12279, 1, 0, 0, 0, 0);

-- Checks
SELECT id, name, npc_faction_id FROM npc_types WHERE id IN (50100, 50163, 50183, 67029, 70070);
SELECT r.id, r.name, r.tradeskill, r.nofail, r.replace_container, e.item_id, e.successcount, e.componentcount, e.iscontainer
FROM tradeskill_recipe r JOIN tradeskill_recipe_entries e ON e.recipe_id = r.id
WHERE r.id = @r;
