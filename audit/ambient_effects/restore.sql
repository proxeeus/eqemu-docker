-- Ambient effects (smoke, fire, sparkles) of the Stonebrunt Mountains (36) and the Plane of Growth (17), from the Project 2002 dump.
-- APPLIED to the live database on 2026-12-27. Read README.md first. To apply it elsewhere, run it by hand, in the eqemu-docker folder; the two zones read this table when they boot:
--   docker compose exec -T db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' < audit/ambient_effects/restore.sql
-- Undo: rollback.sql, the same way.
-- doors is MyISAM (no transactions). Every statement checks the old state, so a second run changes nothing.

-- 1. Stonebrunt Mountains: the rows are there, their effect number is blank.
UPDATE doors SET door_param = 132, invert_state = 1 WHERE zone = 'stonebrunt' AND version = 0 AND opentype = 53 AND name = 'CRATEG' AND door_param = 0 AND invert_state = 0
  AND doorid IN (20,21,22,23,31,32,33,35,36,37,48,49,50,51,52,53,54,55,56);
UPDATE doors SET door_param = 142, invert_state = 1 WHERE zone = 'stonebrunt' AND version = 0 AND opentype = 53 AND name = 'CRATEG' AND door_param = 0 AND invert_state = 0
  AND doorid IN (24,25,26,27,28,29,30,38,39,40,41,42,43,44,45,46,47);

-- 2. Plane of Growth: no door rows at all. Door 0 of the dump becomes 17.
INSERT INTO doors (doorid, zone, version, name, pos_y, pos_x, pos_z, heading, opentype, door_param, invert_state)
SELECT t.* FROM (
  SELECT 17 AS doorid, 'growthplane' AS zone, 0 AS version, 'CRATEG' AS name, 3771.56 AS pos_y, 944.711 AS pos_x, 378.926 AS pos_z, 49.3603 AS heading, 53 AS opentype, 128 AS door_param, 1 AS invert_state UNION ALL
  SELECT 1, 'growthplane', 0, 'CRATEG', 3770.56, 959.494, 378.929, 509.62, 53, 128, 1 UNION ALL
  SELECT 2, 'growthplane', 0, 'CRATEG', 3771.81, 969.962, 378.439, 9.30032, 53, 128, 1 UNION ALL
  SELECT 3, 'growthplane', 0, 'CRATEG', 3738.83, 968.807, -62.7546, 390.18, 53, 132, 1 UNION ALL
  SELECT 4, 'growthplane', 0, 'CRATEG', 3740.81, 952.142, -62.8105, 113.98, 53, 132, 1 UNION ALL
  SELECT 5, 'growthplane', 0, 'CRATEG', 3742.39, 939.625, -62.974, 138.32, 53, 132, 1 UNION ALL
  SELECT 6, 'growthplane', 0, 'CRATEG', -3852.24, -249.861, 309.123, 240.26, 53, 133, 1 UNION ALL
  SELECT 7, 'growthplane', 0, 'CRATEG', -3853.17, -227.593, 306.557, 389.34, 53, 133, 1 UNION ALL
  SELECT 8, 'growthplane', 0, 'CRATEG', -3852.82, -240.981, 308.086, 33.46, 53, 133, 1 UNION ALL
  SELECT 9, 'growthplane', 0, 'CRATEG', -3853.67, -221.497, 305.626, 83.92, 53, 134, 1 UNION ALL
  SELECT 10, 'growthplane', 0, 'CRATEG', -3834.38, -244.116, 199.13, 262.34, 53, 132, 1 UNION ALL
  SELECT 11, 'growthplane', 0, 'CRATEG', -3833.77, -253.064, 207.818, 259.44, 53, 132, 1 UNION ALL
  SELECT 12, 'growthplane', 0, 'CRATEG', -3833.39, -258.78, 214.389, 224.5, 53, 134, 1 UNION ALL
  SELECT 13, 'growthplane', 0, 'CRATEG', -3809.04, -253.258, -85.3129, 257.8, 53, 132, 1 UNION ALL
  SELECT 14, 'growthplane', 0, 'CRATEG', -3812.67, -239.755, -85.321, 413.14, 53, 132, 1 UNION ALL
  SELECT 15, 'growthplane', 0, 'CRATEG', -3814, -230.149, -85.3735, 164.4, 53, 132, 1 UNION ALL
  SELECT 16, 'growthplane', 0, 'CRATEG', -3833.35, -258.537, 216.678, 245.32, 53, 118, 1
) t WHERE NOT EXISTS (SELECT 1 FROM doors d WHERE d.zone = 'growthplane' AND d.version = 0);

-- Expect 36 and 17.
SELECT zone, COUNT(*) AS effects FROM doors WHERE opentype = 53 AND door_param > 0 AND zone IN ('stonebrunt', 'growthplane') GROUP BY zone;
