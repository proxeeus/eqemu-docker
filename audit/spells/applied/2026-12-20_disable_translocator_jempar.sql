-- Travel: disable the spawn of #Translocator_Jempar (erudsxing, spawn2 6508), the only Translocator that spawns.
-- The Translocators stood in for broken boats on Live and aren't on P99; the boats run on their own NPCs
-- (Sea King, Sabrina on the Erudin - Erud's Crossing - Qeynos route). Approved 2026-12-20.
-- Undo: DELETE FROM spawn2_disabled WHERE spawn2_id = 6508 AND instance_id = 0;
INSERT INTO spawn2_disabled (spawn2_id, instance_id, disabled) VALUES (6508, 0, 1);
