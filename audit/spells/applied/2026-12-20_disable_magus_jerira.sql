-- Travel: disable the spawn of Magus_Jerira (sro, spawn2 10829). The Magi are Non-P99 Content on the P99 wiki
-- (Wayfarers Brotherhood); their teleports cast later spells the 2001 client lacks. Approved 2026-12-20.
-- Undo: DELETE FROM spawn2_disabled WHERE spawn2_id = 10829 AND instance_id = 0;
INSERT INTO spawn2_disabled (spawn2_id, instance_id, disabled) VALUES (10829, 0, 1);
