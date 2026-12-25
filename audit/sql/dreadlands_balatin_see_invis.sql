-- The Lost Circle (dreadlands): Brother Balatin's invisibility settings are the wrong way round. Run on the live database on 2026-12-25 (4 rows).
--
-- wiki:Brother_Balatin lists "See Invis vs Undead" as his special, and wiki:The_Lost_Circle says that normal Invisibility
-- works for the hand-in (after Pacify) and Invisibility versus Undead doesn't. Here all four versions of him have
-- see_invis 1 and see_invis_undead 0: he sees through Invisibility, and Invisibility versus Undead hides the player
-- (server/zone/mob.cpp, IsInvisible).
--
-- The current values come from the audit's copy of the database. The statement only touches rows that still have the old
-- values, so it is safe to run twice, and fewer than 4 rows changed means that a live row differs: look at it first.
--
-- Afterwards: restart the dreadlands zone, because a running zone keeps the NPC data it has already loaded.

-- Before
SELECT id, name, level, see_invis, see_invis_undead FROM npc_types WHERE id IN (86022, 86113, 86114, 86136); -- 1, 0

UPDATE npc_types SET see_invis = 0, see_invis_undead = 1
WHERE id IN (86022, 86113, 86114, 86136) AND name = 'Brother_Balatin' AND see_invis = 1 AND see_invis_undead = 0; -- 4 rows

-- After
SELECT id, name, level, see_invis, see_invis_undead FROM npc_types WHERE id IN (86022, 86113, 86114, 86136); -- 0, 1

-- To undo:
-- UPDATE npc_types SET see_invis = 1, see_invis_undead = 0 WHERE id IN (86022, 86113, 86114, 86136);
