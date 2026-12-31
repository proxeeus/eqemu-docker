-- Makes the ferries immune to attacks: 25 boat NPCs, only the special_abilities column.
-- Applied to the live DB 2026-12-27. Read README.md first. Run it by hand in the eqemu-docker folder, then restart ALL zones together (./eqctl mode ships):
--   docker compose exec -T db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' < audit/boat_protection/protect.sql
-- Undo: rollback.sql, the same way.
-- Every statement checks the old value and the race (72 ship, 73 skiff), so a second run changes nothing.
-- 19 no melee, 20 no spells, 24 never gets angry, 35 cannot be attacked by anybody. Body types stay as they are: see README.md.

START TRANSACTION;

-- No protection at all today (20).
UPDATE npc_types SET special_abilities = '19,1^20,1^24,1^35,1' WHERE race IN (72,73) AND special_abilities = ''
  AND id IN (1173,10183,10196,24056,34107,68150,68228,68319,68320,68321,69151,69153,96301,96316,96317,96355,96356,96357,96358,98053);

-- Only magical attacks (10) today (3).
UPDATE npc_types SET special_abilities = '10,1^19,1^20,1^24,1^35,1' WHERE race IN (72,73) AND special_abilities = '10,1'
  AND id IN (84250,96320,96354);

-- The two Iceclad boats: 35 is missing (2).
UPDATE npc_types SET special_abilities = '19,1^20,1^24,1^10,1^35,1' WHERE race IN (72,73) AND special_abilities = '19,1^20,1^24,1^10,1'
  AND id IN (110083,110085);

COMMIT;

-- Check: protected must be 25.
SELECT COUNT(*) AS boats, SUM(CONCAT('^', special_abilities, '^') LIKE '%^35,1^%') AS protected FROM npc_types WHERE id IN (1173,10183,10196,24056,34107,68150,68228,68319,68320,68321,69151,69153,96301,96316,96317,96355,96356,96357,96358,98053,84250,96320,96354,110083,110085);
