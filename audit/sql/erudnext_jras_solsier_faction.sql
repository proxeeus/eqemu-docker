-- Poacher's Head Quest (erudnext): Jras Solsier belongs to the Peace Keepers, finding erudnext-8e93ef. Run on the live database on 2026-12-26 (2 rows).
--
-- He stands in the Temple of Divine Light and speaks for the Peacekeepers of Quellious, and his hand-ins raise
-- Peace Keepers (298). His own faction is Deepwater Knights (242), the temple of Prexus, so his quest doesn't change
-- how he sees the player. His hand-in now needs amiable, which makes this matter.
--
--   npc_faction 2367          before                    after
--   primaryfaction            242 Deepwater Knights     298 Peace Keepers
--   entry worth -30 per kill  242                       298
--
-- After this his faction set is the same as that of Reklon Gnallen (2843), a paladin guildmaster of the same temple.
-- Only Jras (npc 24043) uses set 2367.
--
-- The current values come from the audit's copy of the database. The statements only touch rows that still have the old
-- values, so they are safe to run twice, and 0 rows changed means that the live row differs: look at it first.
--
-- Afterwards: restart the erudnext zone, because a running zone keeps the NPC and faction data it has already loaded.

-- Before
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 2367; -- Jras_Solsier, 242
SELECT faction_id, value, npc_value, temp FROM npc_faction_entries WHERE npc_faction_id = 2367; -- 242, 265, 266, 267, 289
SELECT id, name FROM npc_types WHERE npc_faction_id = 2367; -- only 24043 Jras_Solsier

UPDATE npc_faction SET primaryfaction = 298
WHERE id = 2367 AND name = 'Jras_Solsier' AND primaryfaction = 242; -- 1 row

UPDATE npc_faction_entries SET faction_id = 298
WHERE npc_faction_id = 2367 AND faction_id = 242; -- 1 row

-- After
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 2367; -- 298
SELECT faction_id, value, npc_value, temp FROM npc_faction_entries WHERE npc_faction_id = 2367; -- 265, 266, 267, 289, 298

-- To undo:
-- UPDATE npc_faction SET primaryfaction = 242 WHERE id = 2367;
-- UPDATE npc_faction_entries SET faction_id = 242 WHERE npc_faction_id = 2367 AND faction_id = 298;
