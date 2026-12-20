-- Spell audit: disable the spawn of Dible_Hedledrap (sro, spawn2 10818), the LDoN adventure-point vendor; his
-- reward list is 32 later-era augments (Radiant / Black Diamond / Slimestone...). No P99 page. 2026-12-20.
-- Undo: DELETE FROM spawn2_disabled WHERE spawn2_id = 10818 AND instance_id = 0;
INSERT INTO spawn2_disabled (spawn2_id, instance_id, disabled) VALUES (10818, 0, 1);
