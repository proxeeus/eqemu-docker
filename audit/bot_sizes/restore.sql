-- Bots saved at the size of an illusion. NOT RUN.
--
-- A bot that dropped Lich was given the skeleton's size (4) and saved with it. Six necromancers have it: Utelin, Rukil, Yidazen,
-- Inieraru, Aaneb and the deleted Moltor. Humans, Erudites and Iksar are size 6.
-- The cause is fixed in the server branch fix/client-appearance. Install that first: the old server can save a wrong size again.
--
-- Camp these bots before running it (a spawned bot saves its own size back). In the eqemu-docker folder:
--   docker compose exec -T db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' < audit/bot_sizes/restore.sql
-- Undo: rollback.sql, the same way. A second run changes nothing.

UPDATE bot_data SET size = 6 WHERE bot_id IN (14, 701, 704, 705, 706, 707) AND race IN (1, 3, 128) AND class = 11 AND size = 4;

-- Check: no rows. Every bot has the size of its race.
SELECT bot_id, name, race, size FROM bot_data
WHERE size <> CASE race WHEN 2 THEN 7 WHEN 4 THEN 5 WHEN 6 THEN 5 WHEN 7 THEN 5.5 WHEN 8 THEN 4 WHEN 9 THEN 8 WHEN 10 THEN 9
                        WHEN 11 THEN 3.5 WHEN 12 THEN 3 WHEN 130 THEN 7 ELSE 6 END;
