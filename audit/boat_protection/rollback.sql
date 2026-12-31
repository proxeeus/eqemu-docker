-- Undoes protect.sql: gives the 25 boats their old special_abilities back.
--   docker compose exec -T db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' < audit/boat_protection/rollback.sql
-- Restart ALL zones together afterwards.

START TRANSACTION;

UPDATE npc_types SET special_abilities = '' WHERE race IN (72,73) AND special_abilities = '19,1^20,1^24,1^35,1'
  AND id IN (1173,10183,10196,24056,34107,68150,68228,68319,68320,68321,69151,69153,96301,96316,96317,96355,96356,96357,96358,98053);

UPDATE npc_types SET special_abilities = '10,1' WHERE race IN (72,73) AND special_abilities = '10,1^19,1^20,1^24,1^35,1'
  AND id IN (84250,96320,96354);

UPDATE npc_types SET special_abilities = '19,1^20,1^24,1^10,1' WHERE race IN (72,73) AND special_abilities = '19,1^20,1^24,1^10,1^35,1'
  AND id IN (110083,110085);

COMMIT;
