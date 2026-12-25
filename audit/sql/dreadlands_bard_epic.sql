-- Bard Epic Quest (dreadlands), findings dreadlands-103df7, dreadlands-d18a08 and dreadlands-9b46b0. Run on the live database on 2026-12-25 (6 rows).
--
-- The current values come from the audit's copy of the database. Every statement only touches rows that still have the
-- old value, so it is safe to run twice, and 0 rows changed means that the live row differs: look at it first.
-- No transaction: the spawn tables are MyISAM.
--
-- Afterwards: ./eqctl shared-memory (part 4 changes an item; it also restarts the zones, which parts 1 to 3 need:
-- unrest, sebilis and burningwood read factions, spawn times and loot when they boot).
-- NPCs already up keep the loot they spawned with.

-- Before
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 4305;                              -- Serra, 5015
SELECT id, name FROM npc_types WHERE npc_faction_id = 4305;                                    -- 63029 Serra only
SELECT * FROM npc_faction_entries WHERE npc_faction_id = 4305;                                 -- one row, 5015
SELECT loottable_id, lootdrop_id FROM loottable_entries WHERE lootdrop_id IN (81935, 11048);   -- 331, 21047 / 2762
SELECT id, respawntime, variance FROM spawn2 WHERE id = 22761;                                 -- 600, 0
SELECT id, Name, reqlevel FROM items WHERE id = 20542;                                         -- 0

-- 1. dreadlands-103df7: Serra (unrest, npc 63029) is on General KOS (5015, base -1500) and attacks every visible player,
--    so she refuses the Mechanical Doll. No other NPC uses npc_faction 4305. With primary faction 0 she is indifferent
--    to everyone (server/zone/client.cpp, GetReverseFactionCon). P2002 has her without a faction too.
UPDATE npc_faction SET primaryfaction = 0 WHERE id = 4305 AND primaryfaction = 5015; -- 1 row
DELETE FROM npc_faction_entries WHERE npc_faction_id = 4305 AND faction_id = 5015; -- 1 row

-- 2. dreadlands-d18a08: the Undead Dragongut Strings (20526, lootdrop 81935) only drop from the #Trakanon (89181, loottable
--    21047) that the Undead Bard's death spawns, as on wiki:Trakanon and in P2002. Loottable 331 is the normal Trakanon's
--    (89154) alone.
DELETE FROM loottable_entries WHERE loottable_id = 331 AND lootdrop_id = 81935; -- 1 row

--    An Undead Bard (89168) respawns after 18 hours +/- 3 (wiki:An_Undead_Bard) instead of 10 minutes. The server spreads
--    the variance half to each side (server/zone/spawn2.cpp, resetTimer), so 6 hours gives +/- 3.
UPDATE spawn2 SET respawntime = 64800, variance = 21600 WHERE id = 22761 AND respawntime = 600; -- 1 row

-- 3. dreadlands-9b46b0: Phurzikon (87148, loottable 1983, used by him alone) also drops the Red Wurm Gut (20528), 75% as in
--    P2002 (the wiki: about 80%). Lootdrop 11048 holds only the gut; Nezekezena keeps dropping it always.
INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
SELECT 1983, 11048, 1, 1, 1, 75 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM loottable_entries WHERE loottable_id = 1983 AND lootdrop_id = 11048); -- 1 row

-- 4. dreadlands-9b46b0: the Singing Short Sword (20542) requires level 46 (wiki:Singing_Short_Sword). P2002 has no required
--    level. Players and bots below 46 can't equip it any more.
UPDATE items SET reqlevel = 46 WHERE id = 20542 AND reqlevel = 0; -- 1 row

-- After
SELECT id, name, primaryfaction FROM npc_faction WHERE id = 4305;                              -- 0
SELECT COUNT(*) FROM npc_faction_entries WHERE npc_faction_id = 4305;                          -- 0
SELECT loottable_id, lootdrop_id, probability FROM loottable_entries WHERE lootdrop_id IN (81935, 11048); -- 21047 / 2762, 1983
SELECT id, respawntime, variance FROM spawn2 WHERE id = 22761;                                 -- 64800, 21600
SELECT id, Name, reqlevel FROM items WHERE id = 20542;                                         -- 46

-- To undo:
-- UPDATE npc_faction SET primaryfaction = 5015 WHERE id = 4305;
-- INSERT INTO npc_faction_entries (npc_faction_id, faction_id, value, npc_value, temp) VALUES (4305, 5015, 0, 1, 0);
-- INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability) VALUES (331, 81935, 1, 1, 1, 100);
-- UPDATE spawn2 SET respawntime = 600, variance = 0 WHERE id = 22761;
-- DELETE FROM loottable_entries WHERE loottable_id = 1983 AND lootdrop_id = 11048;
-- UPDATE items SET reqlevel = 0 WHERE id = 20542;
