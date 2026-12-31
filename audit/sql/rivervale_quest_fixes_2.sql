-- Rivervale (rivervale): Shakey's Stuffing, the Sack of Hay in West Karana lies on the ground. Run on the live database on 2026-12-31.
--
-- Finding rivervale-3c651e: the two sacks appear at random spots of a field 1523 by 1524 units wide, always at height 46. The ground there
-- lies between -10 and 42, and 99% of the spots are more than 5 units below the sack.
--
-- The report proposed fix_z = 0. That is not enough: the server corrects the height only when the zone starts. After a pickup the next sack
-- takes a new spot and keeps the height of the old one (RandomSpawn in zone/object.cpp). So the sacks now stay in one flat part of the same
-- field: 300 by 560 units next to the Millers, without trees or buildings. The ground there lies between -3.9 and -3.3 in
-- maps/base/qey2hh1.map, checked every 5 units. At -3.2 a sack is never under the ground and at most 0.7 above it.
-- The number of sacks (2) and the 5 minutes until the next one don't change.
--
-- Safe to run twice: a second run changes 0 rows. If the first run shows another number than the comment behind it, look at the live row
-- first. ground_spawns is MyISAM, so there is no transaction.
--
-- Afterwards: restart the zone qey2hh1.

-- Before
SELECT id, zoneid, item, min_x, max_x, min_y, max_y, max_z, max_allowed, respawn_timer, fix_z FROM ground_spawns WHERE id = 56;
-- 56, 12, 13990, -5757, -4234, -3844, -2320, 46, 2, 300, 1

UPDATE ground_spawns SET max_x = -5457, min_y = -2924, max_y = -2364, max_z = -3.2 WHERE id = 56 AND zoneid = 12 AND item = 13990 AND max_z = 46;
SELECT ROW_COUNT() AS hay; -- 1

-- After
SELECT id, min_x, max_x, min_y, max_y, max_z FROM ground_spawns WHERE id = 56; -- -5757, -5457, -2924, -2364, -3.2

-- To undo:
-- UPDATE ground_spawns SET max_x = -4234, min_y = -3844, max_y = -2320, max_z = 46 WHERE id = 56 AND zoneid = 12 AND item = 13990;
