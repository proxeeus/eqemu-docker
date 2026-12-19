-- Duster Models (akanon), findings akanon-459b44 and akanon-c8f69a. Run on the live database on 2026-12-19
-- (new loot table 88452, lootdrops 89468 and 89469, grid 54 in zone 55).
--
-- Afterwards: zones load loot and grids when they boot (server/zone/zone_loot.cpp:8), so restart akanon.
-- A Duster V already up keeps the loot he spawned with.
-- Run it once: a second run adds a second scrap to each Duster and fails on the grid (duplicate key).
--
-- akanon-459b44: neither Duster drops his scrap. Duster V (npc 55163) has loottable_id 0; Duster X (npc 55334)
-- has loot table 88113 '##Duster_X' with no entries (only 55334 uses it). The wiki (Duster_V, Duster_X) has both
-- always drop it, and P2002 agrees (its loot tables 93399 and 93436: scrap at 100%, mindrop 1).
--   Duster V -> new loot table 'Duster_V' with new lootdrop 'Duster_V_Scrap':  Scrap Metal 13216, 100%
--   Duster X -> loot table 88113 gets new lootdrop 'Duster_X_Scrap':          Scrap Metal 13217, 100%
-- Coin is left as it is (0); the wiki has 17 copper on Duster V and 3 gold 5 silver 8 copper on Duster X.

INSERT INTO lootdrop (name, min_expansion, max_expansion) VALUES ('Duster_V_Scrap', -1, -1);
SET @ldv = LAST_INSERT_ID();
INSERT INTO lootdrop_entries
  (lootdrop_id, item_id, item_charges, equip_item, chance, disabled_chance, trivial_min_level, trivial_max_level,
   multiplier, npc_min_level, npc_max_level, min_expansion, max_expansion)
VALUES (@ldv, 13216, 1, 0, 100, 0, 0, 0, 1, 0, 0, -1, -1);

INSERT INTO loottable (name, mincash, maxcash, avgcoin, done, min_expansion, max_expansion)
VALUES ('Duster_V', 0, 0, 0, 0, -1, -1);
SET @ltv = LAST_INSERT_ID();
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (@ltv, @ldv, 1, 1, 1, 100);
UPDATE npc_types SET loottable_id = @ltv WHERE id = 55163 AND loottable_id = 0;

INSERT INTO lootdrop (name, min_expansion, max_expansion) VALUES ('Duster_X_Scrap', -1, -1);
SET @ldx = LAST_INSERT_ID();
INSERT INTO lootdrop_entries
  (lootdrop_id, item_id, item_charges, equip_item, chance, disabled_chance, trivial_min_level, trivial_max_level,
   multiplier, npc_min_level, npc_max_level, min_expansion, max_expansion)
VALUES (@ldx, 13217, 1, 0, 100, 0, 0, 0, 1, 0, 0, -1, -1);
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (88113, @ldx, 1, 1, 1, 100);

-- akanon-c8f69a: Drekon spawns Duster X at the end of the pier (-300, 1504, -120) on grid 54, which doesn't exist in
-- akanon (zone 55; its only grids are 1-53). This is P2002's grid 39 for Duster X in akanon, copied point for point
-- (P2002_Final.sql, grid_entries 39/55/1-25). ##Duster_X.lua already matches it, so the script stays as it is:
--   e.wp 5  = number 6,  the midpoint at the bridge (-234, 1677): says his line, starts running
--   e.wp 12 = number 13, the origin on the wall (-365, 1923):     says his line
--   e.wp 24 = number 25, the end of the pier (-300, 1504):        says his line, walks again
-- That is the wiki's cycle (Duster_Models): walk from the pier to the midpoint, pause, run to the wall, run back to
-- the pier, pause. Points 2-12 lead around the walls; 14-24 are the same points backwards.
-- Changed from P2002:
--   - number 25 (the pier) pauses 30 s like the midpoint, as the wiki says he pauses at the pier; P2002 has 0.
--   - headings are -1 (P2002 has 390 on number 6 and 0 on number 13, on a scale that may not be ours).
-- type 0 = circular (server/zone/common.h GridCircular), type2 1 = full pause (server/zone/waypoints.cpp:549), as in P2002.

INSERT INTO grid (id, zoneid, type, type2) VALUES (54, 55, 0, 1);
INSERT INTO grid_entries (gridid, zoneid, number, x, y, z, heading, pause, centerpoint) VALUES
  (54, 55,  1, -300, 1504, -120, -1,  0, 0),
  (54, 55,  2, -300, 1517, -120, -1,  0, 0),
  (54, 55,  3, -177, 1519, -120, -1,  0, 0),
  (54, 55,  4, -187, 1555, -120, -1,  0, 0),
  (54, 55,  5, -243, 1676, -121, -1,  0, 0),
  (54, 55,  6, -234, 1677, -121, -1, 30, 0),
  (54, 55,  7, -260, 1675, -121, -1,  0, 0),
  (54, 55,  8, -341, 1675, -121, -1,  0, 0),
  (54, 55,  9, -344, 1712, -122, -1,  0, 0),
  (54, 55, 10, -364, 1728, -122, -1,  0, 0),
  (54, 55, 11, -385, 1730, -122, -1,  0, 0),
  (54, 55, 12, -385, 1893, -122, -1,  0, 0),
  (54, 55, 13, -365, 1923, -122, -1,  5, 0),
  (54, 55, 14, -385, 1893, -122, -1,  0, 0),
  (54, 55, 15, -385, 1730, -122, -1,  0, 0),
  (54, 55, 16, -364, 1728, -122, -1,  0, 0),
  (54, 55, 17, -344, 1712, -122, -1,  0, 0),
  (54, 55, 18, -341, 1675, -121, -1,  0, 0),
  (54, 55, 19, -260, 1675, -121, -1,  0, 0),
  (54, 55, 20, -243, 1676, -121, -1,  0, 0),
  (54, 55, 21, -187, 1555, -120, -1,  0, 0),
  (54, 55, 22, -177, 1519, -120, -1,  0, 0),
  (54, 55, 23, -300, 1517, -120, -1,  0, 0),
  (54, 55, 24, -300, 1504, -120, -1,  0, 0),
  (54, 55, 25, -300, 1504, -120, -1, 30, 0);

-- Check: each Duster has one loot group holding only his scrap; grid 54 has 25 points.
SELECT n.id, n.name, lte.loottable_id, lte.lootdrop_id, lde.item_id, lde.chance, lte.mindrop
FROM npc_types n
JOIN loottable_entries lte ON lte.loottable_id = n.loottable_id
JOIN lootdrop_entries lde ON lde.lootdrop_id = lte.lootdrop_id
WHERE n.id IN (55163, 55334);
SELECT g.id, g.type, g.type2, COUNT(e.number) AS points
FROM grid g JOIN grid_entries e ON e.gridid = g.id AND e.zoneid = g.zoneid
WHERE g.id = 54 AND g.zoneid = 55 GROUP BY g.id, g.type, g.type2;
