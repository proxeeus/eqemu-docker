-- The Greater Faydark (gfaydark): Scout Blade. Run on the live database on 2027-01-01.
--
-- Xentil Herkanon 6186 in Highkeep, finding gfaydark-de21b4
--    Killing him raises Corrupt Qeynos Guards (230) by 10. On the wiki, and in the log in EverQuest.chm, it gets worse. Every other faction
--    list that lowers Circle of Unseen Hands by 30 and holds 230 lowers that one by 30 too, with npc_value 1. He gets the same. Nobody else
--    uses faction list 20145. His other four factions already go the way the wiki says.
--
-- The file is safe to run twice: a second run changes 0 rows. If the first run shows another number than the comment behind it, stop and
-- look at the live row first.
--
-- Afterwards: restart the zone highkeep.

-- Before
SELECT id, name FROM npc_types WHERE npc_faction_id = 20145; -- 1 row: 6186, Xentil_Herkanon
SELECT faction_id, value, npc_value FROM npc_faction_entries WHERE npc_faction_id = 20145 ORDER BY faction_id; -- 223 -30 1, 230 10 0, 262 10 0, 273 -30 1, 291 10 0

UPDATE npc_faction_entries SET value = -30, npc_value = 1 WHERE npc_faction_id = 20145 AND faction_id = 230 AND value = 10 AND npc_value = 0;
SELECT ROW_COUNT() AS corrupt_qeynos_guards; -- 1

-- After
SELECT faction_id, value, npc_value FROM npc_faction_entries WHERE npc_faction_id = 20145 ORDER BY faction_id; -- 223 -30 1, 230 -30 1, 262 10 0, 273 -30 1, 291 10 0

-- To undo:
-- UPDATE npc_faction_entries SET value = 10, npc_value = 0 WHERE npc_faction_id = 20145 AND faction_id = 230 AND value = -30;
