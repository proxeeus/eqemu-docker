-- Undo restore.sql: the six bots go back to size 4. NOT RUN.
UPDATE bot_data SET size = 4 WHERE bot_id IN (14, 701, 704, 705, 706, 707) AND race IN (1, 3, 128) AND class = 11 AND size = 6;
