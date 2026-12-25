-- Sir Morgan's Armor (eastkarana): let Sir Morgan patrol his road, and put Squire Wimbley next to him. Run on the live database on 2026-12-25 (2 rows).
--
-- 1. Grid 115 has type 2, which sends Sir Morgan to random waypoints, straight across country. The wiki has him patrol the
--    road between the North Karana side and the Highpass entrance. Type 3 walks the waypoints 1 to 28 in order and back
--    again (server/zone/waypoints.cpp, GridPatrol). Only his spawn point (spawn2 13156) uses this grid.
--    It belongs with the new waypoint lines in content/quests/eastkarana/Sir_Morgan.lua.
-- 2. Squire Wimbley stands at 757, -36, about 550 units from Sir Morgan. The wiki has him at 220, -17 (its location reads
--    -17, 220), and Sir Morgan starts at 202, -14. The ground there is at 0.4 in the zone map and Sir Morgan's spawn
--    point is 3.7 above his ground, so z 4 is right. The heading stays.
--
-- The current values come from the audit's copy of the database. Each statement only touches a row that still has the old
-- values, so it is safe to run twice, and 0 rows changed the first time means that the live row differs: look at it first.
--
-- Afterwards: restart the eastkarana zone, because a running zone keeps the grids and spawn points it has already loaded.

-- Before
SELECT id, zoneid, type, type2 FROM grid WHERE id = 115 AND zoneid = 15; -- type 2
SELECT id, zone, x, y, z, heading FROM spawn2 WHERE id IN (13156, 26170); -- 26170: 756.612, -36.061062, -25.506405, 394

UPDATE grid SET type = 3 WHERE id = 115 AND zoneid = 15 AND type = 2; -- 1 row

UPDATE spawn2 SET x = 220, y = -17, z = 4
WHERE id = 26170 AND zone = 'eastkarana' AND x BETWEEN 756 AND 757 AND y BETWEEN -37 AND -36; -- 1 row

-- After
SELECT id, zoneid, type, type2 FROM grid WHERE id = 115 AND zoneid = 15; -- type 3
SELECT id, zone, x, y, z, heading FROM spawn2 WHERE id IN (13156, 26170); -- 26170: 220, -17, 4, 394

-- To undo:
-- UPDATE grid SET type = 2 WHERE id = 115 AND zoneid = 15;
-- UPDATE spawn2 SET x = 756.612, y = -36.061062, z = -25.506405 WHERE id = 26170;
