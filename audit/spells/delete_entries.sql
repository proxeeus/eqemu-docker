-- Spell audit: list entries whose spell the client lacks, where the same list already has a client
-- spell of the same type for those levels. Deleting them changes nothing the player can see except that
-- the cast becomes visible. Not run.

DELETE FROM npc_spells_entries WHERE id = 2787;  -- ZonersLevitate: 769 Levitate Test (cast, type 8, levels 1-255)
