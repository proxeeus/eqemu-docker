-- Spell audit: era items whose spell the client lacks, where P2002's item table and the item's P99 wiki
-- page both name the same spell the client has. Not run.

UPDATE items SET proceffect = 22 WHERE id = 10821;  -- Veridix's Shortsword: 6839 Static Strike -> 22 Force Shock (P2002 and P99 wiki)
