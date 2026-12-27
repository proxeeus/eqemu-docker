-- Undoes restore.sql: blanks the 36 Stonebrunt effect numbers again and removes the 17 Plane of Growth rows.
--   docker compose exec -T db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' < audit/ambient_effects/rollback.sql

UPDATE doors SET door_param = 0, invert_state = 0 WHERE zone = 'stonebrunt' AND version = 0 AND opentype = 53 AND name = 'CRATEG' AND door_param = 132 AND invert_state = 1
  AND doorid IN (20,21,22,23,31,32,33,35,36,37,48,49,50,51,52,53,54,55,56);
UPDATE doors SET door_param = 0, invert_state = 0 WHERE zone = 'stonebrunt' AND version = 0 AND opentype = 53 AND name = 'CRATEG' AND door_param = 142 AND invert_state = 1
  AND doorid IN (24,25,26,27,28,29,30,38,39,40,41,42,43,44,45,46,47);
DELETE FROM doors WHERE zone = 'growthplane' AND version = 0 AND opentype = 53 AND name = 'CRATEG' AND invert_state = 1 AND doorid BETWEEN 1 AND 17;
